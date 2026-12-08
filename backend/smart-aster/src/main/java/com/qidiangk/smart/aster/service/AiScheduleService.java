package com.qidiangk.smart.aster.service;

import cn.hutool.core.util.IdUtil;
import com.qidiangk.smart.aster.service.support.QueueNameMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;

/**
 * AI 接听时段配置。
 *
 * <p>配置分为两部分：</p>
 * <ul>
 *     <li>{@code call_ai_config}：是否启用时段策略，以及非 AI 时段直接进入的人工坐席组；</li>
 *     <li>{@code call_ai_time_range}：多个 AI 接听时间段，支持跨午夜（如 22:00-06:00）。</li>
 * </ul>
 *
 * <p>没有配置任何时间段时保持原有行为：呼入仍由 AI 接听。这样可以兼容升级前环境。</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AiScheduleService {

    private static final String DEFAULT_QUEUE_GROUP = "售后一组";
    private static final Pattern TIME_PATTERN = Pattern.compile("^([01]\\d|2[0-3]):[0-5]\\d$");
    private static final Pattern AGENT_ID_PATTERN = Pattern.compile("^[0-9]{1,32}$");
    private static final DateTimeFormatter TIME_FORMAT = DateTimeFormatter.ofPattern("HH:mm");
    private static final DateTimeFormatter CLOCK_FORMAT = DateTimeFormatter.ofPattern("HH:mm:ss");

    private final JdbcTemplate jdbc;

    /**
     * 页面概览：配置、时段列表、当前服务器时间和当前是否属于 AI 时段。
     */
    public Map<String, Object> overview() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("config", config());
        result.put("agents", agents());
        result.put("ranges", ranges());
        result.put("currentAi", isAiTime(null));
        result.put("currentTime", LocalTime.now().format(CLOCK_FORMAT));
        result.put("humanQueueGroup", humanQueueGroup(null));
        return result;
    }

    public Map<String, Object> config() {
        Map<String, Object> row = first("""
                SELECT id, enabled, queue_group, agent_id
                FROM call_ai_config
                WHERE id = 1
                """);
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("enabled", row == null || asBool(row.get("enabled"), true));
        String queueGroup = row == null ? "" : text(row.get("queue_group"));
        result.put("queueGroup", queueGroup.isEmpty() ? DEFAULT_QUEUE_GROUP : queueGroup);
        result.put("agentId", row == null ? "" : text(row.get("agent_id")));
        return result;
    }

    public Map<String, Object> saveConfig(Map<String, Object> payload) {
        String queueGroup = text(payload == null ? null : payload.get("queueGroup"));
        if (queueGroup.isEmpty()) {
            queueGroup = DEFAULT_QUEUE_GROUP;
        }
        if (queueGroup.length() > 64) {
            throw new IllegalArgumentException("人工坐席组名称不能超过 64 个字符");
        }
        String agentId = text(payload == null ? null : payload.get("agentId"));
        if (!agentId.isEmpty()) {
            if (!AGENT_ID_PATTERN.matcher(agentId).matches()) {
                throw new IllegalArgumentException("默认智能体 ID 格式不正确");
            }
            Map<String, Object> agent = first("""
                    SELECT id, name, status
                    FROM call_agent
                    WHERE id = ? AND delete_time = 0
                    """, agentId);
            if (agent == null) {
                throw new IllegalArgumentException("默认智能体不存在或已删除，请刷新智能体列表后重新选择");
            }
            if (!asBool(agent.get("status"), false)) {
                throw new IllegalArgumentException("默认智能体未启用，请先在智能体页面启用");
            }
        }
        int enabled = asBool(payload == null ? null : payload.get("enabled"), true) ? 1 : 0;
        jdbc.update("""
                INSERT INTO call_ai_config (id, enabled, queue_group, agent_id, create_time, update_time)
                VALUES (1, ?, ?, ?, NOW(), NOW())
                ON DUPLICATE KEY UPDATE enabled = VALUES(enabled),
                                        queue_group = VALUES(queue_group),
                                        agent_id = VALUES(agent_id),
                                        update_time = NOW()
                """, enabled, queueGroup, agentId);
        log.info("[AI-Schedule] 配置已保存, enabled={}, queueGroup={}, agentId={}", enabled == 1, queueGroup, agentId);
        return config();
    }

    public List<Map<String, Object>> ranges() {
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT id, name, start_time AS startTime, end_time AS endTime, enabled,
                       DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                FROM call_ai_time_range
                WHERE delete_time = 0
                ORDER BY start_time, create_time
                """);
        List<Map<String, Object>> result = new ArrayList<>(rows.size());
        for (Map<String, Object> row : rows) {
            result.add(normalizeRange(row));
        }
        return result;
    }

    public Map<String, Object> createRange(Map<String, Object> payload) {
        String start = validTime(payload == null ? null : payload.get("startTime"), "开始时间");
        String end = validTime(payload == null ? null : payload.get("endTime"), "结束时间");
        if (start.equals(end)) {
            throw new IllegalArgumentException("开始时间和结束时间不能相同；全天可拆成 00:00-12:00、12:00-00:00");
        }
        String name = text(payload == null ? null : payload.get("name"));
        if (name.isEmpty()) {
            name = start + "-" + end;
        }
        if (name.length() > 80) {
            throw new IllegalArgumentException("时段名称不能超过 80 个字符");
        }
        int enabled = asBool(payload == null ? null : payload.get("enabled"), true) ? 1 : 0;
        long id = IdUtil.getSnowflakeNextId();
        jdbc.update("""
                INSERT INTO call_ai_time_range
                    (id, name, start_time, end_time, enabled, create_time, update_time, delete_time, tenant_code)
                VALUES (?, ?, ?, ?, ?, NOW(), NOW(), 0, '000000')
                """, id, name, start, end, enabled);
        log.info("[AI-Schedule] 新增时段, id={}, {}={}-{}", id, name, start, end);
        return getRange(id);
    }

    public Map<String, Object> updateRange(Object id, Map<String, Object> payload) {
        Map<String, Object> existing = getRange(id);
        if (existing.isEmpty()) {
            throw new IllegalArgumentException("时段不存在或已删除");
        }
        String start = validTime(payload == null ? null : payload.get("startTime"), "开始时间");
        String end = validTime(payload == null ? null : payload.get("endTime"), "结束时间");
        if (start.equals(end)) {
            throw new IllegalArgumentException("开始时间和结束时间不能相同；全天可拆成 00:00-12:00、12:00-00:00");
        }
        String name = text(payload == null ? null : payload.get("name"));
        if (name.isEmpty()) {
            name = start + "-" + end;
        }
        if (name.length() > 80) {
            throw new IllegalArgumentException("时段名称不能超过 80 个字符");
        }
        int enabled = asBool(payload == null ? null : payload.get("enabled"), true) ? 1 : 0;
        int changed = jdbc.update("""
                UPDATE call_ai_time_range
                SET name = ?, start_time = ?, end_time = ?, enabled = ?, update_time = NOW()
                WHERE id = ? AND delete_time = 0
                """, name, start, end, enabled, id);
        if (changed == 0) {
            throw new IllegalArgumentException("时段不存在或已删除");
        }
        log.info("[AI-Schedule] 修改时段, id={}, {}={}-{}", id, name, start, end);
        return getRange(id);
    }

    public boolean deleteRange(Object id) {
        return jdbc.update("""
                UPDATE call_ai_time_range
                SET delete_time = ?, update_time = NOW()
                WHERE id = ? AND delete_time = 0
                """, System.currentTimeMillis(), id) > 0;
    }

    /**
     * 当前时间是否属于 AI 接听时段。
     *
     * <p>没有配置任何时段时返回 true，保持升级前的 AI 接听行为；配置被停用时返回 false，
     * 所有呼入直接进入人工队列。</p>
     */
    public boolean isAiTime(String tenantCode) {
        try {
            Map<String, Object> cfg = config();
            if (!asBool(cfg.get("enabled"), true)) {
                return false;
            }
            List<Map<String, Object>> rows = jdbc.queryForList("""
                    SELECT start_time, end_time
                    FROM call_ai_time_range
                    WHERE delete_time = 0 AND enabled = 1
                    """);
            if (rows.isEmpty()) {
                return true;
            }
            LocalTime now = LocalTime.now();
            for (Map<String, Object> row : rows) {
                LocalTime start = LocalTime.parse(text(row.get("start_time")), TIME_FORMAT);
                LocalTime end = LocalTime.parse(text(row.get("end_time")), TIME_FORMAT);
                if (contains(start, end, now)) {
                    return true;
                }
            }
            return false;
        } catch (Exception e) {
            // 配置表尚未创建/查询失败时不阻断呼叫，保持原 AI 行为。
            log.warn("[AI-Schedule] 读取时段失败，按 AI 时段处理: {}", e.getMessage());
            return true;
        }
    }

    /**
     * 页面可选的智能体列表。只隐藏已删除的数据；停用智能体仍显示但不可保存。
     */
    public List<Map<String, Object>> agents() {
        try {
            List<Map<String, Object>> rows = jdbc.queryForList("""
                    SELECT id, name, status
                    FROM call_agent
                    WHERE delete_time = 0
                    ORDER BY status DESC, create_time DESC
                    """);
            List<Map<String, Object>> result = new ArrayList<>(rows.size());
            for (Map<String, Object> row : rows) {
                Map<String, Object> item = new LinkedHashMap<>();
                item.put("id", String.valueOf(row.get("id")));
                item.put("name", text(row.get("name")));
                item.put("enabled", asBool(row.get("status"), false));
                result.add(item);
            }
            return result;
        } catch (Exception e) {
            log.warn("[AI-Schedule] 读取智能体列表失败: {}", e.getMessage());
            return List.of();
        }
    }

    /**
     * 页面配置的默认接听智能体 ID；为空表示沿用拨号计划中的 agentId。
     */
    public String configuredAgentId(String tenantCode) {
        return text(config().get("agentId"));
    }

    /**
     * 解析本次呼入实际使用的智能体：页面配置优先，其次使用拨号计划传入的 agentId。
     * 配置的智能体被删除时自动回退，避免整通电话直接挂断。
     */
    public String resolveAgentId(String requestedAgentId, String tenantCode) {
        String requested = text(requestedAgentId);
        String configured = configuredAgentId(tenantCode);
        if (!configured.isEmpty() && agentExists(configured)) {
            if (!configured.equals(requested)) {
                log.info("[AI-Schedule] 使用页面配置的默认智能体, requested={}, actual={}", requested, configured);
            }
            return configured;
        }
        if (!configured.isEmpty()) {
            log.warn("[AI-Schedule] 页面配置的智能体不存在，回退拨号计划 agentId, configured={}, requested={}",
                    configured, requested);
        }
        return requested;
    }

    private boolean agentExists(String agentId) {
        return first("""
                SELECT id
                FROM call_agent
                WHERE id = ? AND delete_time = 0
                """, agentId) != null;
    }

    /**
     * 非 AI 时段直接进入的人工坐席组（页面配置的中文组名）。
     */
    public String humanQueueGroup(String tenantCode) {
        Object value = config().get("queueGroup");
        String group = text(value);
        return group.isEmpty() ? DEFAULT_QUEUE_GROUP : group;
    }

    /**
     * 人工坐席组对应的 Asterisk 队列名。
     */
    public String humanQueueName(String tenantCode) {
        return QueueNameMapper.toAsteriskName(humanQueueGroup(tenantCode));
    }

    private boolean contains(LocalTime start, LocalTime end, LocalTime now) {
        // 20:00-00:00：结束时间 00:00 表示到当天 24:00。
        if (end.equals(LocalTime.MIDNIGHT)) {
            return !now.isBefore(start);
        }
        if (start.isBefore(end)) {
            return !now.isBefore(start) && now.isBefore(end);
        }
        // 跨午夜，如 22:00-06:00。
        return !now.isBefore(start) || now.isBefore(end);
    }

    private Map<String, Object> getRange(Object id) {
        Map<String, Object> row = first("""
                SELECT id, name, start_time AS startTime, end_time AS endTime, enabled,
                       DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                FROM call_ai_time_range
                WHERE id = ? AND delete_time = 0
                """, id);
        return row == null ? Map.of() : normalizeRange(row);
    }

    private Map<String, Object> normalizeRange(Map<String, Object> row) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("id", String.valueOf(row.get("id")));
        result.put("name", text(row.get("name")));
        result.put("startTime", text(row.get("startTime")));
        result.put("endTime", text(row.get("endTime")));
        boolean enabled = asBool(row.get("enabled"), true);
        result.put("enabled", enabled);
        result.put("status", enabled ? "启用" : "停用");
        result.put("updatedAt", row.get("updatedAt") == null ? "" : String.valueOf(row.get("updatedAt")));
        return result;
    }

    private Map<String, Object> first(String sql, Object... args) {
        List<Map<String, Object>> rows = jdbc.queryForList(sql, args);
        return rows.isEmpty() ? null : rows.get(0);
    }

    private String validTime(Object value, String label) {
        String text = text(value);
        if (!TIME_PATTERN.matcher(text).matches()) {
            throw new IllegalArgumentException(label + "格式应为 HH:mm，例如 20:00");
        }
        return text;
    }

    private String text(Object value) {
        return value == null ? "" : String.valueOf(value).trim();
    }

    private boolean asBool(Object value, boolean defaultValue) {
        if (value == null) {
            return defaultValue;
        }
        if (value instanceof Boolean bool) {
            return bool;
        }
        if (value instanceof Number number) {
            return number.intValue() != 0;
        }
        String text = String.valueOf(value).trim();
        return "1".equals(text) || "true".equalsIgnoreCase(text) || "启用".equals(text) || "正常".equals(text);
    }
}
