package com.qidiangk.smart.common.ui;

import java.util.List;
import java.util.Map;

/**
 * 前端页面与数据库表之间的统一映射。
 * <p>
 * 所有 SQL 均为固定常量，前端只能选择模块和传入字段值，不能拼接表名或 SQL。
 * </p>
 */
public final class UiModuleRegistry {

    private UiModuleRegistry() {
    }

    public record Field(String key, String column, String kind) {
        public static Field text(String key, String column) {
            return new Field(key, column, "text");
        }

        public static Field integer(String key, String column) {
            return new Field(key, column, "int");
        }

        public static Field bool01(String key, String column) {
            return new Field(key, column, "bool01");
        }

        public static Field bool(String key, String column) {
            return new Field(key, column, "bool");
        }

        public static Field date(String key, String column) {
            return new Field(key, column, "date");
        }

        public static Field modelId(String key, String column) {
            return new Field(key, column, "modelId");
        }

        public static Field orgId(String key, String column) {
            return new Field(key, column, "orgId");
        }

        public static Field scopeType(String key, String column) {
            return new Field(key, column, "scopeType");
        }

        public static Field functionType(String key, String column) {
            return new Field(key, column, "functionType");
        }

        public static Field taskStatus(String key, String column) {
            return new Field(key, column, "taskStatus");
        }
    }

    public record Module(String table,
                         String selectSql,
                         List<Field> fields,
                         Map<String, Object> defaults,
                         boolean readonly) {
        public static Module writable(String table, String selectSql, List<Field> fields, Map<String, Object> defaults) {
            return new Module(table, selectSql, fields, defaults, false);
        }

        public static Module readonly(String table, String selectSql) {
            return new Module(table, selectSql, List.of(), Map.of(), true);
        }
    }

    private static final Map<String, Module> MODULES = Map.ofEntries(
            // ==================== 租户设置 ====================
            Map.entry("tenant", Module.writable("tb_core_tenant",
                    """
                    SELECT id, tenant_name AS name, tenant_code AS code,
                           COALESCE(contact_name, '') AS contact,
                           COALESCE(contact_phone, '') AS phone,
                           COALESCE(account_number, 0) AS users,
                           DATE_FORMAT(expire_time, '%Y-%m-%d') AS expireAt,
                           CASE WHEN expire_time IS NOT NULL AND expire_time < NOW() THEN '已停用' ELSE '正常' END AS status
                    FROM tb_core_tenant
                    WHERE delete_time = 0
                    ORDER BY create_time DESC
                    """,
                    List.of(Field.text("name", "tenant_name"), Field.text("code", "tenant_code"),
                            Field.text("contact", "contact_name"), Field.text("phone", "contact_phone"),
                            Field.date("expireAt", "expire_time"), Field.integer("users", "account_number")),
                    Map.of("account_number", -1))),

            // ==================== 组织 / 岗位 / 用户 ====================
            Map.entry("org", Module.writable("tb_core_org",
                    """
                    SELECT o.id, o.name, COALESCE(o.code, '') AS path,
                           COALESCE(o.head_name, '') AS leader,
                           (SELECT COUNT(*) FROM tb_core_user u WHERE u.org_id = o.id AND u.delete_time = 0) AS members,
                           COALESCE(o.sort, 0) AS sort, '正常' AS status,
                           DATE_FORMAT(o.create_time, '%Y-%m-%d') AS createdAt
                    FROM tb_core_org o
                    WHERE o.delete_time = 0
                    ORDER BY o.sort, o.create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("path", "code"),
                            Field.text("leader", "head_name"), Field.integer("sort", "sort")),
                    Map.of())),

            Map.entry("post", Module.writable("tb_core_post",
                    """
                    SELECT p.id, p.name, p.code,
                           COALESCE((SELECT o.name FROM tb_core_org o WHERE o.id = p.create_org), '') AS org,
                           COALESCE(p.sort, 0) AS sort,
                           CASE WHEN p.status = 1 THEN '正常' ELSE '停用' END AS status
                    FROM tb_core_post p
                    WHERE p.delete_time = 0
                    ORDER BY p.sort, p.create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("code", "code"),
                            Field.orgId("org", "create_org"), Field.integer("sort", "sort"),
                            Field.bool01("status", "status")),
                    Map.of("status", 1))),

