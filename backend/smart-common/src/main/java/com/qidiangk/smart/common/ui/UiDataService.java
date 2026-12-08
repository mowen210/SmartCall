package com.qidiangk.smart.common.ui;

import cn.hutool.core.util.IdUtil;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.ResultSetExtractor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.sql.Date;
import java.sql.ResultSetMetaData;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 页面数据统一持久化服务。
 * <p>
 * 根据 {@link UiModuleRegistry} 中的固定映射，对真实业务表执行查询与增删改。
 * 所有值均通过 PreparedStatement 绑定，表名和列名只来自后端常量。
 * </p>
 */
@Slf4j
@Service
public class UiDataService {

    private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("yyyy-MM-dd");

    private final JdbcTemplate jdbc;
    private final UiOperationLogService operationLogService;
    private final Map<String, Set<String>> columnCache = new ConcurrentHashMap<>();

    public UiDataService(JdbcTemplate jdbcTemplate, UiOperationLogService operationLogService) {
        this.jdbc = jdbcTemplate;
        this.operationLogService = operationLogService;
    }

    public List<Map<String, Object>> list(String module, String keyword, String status) {
        UiModuleRegistry.Module def = require(module);
        List<Map<String, Object>> rows;
        try {
            rows = jdbc.queryForList(def.selectSql());
        } catch (Exception e) {
            log.error("读取页面数据失败 module={} table={}", module, def.table(), e);
            throw new IllegalStateException("读取页面数据失败：" + e.getMessage(), e);
        }
        String q = trim(keyword).toLowerCase(Locale.ROOT);
        String s = trim(status);
        List<Map<String, Object>> result = new ArrayList<>(rows.size());
        for (Map<String, Object> row : rows) {
            if (!s.isEmpty() && !s.equals(String.valueOf(row.get("status")))) {
                continue;
            }
            if (!q.isEmpty()) {
                boolean matched = false;
                for (Object value : row.values()) {
                    if (value != null && String.valueOf(value).toLowerCase(Locale.ROOT).contains(q)) {
                        matched = true;
                        break;
                    }
                }
                if (!matched) {
                    continue;
                }
            }
            result.add(normalizeRow(row));
        }
        return result;
    }

    /**
     * 读取单条页面数据（用于坐席签入等需要先校验业务字段的场景）。
     */
    public Map<String, Object> get(String module, Object id) {
        return getById(require(module), id);
    }

    /**
     * 更新坐席签入状态。上线写空闲并记录签入时间，下线写离线并清空签入时间。
     * 注意：该方法只维护业务状态，Asterisk 队列成员由坐席签入服务同步。
     */
    public void updateSeatPresence(Object id, boolean online) {
        String status = online ? "空闲" : "离线";
        int changed = online
                ? jdbc.update("UPDATE `call_seat` SET `status` = ?, `login_at` = NOW() WHERE `id` = ? AND `delete_time` = 0", status, id)
                : jdbc.update("UPDATE `call_seat` SET `status` = ?, `login_at` = NULL WHERE `id` = ? AND `delete_time` = 0", status, id);
        if (changed == 0) {
            throw new IllegalArgumentException("坐席不存在或已删除");
        }
    }

