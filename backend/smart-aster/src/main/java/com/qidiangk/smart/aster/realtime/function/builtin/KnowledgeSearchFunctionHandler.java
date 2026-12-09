package com.qidiangk.smart.aster.realtime.function.builtin;

import cn.hutool.core.thread.ThreadUtil;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.qidiangk.smart.aster.service.MaxKbKnowledgeService;
import com.qidiangk.smart.aster.realtime.function.FunctionCallHandler;
import com.qidiangk.smart.aster.realtime.function.FunctionCallRequest;
import com.qidiangk.smart.aster.realtime.function.FunctionCallResult;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import top.jpower.core.util.utils.Fc;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.function.Consumer;

/**
 * 内置知识库检索工具：智能体绑定了 MaxKB 知识库后，业务问题先检索再回答。
 * <br/>
 * 模型流程：客户提出业务/政策/流程/投诉类问题 → 调用本工具 → 后端从绑定知识库
 * 拉取段落并按相关度匹配 → 返回命中内容 → 模型严格依据检索结果回答。
 * 检索未命中时返回明确信号，模型按系统提示词的兜底话术回复，不再凭模型知识编造。
 * <br/>
 * 知识库 ID 取自智能体配置（{@code call_agent.kb_id}，经 {@code TurnContext} 的会话配置下发），
 * 未绑定知识库的智能体不下发本工具的调用价值（工具仍注册，但调用会得到明确失败提示）。
 *
 * @author mr.g
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class KnowledgeSearchFunctionHandler implements FunctionCallHandler {

    /** 模型路由键；数据库同名工具会覆盖本内置实现 */
    public static final String TOOL_NAME = "search_knowledge_base";

    private final MaxKbKnowledgeService maxKbKnowledgeService;
    private final ObjectMapper objectMapper;

    @Override
    public Map<String, Object> toolDefinition() {
        Map<String, Object> question = new LinkedHashMap<>();
        question.put("type", "string");
        question.put("description", "客户的问题原文，尽量保留完整语义，不要改写或截断");

        Map<String, Object> properties = new LinkedHashMap<>();
        properties.put("question", question);

        Map<String, Object> tool = new LinkedHashMap<>();
        tool.put("type", "function");
        tool.put("name", TOOL_NAME);
        tool.put("description",
                "检索智能体绑定的知识库。当客户提出业务、政策、办理流程、投诉受理等业务问题时必须先调用本工具，"
                        + "再严格依据检索结果回答；检索未命中时按系统提示词的兜底话术回复。"
                        + "寒暄、简单应答、转人工等非业务诉求无需调用本工具。");
        tool.put("parameters", properties);
        return tool;
    }

    @Override
    public boolean supports(FunctionCallRequest request) {
        return TOOL_NAME.equals(request.getName());
    }

    @Override
    public void handle(FunctionCallRequest request, com.qidiangk.smart.aster.realtime.intercept.TurnContext context,
                       Consumer<FunctionCallResult> callback) {
        String callId = request.getCallId();
        ThreadUtil.execAsync(() -> {
            try {
                String kbId = context.getConfig() == null ? "" : Fc.toStr(context.getConfig().getKbId()).trim();
                if (Fc.isBlank(kbId)) {
                    log.warn("[Realtime] 知识库检索跳过: 智能体未绑定知识库, channel={}", context.getChannelName());
                    callback.accept(FunctionCallResult.fail(callId,
                            "当前智能体未绑定知识库，无法检索。请按系统提示词的兜底话术回复客户。"));
                    return;
                }
                String question = extractQuestion(request, context);
                if (Fc.isBlank(question)) {
                    callback.accept(FunctionCallResult.fail(callId, "未能从客户话语中提取问题，请引导客户补充说明。"));
                    return;
                }
                List<Map<String, Object>> hits = maxKbKnowledgeService.searchParagraphs(kbId, question, 3);
                if (hits.isEmpty()) {
                    log.info("[Realtime] 知识库检索未命中, channel={}, kbId={}, question={}",
                            context.getChannelName(), kbId, question);
                    callback.accept(FunctionCallResult.success(callId,
                            "【知识库检索结果】未命中相关内容。请按系统提示词的兜底话术回复客户，不要自行编造答案。"));
                    return;
                }
                StringBuilder sb = new StringBuilder("【知识库检索结果】共命中 ").append(hits.size())
                        .append(" 条（按相关度降序），请严格依据以下内容回答客户问题：\n");
                int index = 1;
                for (Map<String, Object> hit : hits) {
                    String title = Fc.toStr(hit.get("title"));
                    String content = Fc.toStr(hit.get("content"));
                    sb.append("\n").append(index++).append(". ");
                    if (Fc.isNotBlank(title)) {
                        sb.append("【").append(title).append("】\n");
                    }
                    sb.append(content);
                }
                sb.append("\n若以上内容不足以完整回答，请按系统提示词的兜底话术补充说明，不要编造。");
                log.info("[Realtime] 知识库检索命中 {} 条, channel={}, kbId={}, question={}",
                        hits.size(), context.getChannelName(), kbId, question);
                callback.accept(FunctionCallResult.success(callId, sb.toString()));
            } catch (Exception e) {
                log.warn("[Realtime] 知识库检索失败, channel={}==>>{}", context.getChannelName(), e.getMessage());
                callback.accept(FunctionCallResult.fail(callId,
                        "知识库检索暂不可用（" + e.getMessage() + "）。请按系统提示词的兜底话术回复客户。"));
            }
        });
    }

    /** 从工具入参取问题原文；模型未传参时退化为当前轮客户话语 */
    private String extractQuestion(FunctionCallRequest request,
                                   com.qidiangk.smart.aster.realtime.intercept.TurnContext context) {
        try {
            JsonNode root = objectMapper.readTree(Fc.toStr(request.getArguments()));
            String question = root.path("question").asText("");
            if (Fc.isNotBlank(question)) {
                return question.trim();
            }
        } catch (Exception e) {
            log.debug("[Realtime] 解析检索工具入参失败, 回退当前轮客户话语==>>{}", e.getMessage());
        }
        return Fc.toStr(context.getUserText()).trim();
    }
}