            Map.entry("user", Module.writable("tb_core_user",
                    """
                    SELECT u.id, COALESCE(NULLIF(u.user_name, ''), NULLIF(u.nick_name, ''), u.login_id) AS name,
                           u.login_id AS username, COALESCE(u.telephone, '') AS phone,
                           COALESCE(o.name, '') AS org,
                           COALESCE((SELECT GROUP_CONCAT(r.name SEPARATOR '、') FROM tb_core_user_role ur
                                     JOIN tb_core_role r ON r.id = ur.role_id
                                     WHERE ur.user_id = u.id AND ur.delete_time = 0), '') AS role,
                           DATE_FORMAT(u.last_login_time, '%Y-%m-%d %H:%i') AS lastLogin,
                           CASE WHEN u.activation_status = 1 THEN '正常' ELSE '停用' END AS status
                    FROM tb_core_user u
                    LEFT JOIN tb_core_org o ON o.id = u.org_id
                    WHERE u.delete_time = 0
                    ORDER BY u.create_time DESC
                    """,
                    List.of(Field.text("name", "user_name"), Field.text("username", "login_id"),
                            Field.text("phone", "telephone"), Field.orgId("org", "org_id"),
                            Field.bool01("status", "activation_status")),
                    Map.of("user_type", 0, "activation_status", 1, "password", "$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2"))),

            // ==================== 权限 / 角色 ====================
            Map.entry("dataScope", Module.writable("tb_core_data_scope",
                    """
                    SELECT d.id, COALESCE(d.scope_name, '') AS role, COALESCE(d.scope_code, '') AS code,
                           CASE d.scope_type WHEN 1 THEN '全部数据' WHEN 2 THEN '仅本人'
                                             WHEN 3 THEN '本部门' WHEN 4 THEN '本部门及下级'
                                             ELSE '自定义' END AS scope,
                           COALESCE(d.scope_value, '') AS orgs,
                           DATE_FORMAT(d.update_time, '%Y-%m-%d %H:%i') AS updatedAt,
                           '正常' AS status
                    FROM tb_core_data_scope d
                    WHERE d.delete_time = 0
                    ORDER BY d.update_time DESC
                    """,
                    List.of(Field.text("role", "scope_name"), Field.text("code", "scope_code"),
                            Field.text("orgs", "scope_value"), Field.scopeType("scope", "scope_type")),
                    Map.of("scope_code", "", "scope_type", 5))),