    public Map<String, Object> create(String module, Map<String, Object> payload) {
        long started = System.nanoTime();
        try {
        UiModuleRegistry.Module def = require(module);
        if (def.readonly()) {
            throw new IllegalArgumentException("该模块为只读数据视图，不能新增");
        }
        Set<String> columns = columns(def.table());
        Map<String, Object> values = new LinkedHashMap<>();
        long id = IdUtil.getSnowflakeNextId();
        if (columns.contains("id")) {
            values.put("id", id);
        }

        // 前端提交字段
        for (UiModuleRegistry.Field field : def.fields()) {
            if (!columns.contains(field.column()) || !payload.containsKey(field.key())) {
                continue;
            }
            Object converted = convert(field, payload.get(field.key()));
            if (converted != null) {
                values.put(field.column(), converted);
            }
        }

        // 表级必填默认值
        def.defaults().forEach((column, value) -> {
            if (columns.contains(column) && !values.containsKey(column) && value != null) {
                values.put(column, value);
            }
        });

        enrichCreate(def.table(), columns, values, payload, id);

        if (values.isEmpty()) {
            throw new IllegalArgumentException("没有可保存的字段");
        }
        String sql = "INSERT INTO `" + def.table() + "` (" + joinColumns(values.keySet()) + ") VALUES ("
                + String.join(", ", Collections.nCopies(values.size(), "?")) + ")";
        jdbc.update(sql, values.values().toArray());
        syncUserRole(def.table(), id, payload);
        Map<String, Object> saved = getById(def, id);
        operationLogService.success(module, "新增", id, started);
        return saved;
        } catch (RuntimeException e) {
            operationLogService.failure(module, "新增", null, e.getMessage(), started);
            throw e;
        }
    }

    public Map<String, Object> update(String module, Object id, Map<String, Object> payload) {
        long started = System.nanoTime();
        try {
        UiModuleRegistry.Module def = require(module);
        if (def.readonly()) {
            throw new IllegalArgumentException("该模块为只读数据视图，不能修改");
        }
        Set<String> columns = columns(def.table());
        Map<String, Object> values = new LinkedHashMap<>();
        for (UiModuleRegistry.Field field : def.fields()) {
            if (!columns.contains(field.column()) || !payload.containsKey(field.key())) {
                continue;
            }
            Object converted = convert(field, payload.get(field.key()));
            values.put(field.column(), converted);
        }
        // 编辑模型时前端不再回填真实密钥；历史版本可能提交“sk-****************”掩码。
        // 空值或掩码都视为“不修改密钥”，避免把真实 api_key 覆盖成占位符。
        if ("call_model".equals(def.table()) && values.containsKey("api_key")) {
            String apiKey = String.valueOf(values.get("api_key"));
            if (apiKey.isBlank() || apiKey.matches("^sk-\\*+$")) {
                values.remove("api_key");
            }
        }
        if (values.isEmpty()) {
            throw new IllegalArgumentException("没有可保存的字段");
        }
        List<Object> args = new ArrayList<>(values.values());
        args.add(id);
        String sql = "UPDATE `" + def.table() + "` SET "
                + String.join(", ", values.keySet().stream().map(c -> "`" + c + "` = ?").toList())
                + " WHERE id = ?";
        jdbc.update(sql, args.toArray());
        syncUserRole(def.table(), id, payload);
        Map<String, Object> saved = getById(def, id);
        operationLogService.success(module, "修改", id, started);
        return saved;
        } catch (RuntimeException e) {
            operationLogService.failure(module, "修改", id, e.getMessage(), started);
            throw e;
        }
    }

    public boolean delete(String module, Object id) {
        long started = System.nanoTime();
        try {
        UiModuleRegistry.Module def = require(module);
        if (def.readonly()) {
            throw new IllegalArgumentException("该模块为只读数据视图，不能删除");
        }
        Set<String> columns = columns(def.table());
        int changed;
        if (columns.contains("delete_time")) {
            changed = jdbc.update("UPDATE `" + def.table() + "` SET delete_time = ? WHERE id = ?",
                    System.currentTimeMillis(), id);
        } else {
            changed = jdbc.update("DELETE FROM `" + def.table() + "` WHERE id = ?", id);
        }
        if (changed > 0) {
            operationLogService.success(module, "删除", id, started);
        }
        return changed > 0;
        } catch (RuntimeException e) {
            operationLogService.failure(module, "删除", id, e.getMessage(), started);
            throw e;
        }
    }

    /**
     * MySQL bigint 主键超过 JavaScript 安全整数范围，统一转字符串返回，
     * 避免前端四舍五入后更新/删除错行。
     */
    private Map<String, Object> normalizeRow(Map<String, Object> row) {
        Map<String, Object> normalized = new LinkedHashMap<>(row);
        normalized.replaceAll((key, value) -> {
            if (value != null && ("id".equals(key) || key.endsWith("Id"))) {
                return String.valueOf(value);
            }
            return value;
        });
        return normalized;
    }

