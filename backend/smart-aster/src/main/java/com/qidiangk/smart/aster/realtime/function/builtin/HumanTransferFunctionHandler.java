package com.qidiangk.smart.aster.realtime.function.builtin;

import cn.hutool.core.thread.ThreadUtil;
import com.qidiangk.smart.aster.realtime.function.FunctionCallHandler;
import com.qidiangk.smart.aster.realtime.function.FunctionCallRequest;
import com.qidiangk.smart.aster.realtime.function.FunctionCallResult;
import com.qidiangk.smart.aster.realtime.intercept.RealtimeCallControl;
import com.qidiangk.smart.aster.realtime.intercept.TurnContext;
import com.qidiangk.smart.aster.service.AiScheduleService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import top.jpower.core.util.utils.Fc;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.function.Consumer;

/**
 * 内置转人工工具：所有实时语音智能体默认具备“转人工”能力，不依赖 {@code call_agent_skill} 逐条配置。
 * <br/>
 * 目标坐席组读取“AI 接听时段”页面保存的 {@code call_ai_config.queue_group}；
 * 进入队列后由现有 {@code RealtimeQueueTransfer} 负责排队、结果判定与回切 AI。
 * <br/>
 * 工具描述明确要求“未调用工具不得口头承诺转接”，用于抑制模型只说话不执行动作。
 *
 * @author mr.g
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class HumanTransferFunctionHandler implements FunctionCallHandler {

    /** 模型路由键；数据库同名工具会覆盖本内置实现 */
    public static final String TOOL_NAME = "transfer_to_human";

    private static final String DEFAULT_QUEUE_GROUP = "售后一组";
    private static final int DEFAULT_RING_TIME = 30;
    private static final String DEFAULT_ANNOUNCE = "好的，正在为您转接人工客服，请稍候。";

    private final AiScheduleService aiScheduleService;

    @Override
    public Map<String, Object> toolDefinition() {
        Map<String, Object> parameters = new LinkedHashMap<>();
        parameters.put("type", "object");
        parameters.put("properties", new LinkedHashMap<>());

        Map<String, Object> tool = new LinkedHashMap<>();
        tool.put("type", "function");
        tool.put("name", TOOL_NAME);
        tool.put("description",
                "当客户明确要求转人工、人工客服、投诉，或问题必须由人工坐席处理时调用。"
                        + "调用后系统会把客户转入当前在线坐席队列。"
                        + "未调用本工具时，禁止告诉客户“正在转接/请稍候”，也不得假装已经转接。");
        tool.put("parameters", parameters);
        return tool;
    }

    @Override
    public boolean supports(FunctionCallRequest request) {
        return TOOL_NAME.equals(request.getName());
    }

    @Override
    public void handle(FunctionCallRequest request, TurnContext context, Consumer<FunctionCallResult> callback) {
        String callId = request.getCallId();
        ThreadUtil.execAsync(() -> {
            try {
                RealtimeCallControl control = context.getCallControl();
                if (control == null) {
                    log.warn("[Realtime] 内置转人工不可用: 通话控制句柄未就绪, channel={}", context.getChannelName());
                    callback.accept(FunctionCallResult.fail(callId,
                            "转人工暂不可用，请稍后再试或继续由 AI 为您服务"));
                    return;
                }
                String queueGroup = resolveQueueGroup();
                control.transfer(queueGroup, DEFAULT_RING_TIME, DEFAULT_ANNOUNCE, false);
                log.info("[Realtime] 内置转人工工具已触发, 坐席组={}, 超时={}秒, channel={}",
                        queueGroup, DEFAULT_RING_TIME, context.getChannelName());
                // 已配置固定转接播报，抑制模型再生成一轮“正在转接”的重复话术
                callback.accept(FunctionCallResult.success(callId, "已发起转人工").setTriggerResponse(false));
            } catch (Exception e) {
                log.warn("[Realtime] 内置转人工工具执行失败, channel={}==>>{}",
                        context.getChannelName(), e.getMessage());
                callback.accept(FunctionCallResult.fail(callId,
                        "转人工发起失败，请稍后再试或继续由 AI 为您服务"));
            }
        });
    }

    /** 坐席组读取失败时回退到默认组，保证工具始终有明确目标 */
    private String resolveQueueGroup() {
        try {
            Object value = aiScheduleService.config().get("queueGroup");
            String group = Fc.toStr(value).trim();
            return Fc.isBlank(group) ? DEFAULT_QUEUE_GROUP : group;
        } catch (Exception e) {
            log.warn("[Realtime] 读取转人工坐席组失败, 回退默认组={}==>>{}", DEFAULT_QUEUE_GROUP, e.getMessage());
            return DEFAULT_QUEUE_GROUP;
        }
    }
}