            Map.entry("role", Module.writable("tb_core_role",
                    """
                    SELECT r.id, r.name, COALESCE(r.alias, '') AS code,
                           (SELECT COUNT(*) FROM tb_core_user_role ur WHERE ur.role_id = r.id AND ur.delete_time = 0) AS members,
                           CONCAT((SELECT COUNT(*) FROM tb_core_role_menu rm WHERE rm.role_id = r.id AND rm.delete_time = 0), ' 项') AS menus,
                           '正常' AS status, DATE_FORMAT(r.create_time, '%Y-%m-%d') AS createdAt
                    FROM tb_core_role r
                    WHERE r.delete_time = 0
                    ORDER BY r.sort, r.create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("code", "alias")),
                    Map.of("tenant_code", "000000"))),

            // ==================== 系统管理 ====================
            Map.entry("client", Module.writable("tb_core_client",
                    """
                    SELECT id, COALESCE(name, '') AS name, client_code AS clientId,
                           'password, refresh_token' AS `grant`,
                           CONCAT(access_token_validity, 's') AS token, '正常' AS status
                    FROM tb_core_client
                    WHERE delete_time = 0
                    ORDER BY sort_num, create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("clientId", "client_code"),
                            Field.integer("token", "access_token_validity")),
                    Map.of("client_secret", "SCewmm", "login_limit", "NONE", "sort_num", 1,
                            "access_token_validity", 7200, "refresh_token_validity", 86400))),

            Map.entry("function", Module.writable("tb_core_function",
                    """
                    SELECT id, function_name AS name, COALESCE(route, '') AS path, code,
                           CASE function_type WHEN 0 THEN '按钮' WHEN 1 THEN '菜单' ELSE '接口' END AS type,
                           COALESCE(sort, 0) AS sort,
                           CASE WHEN is_hide = 1 THEN '停用' ELSE '正常' END AS status
                    FROM tb_core_function
                    WHERE delete_time = 0
                    ORDER BY sort, create_time
                    """,
                    List.of(Field.text("name", "function_name"), Field.text("path", "route"),
                            Field.text("code", "code"), Field.functionType("type", "function_type"),
                            Field.integer("sort", "sort"), Field.bool01("status", "is_hide")),
                    Map.of("function_type", 1, "is_hide", 0, "client_id", 0, "target", "_self"))),

            Map.entry("param", Module.writable("tb_core_param",
                    """
                    SELECT id, COALESCE(name, '') AS name, code AS `key`, `value`, '文本' AS type,
                           COALESCE(note, '') AS remark,
                           DATE_FORMAT(update_time, '%Y-%m-%d %H:%i') AS updatedAt
                    FROM tb_core_param
                    WHERE delete_time = 0
                    ORDER BY update_time DESC
                    """,
                    List.of(Field.text("name", "name"), Field.text("key", "code"),
                            Field.text("value", "value"), Field.text("remark", "note")),
                    Map.of())),

            Map.entry("city", Module.writable("tb_core_city",
                    """
                    SELECT c.id, c.name, c.code, c.level, COALESCE(c.parent_id, -1) AS parentId,
                           COALESCE(p.name, '') AS parent, c.sort,
                           CASE WHEN c.status = 1 THEN '正常' ELSE '停用' END AS status
                    FROM tb_core_city c
                    LEFT JOIN tb_core_city p ON p.id = c.parent_id
                    WHERE c.delete_time = 0
                    ORDER BY c.level, c.sort, c.code
                    """,
                    List.of(Field.text("name", "name"), Field.text("code", "code"),
                            Field.text("level", "level"), Field.integer("sort", "sort"),
                            Field.bool01("status", "status")),
                    Map.of("status", 1, "sort", 0, "parent_id", -1))),

            Map.entry("dict", Module.writable("tb_core_dict",
                    """
                    SELECT d.id, d.name, d.code, d.dict_type_code AS type,
                           CASE WHEN d.is_stop = 1 THEN '停用' ELSE '正常' END AS status,
                           COALESCE(d.note, '') AS remark,
                           DATE_FORMAT(d.update_time, '%Y-%m-%d %H:%i') AS updatedAt
                    FROM tb_core_dict d
                    WHERE d.delete_time = 0
                    ORDER BY d.dict_type_code, d.sort_num
                    """,
                    List.of(Field.text("name", "name"), Field.text("code", "code"),
                            Field.text("type", "dict_type_code"), Field.text("remark", "note"),
                            Field.bool01("status", "is_stop")),
                    Map.of("is_stop", 0, "locale", "zh", "sort_num", 0, "parent_id", -1, "pcode", "-1"))),

            // ==================== 资源管理 ====================
            Map.entry("sms", Module.writable("tb_resource_sms",
                    """
                    SELECT id, name, code, COALESCE(category, '') AS provider,
                           COALESCE(sign, '') AS sign, COALESCE(template, '') AS template,
                           '正常' AS status, DATE_FORMAT(update_time, '%Y-%m-%d') AS updatedAt
                    FROM tb_resource_sms
                    WHERE delete_time = 0
                    ORDER BY update_time DESC
                    """,
                    List.of(Field.text("name", "name"), Field.text("code", "code"),
                            Field.text("provider", "category"), Field.text("sign", "sign"),
                            Field.text("template", "template")),
                    Map.of("category", "ali"))),

            Map.entry("oss", Module.writable("tb_resource_oss",
                    """
                    SELECT id, COALESCE(name, '') AS name, COALESCE(category, '') AS type,
                           COALESCE(external_address, '') AS endpoint,
                           COALESCE(bucket_name, '') AS bucket, '正常' AS status
                    FROM tb_resource_oss
                    WHERE delete_time = 0
                    ORDER BY id
                    """,
                    List.of(Field.text("name", "name"), Field.text("type", "category"),
                            Field.text("endpoint", "external_address"), Field.text("bucket", "bucket_name")),
                    Map.of("category", "服务器", "code", "SERVER", "is_system", 0, "is_default", 0))),

            Map.entry("file", Module.readonly("tb_resource_file",
                    """
                    SELECT id, COALESCE(name, '') AS name, COALESCE(path, '') AS path,
                           COALESCE(file_type, '') AS type, COALESCE(file_size, 0) AS size,
                           '' AS uploader, COALESCE(storage_type, '') AS storage,
                           COALESCE(note, '') AS note,
                           DATE_FORMAT(create_time, '%Y-%m-%d %H:%i') AS uploadedAt
                    FROM tb_resource_file
                    WHERE delete_time = 0
                    ORDER BY create_time DESC
                    """)),

            // ==================== 日志 ====================
            Map.entry("errorLog", Module.readonly("tb_log_error",
                    """
                    SELECT id, COALESCE(server_name, '') AS app, COALESCE(exception_name, '系统异常') AS type,
                           COALESCE(url, '') AS path, COALESCE(oper_name, '') AS `user`,
                           COALESCE(message, '') AS message,
                           DATE_FORMAT(create_time, '%Y-%m-%d %H:%i:%s') AS time, '异常' AS status
                    FROM tb_log_error
                    WHERE delete_time = 0
                    ORDER BY create_time DESC
                    """)),

            Map.entry("operateLog", Module.readonly("tb_log_operate",
                    """
                    SELECT id, COALESCE(title, '') AS module, COALESCE(oper_name, '') AS `user`,
                           COALESCE(business_type, '') AS action, COALESCE(oper_ip, '') AS ip,
                           COALESCE(cost_ms, 0) AS cost, COALESCE(url, '') AS url,
                           DATE_FORMAT(create_time, '%Y-%m-%d %H:%i:%s') AS time,
                           CASE WHEN status = 0 THEN '成功' ELSE '异常' END AS status
                    FROM tb_log_operate
                    WHERE delete_time = 0
                    ORDER BY create_time DESC
                    """)),

            // ==================== 监控 / 网关 ====================
            Map.entry("monitorLink", Module.readonly("tb_ui_monitor",
                    """
                    SELECT id, name AS service, endpoint AS instance, 100 AS health,
                           CONCAT(latency, 'ms') AS p95, status, note,
                           DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                    FROM tb_ui_monitor WHERE module = 'link' AND delete_time = 0 ORDER BY id
                    """)),
            Map.entry("monitorApp", Module.readonly("tb_ui_monitor",
                    """
                    SELECT id, name AS app, 1 AS instances, 0 AS cpu, endpoint AS memory,
                           0 AS gc, status, DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                    FROM tb_ui_monitor WHERE module = 'app' AND delete_time = 0 ORDER BY id
                    """)),
            Map.entry("monitorElk", Module.readonly("tb_ui_monitor",
                    """
                    SELECT id, name AS `index`, 0 AS docs, endpoint AS size, CONCAT(latency, '/s') AS rate,
                           status, DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                    FROM tb_ui_monitor WHERE module = 'elk' AND delete_time = 0 ORDER BY id
                    """)),

            Map.entry("registry", Module.readonly("tb_core_client",
                    """
                    SELECT id, COALESCE(name, '') AS service, 1 AS instances, client_code AS version,
                           '在线' AS status, DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS registeredAt
                    FROM tb_core_client WHERE delete_time = 0 ORDER BY create_time
                    """)),

            Map.entry("limit", Module.readonly("tb_core_param",
                    """
                    SELECT id, name AS resource, `value` AS threshold, 0 AS qps, '固定窗口' AS strategy,
                           '启用' AS status,
                           DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                    FROM tb_core_param
                    WHERE delete_time = 0 AND (code LIKE '%LIMIT%' OR code LIKE '%RATE%' OR name LIKE '%限流%')
                    ORDER BY update_time DESC
                    """)),

            // ==================== 模型 / 音色 / 变量 ====================
            Map.entry("models", Module.writable("call_model",
                    """
                    SELECT id, name, provider,
                           CASE `type` WHEN 1 THEN '文本对话' WHEN 2 THEN '实时语音'
                                     WHEN 3 THEN '语音识别' WHEN 4 THEN '语音合成' ELSE '其他' END AS type,
                           url AS baseUrl, api_key AS `key`, '正常' AS status, 0 AS latency, 0 AS `usage`,
                           DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                    FROM call_model WHERE delete_time = 0 ORDER BY create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("provider", "provider"),
                            Field.functionType("type", "type"), Field.text("baseUrl", "url"),
                            Field.text("key", "api_key")),
                    Map.of("type", 1, "model", "", "url", "", "api_key", ""))),

            Map.entry("voices", Module.writable("call_model_voice",
                    """
                    SELECT v.id, COALESCE(v.voice_id, v.name) AS name, v.name AS display,
                           COALESCE(v.description, '') AS `desc`, '' AS gender, '中文' AS lang,
                           COALESCE(m.provider, '') AS provider, '' AS scene,
                           CASE WHEN v.status = 1 THEN '启用' ELSE '停用' END AS status, 0 AS hot,
                           v.model_id AS modelId, v.voice_id AS voiceId,
                           COALESCE(v.voice_file, '') AS voiceFile
                    FROM call_model_voice v
                    LEFT JOIN call_model m ON m.id = v.model_id AND m.delete_time = 0
                    WHERE v.delete_time = 0 ORDER BY v.create_time
                    """,
                    List.of(Field.text("name", "voice_id"), Field.text("display", "name"),
                            Field.text("desc", "description"), Field.integer("modelId", "model_id"),
                            Field.text("voiceFile", "voice_file"), Field.bool01("status", "status")),
                    Map.of("description", "", "model_id", 0, "voice_id", "", "voice_file", "", "create_type", 1, "status", 1))),

            Map.entry("variables", Module.writable("call_variable",
                    """
                    SELECT id, name, name AS label, method AS type, '全局' AS scope, url AS value,
                           COALESCE(JSON_UNQUOTE(JSON_EXTRACT(variable_info, '$.description')), '') AS `desc`,
                           DATE_FORMAT(update_time, '%Y-%m-%d %H:%i:%s') AS updatedAt
                    FROM call_variable WHERE delete_time = 0 ORDER BY create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("value", "url"),
                            Field.text("type", "method")),
                    Map.of("url", "", "method", "GET", "status", 0))),

            Map.entry("ivrRoutes", Module.writable("ivr_call_route",
                    """
                    SELECT id, route_name AS name, route_code AS code,
                           CASE process WHEN 1 THEN '呼入' ELSE '呼出' END AS direction,
                           CASE WHEN status = 1 THEN '已发布' ELSE '草稿' END AS status,
                           priority AS sort, COALESCE(flow, '') AS flow,
                           0 AS nodes,
                           COALESCE(DATE_FORMAT(update_time, '%Y-%m-%d %H:%i'), '') AS updated
                    FROM ivr_call_route WHERE delete_time = 0 ORDER BY priority, create_time
                    """,
                    List.of(Field.text("name", "route_name"), Field.text("code", "route_code"),
                            Field.integer("sort", "priority"), Field.text("flow", "flow"),
                            Field.bool01("status", "status")),
                    Map.of("process", 1, "status", 0, "type", 2, "priority", 0))),

            // ==================== 呼叫业务 ====================
            Map.entry("lines", Module.writable("call_line",
                    """
                    SELECT id, name, number, host, port, protocol, type, channels, used, status,
                           DATE_FORMAT(register_at, '%Y-%m-%d %H:%i:%s') AS registerAt
                    FROM call_line WHERE delete_time = 0 ORDER BY create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("number", "number"),
                            Field.text("host", "host"), Field.integer("port", "port"),
                            Field.text("protocol", "protocol"), Field.text("type", "type"),
                            Field.integer("channels", "channels")),
                    Map.of("port", 5060, "protocol", "UDP", "type", "呼入中继", "channels", 30,
                            "used", 0, "status", "待注册"))),

            Map.entry("agents", Module.writable("call_agent",
                    """
                    SELECT a.id, a.name, COALESCE(a.description, '') AS `desc`,
                           COALESCE(m.provider, '') AS provider, COALESCE(m.name, m.model, '') AS model,
                           COALESCE((SELECT v.name FROM call_model_voice v
                                     WHERE v.voice_id = a.voice COLLATE utf8mb4_unicode_ci
                                       AND v.delete_time = 0 LIMIT 1), a.voice, '') AS voice,
                           COALESCE(a.kb, '') AS kb, COALESCE(a.kb_id, '') AS kbId,
                           CASE WHEN a.status = 1 THEN '启用' ELSE '停用' END AS status,
                           0 AS calls, 0 AS satisfaction, '#2f6bff' AS color, 'bot' AS icon,
                           COALESCE(a.greeting, '') AS greeting, COALESCE(a.instructions, '') AS prompt,
                           a.model_id AS modelId, COALESCE(a.voice, '') AS voiceId
                    FROM call_agent a
                    LEFT JOIN call_model m ON m.id = a.model_id AND m.delete_time = 0
                    WHERE a.delete_time = 0 ORDER BY a.create_time DESC
                    """,
                    List.of(Field.text("name", "name"), Field.text("desc", "description"),
                            Field.text("provider", "provider"), Field.modelId("model", "model_id"),
                            Field.text("voice", "voice"), Field.text("kb", "kb"),
                            Field.text("kbId", "kb_id"), Field.text("greeting", "greeting"),
                            Field.text("prompt", "instructions"), Field.bool("status", "status")),
                    Map.of("provider", "通义千问", "model_id", 0, "status", false))),

            Map.entry("outbound", Module.writable("ivr_out_task",
                    """
                    SELECT t.id, t.name, COALESCE(a.name, '') AS agent, t.line_id AS line,
                           (SELECT COUNT(*) FROM ivr_out_task_call c
                            WHERE c.task_id = t.id AND c.delete_time = 0) AS total,
                           (SELECT COUNT(*) FROM ivr_out_task_call c
                            WHERE c.task_id = t.id AND c.delete_time = 0 AND c.status = 1) AS done,
                           (SELECT COUNT(*) FROM ivr_out_task_call c
                            WHERE c.task_id = t.id AND c.delete_time = 0 AND c.call_result = 1) AS connected,
                           CASE t.status WHEN 1 THEN '执行中' WHEN 2 THEN '已完成'
                                         WHEN 3 THEN '已暂停' ELSE '待执行' END AS status,
                           t.robot_num AS concurrency,
                           DATE_FORMAT(COALESCE(t.start_date, t.create_time), '%Y-%m-%d %H:%i:%s') AS startAt,
                           COALESCE(NULLIF(u.user_name, ''), '系统') AS creator
                    FROM ivr_out_task t
                    LEFT JOIN call_agent a ON a.id = t.agent_route_id AND a.delete_time = 0
                    LEFT JOIN tb_core_user u ON u.id = t.create_user
                    WHERE t.delete_time = 0 ORDER BY t.create_time DESC
                    """,
                    List.of(Field.text("name", "name"), Field.integer("concurrency", "robot_num"),
                            Field.text("line", "line_id"), Field.date("startAt", "start_date"),
                            Field.taskStatus("status", "status")),
                    Map.of("priorities", 1, "rest_seconds", 0, "start_way", 1, "robot_num", 1,
                            "line_id", "SIP-01", "agent_route_id", 0, "status", 0))),

            Map.entry("seats", Module.writable("call_seat",
                    """
                    SELECT id, name, username, extension, group_name AS `group`, role, phone, status,
                           DATE_FORMAT(login_at, '%Y-%m-%d %H:%i:%s') AS loginAt,
                           calls, avg_duration AS avg FROM call_seat WHERE delete_time = 0 ORDER BY create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("username", "username"),
                            Field.text("extension", "extension"), Field.text("group", "group_name"),
                            Field.text("role", "role"), Field.text("phone", "phone"),
                            Field.text("status", "status")),
                    Map.of("status", "离线", "calls", 0, "avg", "00:00"))),

            Map.entry("groups", Module.writable("call_seat_group",
                    """
                    SELECT id, name, leader, members, strategy, max_wait AS maxWait,
                           today_calls AS todayCalls, answer_rate AS answerRate, status
                    FROM call_seat_group WHERE delete_time = 0 ORDER BY create_time
                    """,
                    List.of(Field.text("name", "name"), Field.text("leader", "leader"),
                            Field.integer("members", "members"), Field.text("strategy", "strategy"),
                            Field.integer("maxWait", "max_wait"), Field.text("status", "status")),
                    Map.of("members", 0, "strategy", "轮询", "max_wait", 60, "today_calls", 0,
                            "answer_rate", 0, "status", "启用"))),

            Map.entry("seatCalls", Module.readonly("call_info",
                    """
                    SELECT c.id, c.id AS callId, COALESCE(c.extension, '') AS seat,
                           COALESCE(c.extension, '') AS extension, COALESCE(c.phone, '') AS phone,
                           CASE c.type WHEN 1 THEN '呼入' WHEN 2 THEN '呼出' ELSE '内部' END AS direction,
                           DATE_FORMAT(c.call_time, '%Y-%m-%d %H:%i:%s') AS startAt,
                           COALESCE(TIME_FORMAT(SEC_TO_TIME(TIMESTAMPDIFF(SECOND, c.answer_time, c.hangup_time)), '%H:%i'), '00:00') AS duration,
                           CASE WHEN c.state = 2 THEN '通话中' ELSE '已结束' END AS status,
                           CASE WHEN c.hangup_state = 1000 THEN '已解决' ELSE '未解决' END AS result
                    FROM call_info c
                    WHERE c.delete_time = 0 AND c.extension IS NOT NULL
                    ORDER BY c.call_time DESC
                    """)),

            Map.entry("seatMiss", Module.writable("call_info",
                    """
                    SELECT c.id, c.id AS callId, COALESCE(c.phone, '') AS phone,
                           COALESCE(c.channel_line, '未分组') AS `group`, '0s' AS queueWait, '0s' AS ringTime,
                           COALESCE(c.hangup_cause, '未接听') AS reason,
                           DATE_FORMAT(c.call_time, '%Y-%m-%d %H:%i:%s') AS happenAt,
                           COALESCE(c.callback_status, '未回拨') AS callback
                    FROM call_info c
                    WHERE c.delete_time = 0 AND c.hangup_state = 1002
                    ORDER BY c.call_time DESC
                    """,
                    List.of(Field.text("callback", "callback_status")), Map.of()))
    );

    public static Module get(String module) {
        return MODULES.get(module);
    }
}