    private Map<String, Object> getById(UiModuleRegistry.Module def, Object id) {
        try {
            List<Map<String, Object>> rows = jdbc.queryForList(
                    "SELECT * FROM (" + def.selectSql() + ") ui_data WHERE id = ?", id);
            return rows.isEmpty() ? Map.of("id", String.valueOf(id)) : normalizeRow(rows.get(0));
        } catch (Exception e) {
            log.error("读取保存结果失败 module={} table={} id={}", def.table(), def.table(), id, e);
            throw new IllegalStateException("读取保存结果失败：" + e.getMessage(), e);
        }
    }

    /** 用户表单里的角色名称需要落到 tb_core_user_role 关联表。 */
    private void syncUserRole(String table, Object userId, Map<String, Object> payload) {
        if (!"tb_core_user".equals(table) || !payload.containsKey("role")) {
            return;
        }
        String roleName = trim(String.valueOf(payload.get("role")));
        try {
            jdbc.update("DELETE FROM tb_core_user_role WHERE user_id = ?", userId);
            if (roleName.isEmpty()) {
                return;
            }
            Long roleId = queryLong("SELECT id FROM tb_core_role WHERE name = ? AND delete_time = 0 LIMIT 1", roleName);
            if (roleId == null) {
                return;
            }
            Timestamp now = Timestamp.valueOf(LocalDateTime.now());
            jdbc.update("INSERT INTO tb_core_user_role (id, role_id, user_id, create_user, create_time, update_user, update_time, delete_time) VALUES (?, ?, ?, 1, ?, 1, ?, 0)",
                    IdUtil.getSnowflakeNextId(), roleId, userId, now, now);
        } catch (Exception e) {
            log.warn("同步用户角色失败 user={} role={}: {}", userId, roleName, e.getMessage());
        }
    }

    private void enrichCreate(String table, Set<String> columns, Map<String, Object> values,
                              Map<String, Object> payload, long id) {
        putIfColumn(columns, values, "tenant_code", "000000");
        putIfColumn(columns, values, "delete_time", 0L);
        putIfColumn(columns, values, "create_user", 1L);
        putIfColumn(columns, values, "update_user", 1L);
        putIfColumn(columns, values, "create_time", Timestamp.valueOf(LocalDateTime.now()));
        putIfColumn(columns, values, "update_time", Timestamp.valueOf(LocalDateTime.now()));

        if ("call_model".equals(table)) {
            // call_model.model 是模型名，未单独填写时复用展示名称
            Object modelName = values.get("model");
            if (modelName == null || String.valueOf(modelName).isBlank()) {
                putIfColumn(columns, values, "model", values.getOrDefault("name", ""));
            }
        }
        if ("call_model_voice".equals(table)) {
            Object voiceId = values.get("voice_id");
            if (voiceId == null || String.valueOf(voiceId).isBlank()) {
                putIfColumn(columns, values, "voice_id", values.getOrDefault("name", ""));
            }
        }
        if ("call_variable".equals(table)) {
            putIfColumn(columns, values, "status", 0);
            putIfColumn(columns, values, "url", "");
            putIfColumn(columns, values, "method", "GET");
        }
        if ("ivr_out_task".equals(table)) {
            putIfColumn(columns, values, "status", 0);
            putIfColumn(columns, values, "start_way", 1);
            putIfColumn(columns, values, "rest_seconds", 0);
            putIfColumn(columns, values, "robot_num", 1);
            putIfColumn(columns, values, "line_id", "SIP-01");
            putIfColumn(columns, values, "priorities", 1);
        }
        if ("tb_core_user".equals(table)) {
            Object pw = payload.get("password");
            putIfColumn(columns, values, "password", pw == null || String.valueOf(pw).isBlank()
                    ? "$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2" : String.valueOf(pw));
            putIfColumn(columns, values, "user_type", 0);
            putIfColumn(columns, values, "activation_status", 1);
            putIfColumn(columns, values, "tenant_code", "000000");
        }
        if ("tb_core_function".equals(table)) {
            Object clientId = values.get("client_id");
            if (clientId == null || "0".equals(String.valueOf(clientId))) {
                Long adminClientId = queryLong("SELECT id FROM tb_core_client WHERE client_code = 'admin' AND delete_time = 0 LIMIT 1");
                values.put("client_id", adminClientId == null ? 1L : adminClientId);
            }
            putIfColumn(columns, values, "ancestor_id", "-1");
        }
        if ("tb_core_data_scope".equals(table)) {
            Object code = values.get("scope_code");
            if (code == null || String.valueOf(code).isBlank()) {
                values.put("scope_code", "UI_" + id);
            }
        }
        if ("tb_core_client".equals(table)) {
            Object secret = values.get("client_secret");
            if (secret == null || String.valueOf(secret).isBlank()) {
                values.put("client_secret", "sc" + Long.toString(id, 36));
            }
        }
        if ("tb_core_dict".equals(table)) {
            Object type = values.get("dict_type_code");
            if (type == null || String.valueOf(type).isBlank()) {
                values.put("dict_type_code", "UI");
            }
        }
    }

