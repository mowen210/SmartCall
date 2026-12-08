package com.qidiangk.smart.aster.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * MaxKB 知识库同步服务。
 * <p>使用 MaxKB 管理端账号登录，读取默认工作空间的知识库列表。凭据只从
 * {@code maxkb.username}/{@code maxkb.password} 读取，不返回给前端。</p>
 */
@Slf4j
@Service
public class MaxKbKnowledgeService {

    private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
    private static final Duration REQUEST_TIMEOUT = Duration.ofSeconds(20);

    private final ObjectMapper objectMapper;
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(CONNECT_TIMEOUT)
            .build();

    @Value("${maxkb.baseUrl:http://127.0.0.1:8080/}")
    private String baseUrl;
    @Value("${maxkb.username:admin}")
    private String username;
    @Value("${maxkb.password:}")
    private String password;

    private volatile String cachedToken;
    private volatile Instant tokenExpireAt = Instant.EPOCH;

    public MaxKbKnowledgeService(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    public List<Map<String, Object>> listKnowledgeBases() {
        String token = token();
        JsonNode root = get(apiBase() + "/workspace/default/knowledge", token);
        JsonNode data = root.path("data");
        JsonNode records = data.isArray() ? data : data.path("records");
        if (!records.isArray()) {
            records = data.path("data");
        }
        if (!records.isArray()) {
            throw new IllegalStateException("MaxKB 返回格式无法识别，请检查 MaxKB 版本与接口路径");
        }
        List<Map<String, Object>> result = new ArrayList<>();
        for (JsonNode item : records) {
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("id", text(item, "id"));
            row.put("name", text(item, "name"));
            row.put("desc", firstText(item, "desc", "description", "remark"));
            row.put("documentCount", number(item, "document_count", "documentCount", "doc_count"));
            row.put("charCount", number(item, "char_length", "charCount", "character_count"));
            row.put("type", text(item, "type"));
            result.add(row);
        }
        return result;
    }

    private String token() {
        if (cachedToken != null && Instant.now().isBefore(tokenExpireAt)) {
            return cachedToken;
        }
        if (password == null || password.isBlank()) {
            throw new IllegalStateException("未配置 MaxKB 密码，请在后端 MAXKB_PASSWORD 中配置");
        }
        Map<String, String> body = Map.of("username", username, "password", password);
        JsonNode root = post(apiBase() + "/user/login", body);
        String token = firstText(root.path("data"), "token", "access_token");
        if (token.isBlank()) {
            throw new IllegalStateException("MaxKB 登录失败：" + message(root));
        }
        cachedToken = token;
        tokenExpireAt = Instant.now().plus(Duration.ofMinutes(50));
        return token;
    }

    private JsonNode post(String url, Object body) {
        try {
            String json = objectMapper.writeValueAsString(body);
            HttpRequest request = HttpRequest.newBuilder(URI.create(url))
                    .timeout(REQUEST_TIMEOUT)
                    .header("Content-Type", "application/json; charset=UTF-8")
                    .POST(HttpRequest.BodyPublishers.ofString(json, StandardCharsets.UTF_8))
                    .build();
            return send(request);
        } catch (IllegalStateException e) {
            throw e;
        } catch (Exception e) {
            throw new IllegalStateException("无法连接 MaxKB：" + e.getMessage(), e);
        }
    }

    private JsonNode get(String url, String token) {
        try {
            HttpRequest request = HttpRequest.newBuilder(URI.create(url))
                    .timeout(REQUEST_TIMEOUT)
                    .header("Accept", "application/json")
                    .header("Authorization", "Bearer " + token)
                    .GET()
                    .build();
            return send(request);
        } catch (IllegalStateException e) {
            throw e;
        } catch (Exception e) {
            throw new IllegalStateException("无法连接 MaxKB：" + e.getMessage(), e);
        }
    }

    private JsonNode send(HttpRequest request) throws Exception {
        HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
        JsonNode root;
        try {
            root = objectMapper.readTree(response.body());
        } catch (Exception e) {
            throw new IllegalStateException("MaxKB 返回非 JSON 数据（HTTP " + response.statusCode() + "）");
        }
        if (response.statusCode() == 401 || response.statusCode() == 403) {
            cachedToken = null;
            tokenExpireAt = Instant.EPOCH;
        }
        int code = root.path("code").asInt(response.statusCode());
        if (response.statusCode() >= 400 || (code != 0 && code != 200)) {
            throw new IllegalStateException("MaxKB：" + message(root));
        }
        return root;
    }

    private String apiBase() {
        String base = baseUrl == null ? "" : baseUrl.trim();
        if (base.isEmpty()) {
            base = "http://127.0.0.1:8080/";
        }
        while (base.endsWith("/")) {
            base = base.substring(0, base.length() - 1);
        }
        return base + "/admin/api";
    }

    private String message(JsonNode root) {
        String message = firstText(root, "message", "msg", "detail");
        return message.isBlank() ? "未知错误" : message;
    }

    private String text(JsonNode node, String field) {
        JsonNode value = node == null ? null : node.get(field);
        return value == null || value.isNull() ? "" : value.asText("");
    }

    private String firstText(JsonNode node, String... fields) {
        for (String field : fields) {
            String value = text(node, field);
            if (!value.isBlank()) {
                return value;
            }
        }
        return "";
    }

    private int number(JsonNode node, String... fields) {
        for (String field : fields) {
            JsonNode value = node == null ? null : node.get(field);
            if (value != null && value.isNumber()) {
                return value.asInt();
            }
            if (value != null && !value.isNull()) {
                try {
                    return Integer.parseInt(value.asText());
                } catch (NumberFormatException ignored) {
                    // 尝试下一个别名
                }
            }
        }
        return 0;
    }
}
