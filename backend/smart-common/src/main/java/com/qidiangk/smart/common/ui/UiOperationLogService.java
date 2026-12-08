package com.qidiangk.smart.common.ui;

import cn.hutool.core.util.IdUtil;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import top.jpower.core.auth.dto.UserInfo;
import top.jpower.core.auth.utils.ShieldUtil;
import top.jpower.core.util.utils.WebUtil;

import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.Map;

/**
 * 页面操作日志。
 * <p>记录页面增删改的操作账号、IP、模块、动作、耗时与结果，写入 {@code tb_log_operate}。</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class UiOperationLogService {

    private static final Map<String, String> MODULE_LABELS = Map.ofEntries(
            Map.entry("tenant", "租户设置"),
            Map.entry("org", "组织管理"),
            Map.entry("post", "岗位管理"),
            Map.entry("user", "用户管理"),
            Map.entry("dataScope", "数据权限"),
            Map.entry("role", "角色权限"),
            Map.entry("client", "客户端管理"),
            Map.entry("function", "功能权限"),
            Map.entry("param", "参数配置"),
            Map.entry("city", "城市管理"),
            Map.entry("dict", "数据字典"),
            Map.entry("sms", "短信配置"),
            Map.entry("oss", "对象存储"),
            Map.entry("file", "文件管理"),
            Map.entry("errorLog", "错误日志"),
            Map.entry("operateLog", "操作日志"),
            Map.entry("monitorLink", "链路监控"),
            Map.entry("monitorApp", "应用监控"),
            Map.entry("monitorElk", "ELK 监控"),
            Map.entry("registry", "注册中心"),
            Map.entry("limit", "接口限流"),
            Map.entry("models", "模型设置"),
            Map.entry("voices", "音色管理"),
            Map.entry("variables", "变量管理"),
            Map.entry("ivrRoutes", "IVR 路由"),
            Map.entry("lines", "线路管理"),
            Map.entry("agents", "智能体"),
            Map.entry("outbound", "外呼任务"),
            Map.entry("seats", "坐席配置"),
            Map.entry("groups", "坐席组"),
            Map.entry("seatCalls", "坐席通话"),
            Map.entry("seatMiss", "坐席呼损")
    );

    private final JdbcTemplate jdbc;

    public void success(String module, String action, Object recordId, long startedNanos) {
        write(module, action, recordId, startedNanos, null);
    }

    public void failure(String module, String action, Object recordId, String error, long startedNanos) {
        write(module, action, recordId, startedNanos, error);
    }

    private void write(String module, String action, Object recordId, long startedNanos, String error) {
        try {
            HttpServletRequest request = WebUtil.getRequest();
            UserInfo user = ShieldUtil.getUser();
            String operName = user == null ? "系统" : firstNonBlank(user.getNickName(), user.getLoginId(), "系统");
            long operUser = user == null || user.getUserId() == null ? 1L : user.getUserId();
            String ip = request == null ? "" : firstNonBlank(WebUtil.getIp(request), "");
            String url = request == null ? "" : firstNonBlank(request.getRequestURI(), "");
            String method = request == null ? "" : firstNonBlank(request.getMethod(), "");
            String clientCode = request == null ? "" : firstNonBlank(request.getHeader("clientCode"), "admin");
            String title = MODULE_LABELS.getOrDefault(module, module);
            String record = recordId == null ? "" : String.valueOf(recordId);
            int costMs = startedNanos <= 0 ? 0 : (int) Math.min(Integer.MAX_VALUE, (System.nanoTime() - startedNanos) / 1_000_000);
            Timestamp now = Timestamp.valueOf(LocalDateTime.now());

            jdbc.update("""
                            INSERT INTO tb_log_operate
                            (id, server_name, url, method, method_class, method_name, oper_ip, oper_name,
                             oper_user_type, client_code, title, business_type, content, error_msg, record_id,
                             create_user, create_time, update_user, update_time, status, cost_ms, delete_time)
                            VALUES (?, 'smart-boot', ?, ?, 'UiDataService', ?, ?, ?, 0, ?, ?, ?, ?, ?, ?,
                                    ?, ?, ?, ?, ?, ?, 0)
                            """,
                    IdUtil.getSnowflakeNextId(), cut(url, 50), cut(method, 8), cut(action, 50),
                    cut(ip, 20), cut(operName, 50), cut(clientCode, 20), cut(title, 50), cut(action, 10),
                    cut("模块：" + title + "；记录ID：" + record, 2000), cut(error, 2000), record,
                    operUser, now, operUser, now, error == null || error.isBlank() ? 0 : 1, costMs);
        } catch (Exception e) {
            log.warn("写入页面操作日志失败 module={} action={}: {}", module, action, e.getMessage());
        }
    }

    private String firstNonBlank(String... values) {
        for (String value : values) {
            if (value != null && !value.isBlank()) {
                return value;
            }
        }
        return "";
    }

    private String cut(String value, int max) {
        if (value == null) {
            return "";
        }
        return value.length() <= max ? value : value.substring(0, max);
    }
}