    private void putIfColumn(Set<String> columns, Map<String, Object> values, String column, Object value) {
        if (columns.contains(column) && (!values.containsKey(column) || values.get(column) == null)) {
            values.put(column, value);
        }
    }

    private Object convert(UiModuleRegistry.Field field, Object value) {
        if (value == null) {
            return null;
        }
        String text = String.valueOf(value).trim();
        return switch (field.kind()) {
            case "int" -> text.isEmpty() ? null : Integer.parseInt(text);
            case "bool01" -> toBool01(text, field.column());
            case "bool" -> toBool(text);
            case "date" -> parseDate(text);
            case "functionType" -> functionType(text);
            case "taskStatus" -> taskStatus(text);
            case "modelId" -> modelId(text);
            case "orgId" -> orgId(text);
            case "scopeType" -> scopeType(text);
            default -> text;
        };
    }

    private Object parseDate(String text) {
        if (text.isEmpty()) {
            return null;
        }
        try {
            if (text.length() > 10) {
                return Timestamp.valueOf(LocalDateTime.parse(text.replace('T', ' '), DATE_TIME));
            }
            return Date.valueOf(LocalDate.parse(text, DATE));
        } catch (Exception e) {
            return null;
        }
    }

    private Integer toBool01(String text, String column) {
        boolean truthy = isTruthy(text);
        // is_hide / is_stop 表示反向语义：正常=0，停用=1
        if ("is_hide".equals(column) || "is_stop".equals(column)) {
            return truthy ? 0 : 1;
        }
        return truthy ? 1 : 0;
    }

    private Boolean toBool(String text) {
        return isTruthy(text);
    }

    private boolean isTruthy(String text) {
        if (text == null) {
            return false;
        }
        String v = text.trim();
        return "1".equals(v) || "true".equalsIgnoreCase(v) || "启用".equals(v) || "正常".equals(v)
                || "在线".equals(v) || "成功".equals(v) || "已发布".equals(v);
    }

    private Integer functionType(String text) {
        return switch (text) {
            case "按钮" -> 0;
            case "菜单" -> 1;
            case "接口" -> 2;
            case "文本对话" -> 1;
            case "实时语音" -> 2;
            case "语音识别" -> 3;
            case "语音合成" -> 4;
            default -> {
                try {
                    yield Integer.parseInt(text);
                } catch (Exception e) {
                    yield 1;
                }
            }
        };
    }

    private Integer taskStatus(String text) {
        return switch (text) {
            case "执行中" -> 1;
            case "已完成" -> 2;
            case "已暂停" -> 3;
            default -> 0;
        };
    }

