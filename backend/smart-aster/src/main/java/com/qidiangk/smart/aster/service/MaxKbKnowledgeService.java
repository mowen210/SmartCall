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
import java.util.Set;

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

    // ───────────────────────── 知识库检索（实时通话工具用） ─────────────────────────

    /** 段落缓存 TTL：管理端接口拉全量段落代价高，命中测试式检索按缓存匹配即可 */
    private static final java.time.Duration PARAGRAPH_CACHE_TTL = java.time.Duration.ofMinutes(10);

    private final java.util.concurrent.ConcurrentHashMap<String, CachedParagraphs> paragraphCache =
            new java.util.concurrent.ConcurrentHashMap<>();

    private static final class CachedParagraphs {
        final List<Map<String, Object>> paragraphs;
        final java.time.Instant expireAt;

        CachedParagraphs(List<Map<String, Object>> paragraphs) {
            this.paragraphs = paragraphs;
            this.expireAt = java.time.Instant.now().plus(PARAGRAPH_CACHE_TTL);
        }
    }

    /**
     * 检索知识库段落：拉取全量段落（带缓存）后按字符二元组相关度本地匹配。
     * <br/>
     * 实时通话工具 {@code search_knowledge_base} 使用；MaxKB 侧语义检索接口按版本差异较大，
     * 这里复用已验证的管理端段落列表接口，保证可用性。
     *
     * @param knowledgeId 知识库 ID
     * @param query       客户问题原文
     * @param topK        返回条数
     * @return 命中段落（title/content/score，按相关度降序）；未命中或不可用返回空列表
     */
    public List<Map<String, Object>> searchParagraphs(String knowledgeId, String query, int topK) {
        if (knowledgeId == null || knowledgeId.isBlank() || query == null || query.isBlank()) {
            return List.of();
        }
        List<Map<String, Object>> paragraphs = paragraphs(knowledgeId);
        if (paragraphs.isEmpty()) {
            return List.of();
        }
        Set<String> shingles = bigrams(query);
        List<Map<String, Object>> scored = new ArrayList<>();
        for (Map<String, Object> paragraph : paragraphs) {
            String title = String.valueOf(paragraph.getOrDefault("title", ""));
            String problems = String.valueOf(paragraph.getOrDefault("problems", ""));
            String content = String.valueOf(paragraph.getOrDefault("content", ""));
            String haystack = title + "\n" + problems + "\n" + content;
            double score = shingles.isEmpty() ? 0.0 : overlap(haystack, shingles);
            if (!query.isBlank() && haystack.contains(query.trim())) {
                score = Math.min(1.0, score + 0.3);
            }
            if (score < 0.25) {
                continue;
            }
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("title", title);
            row.put("content", content);
            row.put("score", Math.round(score * 1000) / 1000.0);
            scored.add(row);
        }
        scored.sort((a, b) -> Double.compare((double) b.get("score"), (double) a.get("score")));
        return scored.subList(0, Math.min(Math.max(1, topK), scored.size()));
    }

    /** 分页拉取知识库全部段落（带缓存）。
     * <br/>
     * MaxKB 的结构是 知识库 → 文档 → 段落：段落接口挂在文档下（/document/{docId}/paragraph），
     * 没有按知识库直连段落的路由，直连会 404；因此先分页列文档，再逐文档分页拉段落。
     */
    private List<Map<String, Object>> paragraphs(String knowledgeId) {
        CachedParagraphs cached = paragraphCache.get(knowledgeId);
        if (cached != null && java.time.Instant.now().isBefore(cached.expireAt)) {
            return cached.paragraphs;
        }
        List<Map<String, Object>> list = new ArrayList<>();
        String token = token();
        // ── 1. 分页列文档 ──
        List<String> documentIds = new ArrayList<>();
        for (int page = 1; page <= 20; page++) {
            JsonNode root = get(apiBase() + "/workspace/default/knowledge/" + knowledgeId
                    + "/document?page=" + page + "&page_size=50", token);
            JsonNode data = root.path("data");
            JsonNode records = data.path("records");
            if (!records.isArray()) {
                records = data.isArray() ? data : data.path("data");
            }
            if (!records.isArray()) {
                break;
            }
            int before = documentIds.size();
            for (JsonNode item : records) {
                String docId = text(item, "id");
                if (!docId.isBlank()) {
                    documentIds.add(docId);
                }
            }
            if (records.size() == 0 || documentIds.size() == before) {
                break;
            }
        }
        if (documentIds.isEmpty()) {
            paragraphCache.put(knowledgeId, new CachedParagraphs(list));
            return list;
        }
        // ── 2. 逐文档分页拉段落 ──
        for (String docId : documentIds) {
            for (int page = 1; page <= 20; page++) {
                JsonNode root = get(apiBase() + "/workspace/default/knowledge/" + knowledgeId
                        + "/document/" + docId + "/paragraph?page=" + page + "&page_size=100", token);
                JsonNode data = root.path("data");
                JsonNode records = data.path("records");
                if (!records.isArray()) {
                    records = data.isArray() ? data : data.path("data");
                }
                if (!records.isArray()) {
                    break;
                }
                int before = list.size();
                for (JsonNode item : records) {
                    String content = text(item, "content");
                    if (content.isBlank()) {
                        continue;
                    }
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("id", text(item, "id"));
                    row.put("title", firstText(item, "title", "name"));
                    row.put("content", content);
                    row.put("problems", problems(item));
                    list.add(row);
                }
                if (records.size() == 0 || list.size() == before) {
                    break;
                }
            }
        }
        paragraphCache.put(knowledgeId, new CachedParagraphs(list));
        return list;
    }

    /** 关联问题列表：兼容数组对象与字符串两种返回 */
    private String problems(JsonNode item) {
        JsonNode problem = item.path("problem");
        if (problem.isArray()) {
            StringBuilder sb = new StringBuilder();
            for (JsonNode node : problem) {
                String value = node.isTextual() ? node.asText("") : firstText(node, "content", "problem");
                if (!value.isBlank()) {
                    if (sb.length() > 0) {
                        sb.append('\n');
                    }
                    sb.append(value);
                }
            }
            return sb.toString();
        }
        return text(item, "problem");
    }

    /** 查询词与文本的字符二元组重合度（0~1），中文短问句的轻量相关度 */
    private double overlap(String haystack, Set<String> shingles) {
        if (shingles.isEmpty()) {
            return 0.0;
        }
        int matched = 0;
        for (String shingle : shingles) {
            if (haystack.contains(shingle)) {
                matched++;
            }
        }
        return (double) matched / shingles.size();
    }

    /** 去掉标点后取相邻字符二元组 */
    private Set<String> bigrams(String text) {
        String normalized = text == null ? "" : text.replaceAll("[\\s，。？！、,.?!:：;；\"']", "");
        Set<String> set = new java.util.LinkedHashSet<>();
        if (normalized.length() < 2) {
            if (!normalized.isEmpty()) {
                set.add(normalized);
            }
            return set;
        }
        for (int i = 0; i < normalized.length() - 1; i++) {
            set.add(normalized.substring(i, i + 2));
        }
        return set;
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
            throw new IllegalStateException("MaxKB 接口 " + request.uri().getPath()
                    + " 返回异常(" + message(root) + ")");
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