    private Object modelId(String text) {
        if (text.isEmpty()) {
            return 0L;
        }
        // 页面提交的是模型名称，必须先按名称/模型名查找。
        // 若名称本身是纯数字（例如“11”），不能先 parseLong，否则会被误当成主键 11。
        Long id = queryLong("SELECT id FROM call_model WHERE (name = ? OR model = ?) AND delete_time = 0 LIMIT 1", text, text);
        if (id != null) {
            return id;
        }
        try {
            long candidate = Long.parseLong(text);
            Long byId = queryLong("SELECT id FROM call_model WHERE id = ? AND delete_time = 0 LIMIT 1", candidate);
            return byId == null ? 0L : byId;
        } catch (Exception ignored) {
            return 0L;
        }
    }

    private Integer scopeType(String text) {
        return switch (text) {
            case "全部数据" -> 1;
            case "仅本人" -> 2;
            case "本部门" -> 3;
            case "本部门及下级" -> 4;
            case "自定义" -> 5;
            default -> {
                try {
                    yield Integer.parseInt(text);
                } catch (Exception e) {
                    yield 5;
                }
            }
        };
    }

    private Object orgId(String text) {
        if (text.isEmpty()) {
            return null;
        }
        try {
            return Long.parseLong(text);
        } catch (Exception ignored) {
            // 继续按名称查找
        }
        return queryLong("SELECT id FROM tb_core_org WHERE name = ? AND delete_time = 0 LIMIT 1", text);
    }

    private Long queryLong(String sql, Object... args) {
        try {
            List<Long> list = jdbc.query(sql, (rs, rowNum) -> rs.getLong(1), args);
            return list.isEmpty() ? null : list.get(0);
        } catch (Exception e) {
            return null;
        }
    }

    private UiModuleRegistry.Module require(String module) {
        UiModuleRegistry.Module def = UiModuleRegistry.get(module);
        if (def == null) {
            throw new IllegalArgumentException("不支持的数据模块：" + module);
        }
        return def;
    }

    private Set<String> columns(String table) {
        return columnCache.computeIfAbsent(table, key -> {
            Set<String> columns = new LinkedHashSet<>();
            try {
                // 显式使用 ResultSetExtractor，避免被推断为 RowCallbackHandler；
                // LIMIT 0 没有数据行时 RowCallbackHandler 不会执行，列集合会变成空。
                jdbc.query("SELECT * FROM `" + key + "` LIMIT 0", (ResultSetExtractor<Void>) rs -> {
                    ResultSetMetaData meta = rs.getMetaData();
                    for (int i = 1; i <= meta.getColumnCount(); i++) {
                        columns.add(meta.getColumnLabel(i).toLowerCase(Locale.ROOT));
                    }
                    return null;
                });
            } catch (Exception e) {
                log.warn("读取表结构失败 table={}: {}", key, e.getMessage());
            }
            return columns;
        });
    }

    private String joinColumns(Set<String> columns) {
        return String.join(", ", columns.stream().map(c -> "`" + c + "`").toList());
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }

    /**
     * 启动时补齐页面扩展表，不修改已有业务表结构。
     */
    @EventListener(ApplicationReadyEvent.class)
    public void ensureExtensionTables() {
        try {
            createLineTable();
            createUpstreamTable();
            createAiScheduleTables();
            ensureColumn("call_upstream", "delete_time", "`delete_time` bigint NOT NULL DEFAULT 0 COMMENT '删除时间'");
            ensureColumn("call_upstream", "create_org", "`create_org` bigint DEFAULT NULL COMMENT '创建部门'");
            ensureColumn("call_upstream", "create_user", "`create_user` bigint DEFAULT 1 COMMENT '创建人'");
            ensureColumn("call_upstream", "update_user", "`update_user` bigint DEFAULT 1 COMMENT '更新人'");
            ensureColumn("call_agent", "kb", "`kb` varchar(255) DEFAULT '' COMMENT 'MaxKB知识库名称'");
            ensureColumn("call_agent", "kb_id", "`kb_id` varchar(64) DEFAULT '' COMMENT 'MaxKB知识库ID'");
            ensureColumn("call_model_voice", "status", "`status` tinyint NOT NULL DEFAULT 1 COMMENT '状态 1启用 0停用'");
            ensureColumn("call_info", "callback_status", "`callback_status` varchar(20) DEFAULT '未回拨' COMMENT '呼损回拨状态'");
            ensureColumn("call_ticket", "assignee_id", "`assignee_id` varchar(64) DEFAULT NULL COMMENT '处理人用户ID'");
            ensureColumn("call_ticket", "completed_at", "`completed_at` datetime DEFAULT NULL COMMENT '完成时间'");
            ensureColumn("call_ticket", "completion_note", "`completion_note` text COMMENT '处理备注'");
            ensureColumn("call_ticket", "attachments_json", "`attachments_json` text COMMENT '附件信息JSON'");
            jdbc.update("UPDATE call_ticket SET status='已完成' WHERE status='已解决'");
            ensureColumn("tb_log_operate", "cost_ms", "`cost_ms` int NOT NULL DEFAULT 0 COMMENT '操作耗时毫秒'");
            createSeatTable();
            createSeatGroupTable();
            createCityTable();
            createMonitorTable();
            log.info("页面扩展表检查完成");
        } catch (Exception e) {
            log.warn("页面扩展表初始化失败，请手工执行 sql/ui_module_tables.sql: {}", e.getMessage());
        }
    }

    private void createLineTable() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `call_line` (
                  `id` bigint NOT NULL COMMENT '主键',
                  `name` varchar(80) NOT NULL COMMENT '线路名称',
                  `number` varchar(50) DEFAULT NULL COMMENT '线路号码',
                  `host` varchar(150) DEFAULT NULL COMMENT 'SIP 主机',
                  `port` int DEFAULT 5060 COMMENT '端口',
                  `protocol` varchar(10) DEFAULT 'UDP' COMMENT '传输协议',
                  `type` varchar(30) DEFAULT NULL COMMENT '线路类型',
                  `channels` int DEFAULT 30 COMMENT '最大通道',
                  `used` int DEFAULT 0 COMMENT '已用通道',
                  `status` varchar(20) DEFAULT '待注册' COMMENT '状态',
                  `register_at` datetime DEFAULT NULL COMMENT '注册时间',
                  `create_user` bigint DEFAULT 1,
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_user` bigint DEFAULT 1,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  `delete_time` bigint DEFAULT 0,
                  `tenant_code` varchar(6) DEFAULT '000000',
                  PRIMARY KEY (`id`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='SIP 线路配置'
                """);
    }

    private void createUpstreamTable() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `call_upstream` (
                  `id` bigint NOT NULL COMMENT '主键',
                  `public_ip` varchar(128) DEFAULT NULL COMMENT '公网 IP',
                  `enabled` tinyint NOT NULL DEFAULT 0 COMMENT '是否启用外线',
                  `account` varchar(80) DEFAULT NULL COMMENT '分机账号/用户',
                  `password` varchar(255) DEFAULT NULL COMMENT 'SIP 密码',
                  `sip_host` varchar(150) DEFAULT NULL COMMENT '上级 SIP 地址',
                  `sip_port` int DEFAULT 5060 COMMENT '上级 SIP 端口',
                  `expiry` int DEFAULT 3600 COMMENT '注册有效期（秒）',
                  `create_org` bigint DEFAULT NULL COMMENT '创建部门',
                  `create_user` bigint DEFAULT 1 COMMENT '创建人',
                  `update_user` bigint DEFAULT 1 COMMENT '更新人',
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  `delete_time` bigint NOT NULL DEFAULT 0 COMMENT '删除时间',
                  PRIMARY KEY (`id`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='外线 SIP 注册配置'
                """);
    }

    private void createAiScheduleTables() {
        boolean newRangeTable = columns("call_ai_time_range").isEmpty();
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `call_ai_config` (
                  `id` bigint NOT NULL COMMENT '主键',
                  `enabled` tinyint NOT NULL DEFAULT 1 COMMENT '是否启用时段策略',
                  `queue_group` varchar(64) NOT NULL DEFAULT '售后一组' COMMENT '非AI时段人工坐席组',
                  `agent_id` varchar(64) NOT NULL DEFAULT '' COMMENT '默认接听智能体ID',
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  PRIMARY KEY (`id`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='AI接听时段全局配置'
                """);
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `call_ai_time_range` (
                  `id` bigint NOT NULL COMMENT '主键',
                  `name` varchar(80) NOT NULL COMMENT '时段名称',
                  `start_time` varchar(5) NOT NULL COMMENT '开始 HH:mm',
                  `end_time` varchar(5) NOT NULL COMMENT '结束 HH:mm，00:00 表示24点',
                  `enabled` tinyint NOT NULL DEFAULT 1 COMMENT '是否启用',
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  `delete_time` bigint NOT NULL DEFAULT 0,
                  `tenant_code` varchar(6) DEFAULT '000000',
                  PRIMARY KEY (`id`),
                  KEY `idx_ai_range_time` (`start_time`, `end_time`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='AI接听时间段'
                """);
        jdbc.update("INSERT IGNORE INTO call_ai_config (id, enabled, queue_group) VALUES (1, 1, '售后一组')");
        ensureColumn("call_ai_config", "agent_id",
                "`agent_id` varchar(64) NOT NULL DEFAULT '' COMMENT '默认接听智能体ID'");
        if (newRangeTable) {
            jdbc.update("""
                    INSERT IGNORE INTO call_ai_time_range
                        (id, name, start_time, end_time, enabled, delete_time, tenant_code)
                    VALUES (900000000000000101, '夜间 AI 接听', '00:00', '07:00', 1, 0, '000000'),
                           (900000000000000102, '晚间 AI 接听', '20:00', '00:00', 1, 0, '000000')
                    """);
            log.info("AI 接听时段表已创建，并写入示例时段");
        }
    }

    private void createSeatTable() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `call_seat` (
                  `id` bigint NOT NULL COMMENT '主键',
                  `name` varchar(50) NOT NULL COMMENT '姓名',
                  `username` varchar(50) DEFAULT NULL COMMENT '登录账号',
                  `extension` varchar(20) DEFAULT NULL COMMENT '分机号',
                  `group_name` varchar(50) DEFAULT NULL COMMENT '坐席组',
                  `role` varchar(20) DEFAULT '坐席',
                  `phone` varchar(30) DEFAULT NULL COMMENT '手机号',
                  `status` varchar(20) DEFAULT '离线',
                  `login_at` datetime DEFAULT NULL,
                  `calls` int DEFAULT 0 COMMENT '今日接听',
                  `avg_duration` varchar(20) DEFAULT '00:00',
                  `create_user` bigint DEFAULT 1,
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_user` bigint DEFAULT 1,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  `delete_time` bigint DEFAULT 0,
                  `tenant_code` varchar(6) DEFAULT '000000',
                  PRIMARY KEY (`id`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='坐席配置'
                """);
    }

    private void createSeatGroupTable() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `call_seat_group` (
                  `id` bigint NOT NULL,
                  `name` varchar(50) NOT NULL COMMENT '坐席组名称',
                  `leader` varchar(50) DEFAULT NULL,
                  `members` int DEFAULT 0,
                  `strategy` varchar(30) DEFAULT '轮询',
                  `max_wait` int DEFAULT 60,
                  `today_calls` int DEFAULT 0,
                  `answer_rate` decimal(6,2) DEFAULT 0,
                  `status` varchar(20) DEFAULT '启用',
                  `create_user` bigint DEFAULT 1,
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_user` bigint DEFAULT 1,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  `delete_time` bigint DEFAULT 0,
                  `tenant_code` varchar(6) DEFAULT '000000',
                  PRIMARY KEY (`id`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='坐席组'
                """);
    }

    private void createCityTable() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `tb_core_city` (
                  `id` bigint NOT NULL,
                  `name` varchar(80) NOT NULL,
                  `code` varchar(20) NOT NULL,
                  `level` varchar(10) DEFAULT '市',
                  `parent_id` bigint DEFAULT -1,
                  `sort` int DEFAULT 0,
                  `status` tinyint DEFAULT 1,
                  `create_user` bigint DEFAULT 1,
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_user` bigint DEFAULT 1,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  `delete_time` bigint DEFAULT 0,
                  PRIMARY KEY (`id`),
                  UNIQUE KEY `uk_city_code` (`code`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='行政区划'
                """);
        Integer count = jdbc.queryForObject("SELECT COUNT(*) FROM tb_core_city WHERE delete_time = 0", Integer.class);
        if (count != null && count == 0) {
            String[][] cities = {
                    {"北京市", "110000", "省"}, {"上海市", "310000", "省"}, {"广东省", "440000", "省"},
                    {"广州市", "440100", "市"}, {"深圳市", "440300", "市"}, {"杭州市", "330100", "市"},
                    {"成都市", "510100", "市"}, {"武汉市", "420100", "市"}
            };
            for (int i = 0; i < cities.length; i++) {
                jdbc.update("INSERT INTO tb_core_city (id, name, code, level, sort, status) VALUES (?, ?, ?, ?, ?, 1)",
                        IdUtil.getSnowflakeNextId(), cities[i][0], cities[i][1], cities[i][2], i + 1);
            }
        }
    }

    private void createMonitorTable() {
        jdbc.execute("""
                CREATE TABLE IF NOT EXISTS `tb_ui_monitor` (
                  `id` bigint NOT NULL,
                  `module` varchar(20) NOT NULL,
                  `name` varchar(100) NOT NULL,
                  `endpoint` varchar(255) DEFAULT NULL,
                  `status` varchar(20) DEFAULT '正常',
                  `latency` int DEFAULT 0,
                  `note` varchar(255) DEFAULT NULL,
                  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
                  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  `delete_time` bigint DEFAULT 0,
                  PRIMARY KEY (`id`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='系统监控展示数据'
                """);
    }

    private void seedMonitor() {
        Integer count = jdbc.queryForObject("SELECT COUNT(*) FROM tb_ui_monitor WHERE delete_time = 0", Integer.class);
        if (count != null && count > 0) {
            return;
        }
        Object[][] rows = {
                {"link", "MySQL 主库", "jdbc:mysql://127.0.0.1:3306/smartaster", "正常", 3, "读写正常"},
                {"link", "Redis 缓存", "redis://127.0.0.1:6379", "正常", 1, "令牌与会话缓存"},
                {"link", "Asterisk AMI", "tcp://127.0.0.1:5038", "正常", 12, "呼叫控制通道"},
                {"link", "DashScope", "https://dashscope.aliyuncs.com", "正常", 320, "大模型与语音服务"},
                {"app", "smart-boot", "http://127.0.0.1:9999/actuator/health", "正常", 18, "单体服务"},
                {"app", "Nginx", "http://127.0.0.1:80", "正常", 2, "前端与反向代理"},
                {"app", "Asterisk", "tcp://127.0.0.1:5038", "正常", 12, "语音交换服务"},
                {"elk", "smart-boot 日志", "logs/smart-boot.log", "正常", 0, "应用运行日志"},
                {"elk", "Asterisk 日志", "logs/asterisk/full", "正常", 0, "呼叫链路日志"},
                {"elk", "Nginx access", "logs/nginx/access.log", "正常", 0, "访问日志"}
        };
        for (Object[] row : rows) {
            jdbc.update("INSERT INTO tb_ui_monitor (id, module, name, endpoint, status, latency, note) VALUES (?, ?, ?, ?, ?, ?, ?)",
                    IdUtil.getSnowflakeNextId(), row[0], row[1], row[2], row[3], row[4], row[5]);
        }
    }

    /**
     * 兼容历史库中可能缺少的字段，只做加法。
     */
    public void ensureColumn(String table, String column, String ddl) {
        try {
            if (!columns(table).contains(column)) {
                jdbc.execute("ALTER TABLE `" + table + "` ADD COLUMN " + ddl);
                columnCache.remove(table);
            }
        } catch (Exception e) {
            log.warn("补充字段失败 {}.{}: {}", table, column, e.getMessage());
        }
    }
}
