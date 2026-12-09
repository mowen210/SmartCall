package com.qidiangk.smart.aster.realtime.model;

import com.qidiangk.smart.aster.dbs.entity.agent.AgentDO;
import com.qidiangk.smart.aster.dbs.entity.model.ModelDO;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;
import lombok.experimental.Accessors;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.text.StringSubstitutor;
import top.jpower.core.util.utils.Fc;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * 端对端实时对话会话配置（厂商中立的值对象）
 * <br/>
 * 屏蔽具体厂商实体（如智能体 DO），高层编排与低层厂商适配器均只依赖本配置（依赖倒置）。
 *
 * @author mr.g
 */
@Slf4j
@Data
@Accessors(chain = true)
public class RealtimeSessionConfig {

    /** 电话场景默认采样率（8kHz 16位单声道 PCM） */
    public static final int DEFAULT_SAMPLE_RATE = 8000;

    /** DashScope 实时语音默认音色（Tina 为已验证可用的通用女声） */
    private static final String DASHSCOPE_DEFAULT_VOICE = "Tina";

    /** DashScope 适配器厂商标识 */
    private static final String DASHSCOPE_PROVIDER = "dashscope";

    /** 智能体ID */
    private Long agentId;

    /** 厂商标识（字典 MODEL_PROVIDER，用于策略路由） */
    private String provider;

    /** 模型名称 */
    private String model;

    /** API KEY */
    private String apiKey;

    /** 自定义服务地址（为空走厂商默认地址） */
    private String url;

    /** 音色 */
    private String voice;

    /** 系统提示词 */
    private String instructions;

    /** MaxKB 知识库 ID（绑定后实时通话可通过 search_knowledge_base 工具检索该库） */
    private String kbId;

    /**
     * 开场语（渲染后的最终文本，为空则由模型基于提示词主动开场）
     * <br/>
     * 会话启动后由系统内部自动注入对话流，作为第一轮模型响应自然朗读，
     * 外部调用方无需显式驱动播报
     */
    private String greeting;

    /** 服务端 VAD 检测阈值 */
    private Double turnDetectionThreshold;

    /** VAD 断句静音时长（ms） */
    private Integer silenceDurationMs;

    /** 静默引导超时（ms），null 或 ≤0 代表禁用静默监控 */
    private Integer idleTimeoutMs;

    /**
     * 连续静默几次后挂机，null 或 ≤0 代表只引导不挂机
     */
    @Schema(description = "静默提示几次挂机")
    private Integer idleHangupCount;

    /**
     * 静默挂机结束语，为空代表由模型自动生成
     */
    @Schema(description = "静默挂机结束语")
    private String idleHangupText;

    /**
     * 模型特异性参数
     * <br/>
     * Omni:turnDetectionType(server_vad/semantic_vad);
     * <br/>
     * Audio:enableSpeechEmotion/maxHistoryTurns/turnDetectionType(server_vad/smart_turn)/
     * voiceprintAudioUrls(仅smart_turn,说话人增强声纹URL,≤5个)/enableSearch(联网搜索,与tools互斥)/searchEnableSource(返回搜索来源)
     */
    @Schema(description = "模型特异性参数")
    private Map<String, Object> modelParams = new HashMap<>(0);

    /**
     * Function Calling 工具定义列表（OpenAI Realtime tools 结构）
     * <br/>
     * 为空则不下发 tools，模型不触发工具调用
     */
    private List<Map<String, Object>> tools = new ArrayList<>();

    /**
     * 从智能体配置构建会话配置
     */
    public static RealtimeSessionConfig from(AgentDO agent, ModelDO modelDO, Map<String, Object> dynamicVars) {
        RealtimeSessionConfig config = new RealtimeSessionConfig()
                .setGreeting(StringSubstitutor.replace(agent.getGreeting(), dynamicVars))
                .setAgentId(agent.getId())
                .setProvider(normalizeProvider(agent.getProvider()))
                .setModel(modelDO.getModel())
                .setApiKey(modelDO.getApiKey())
                .setUrl(modelDO.getUrl())
                .setVoice(normalizeVoice(agent.getProvider(), agent.getVoice()))
                .setInstructions(StringSubstitutor.replace(agent.getInstructions(), dynamicVars))
                .setTurnDetectionThreshold(agent.getTurnDetectionThreshold())
                .setSilenceDurationMs(agent.getSilenceDurationMs())
                .setIdleTimeoutMs(agent.getIdleTimeoutMs())
                .setIdleHangupCount(agent.getIdleHangupCount())
                .setIdleHangupText(StringSubstitutor.replace(agent.getIdleHangupText(), dynamicVars))
                .setKbId(Fc.toStr(agent.getKbId()).trim());
        if (Fc.notNull(agent.getModelParams())) {
            config.setModelParams(agent.getModelParams());
        }
        // 绑定了知识库的智能体：追加知识库使用规则，强制业务问题先检索再回答。
        // 仅靠提示词约束无法保证模型调用工具，这里在装配期直接写入会话指令。
        if (Fc.isNotBlank(config.getKbId())) {
            config.setInstructions(Fc.toStr(config.getInstructions())
                    + "\n\n【知识库使用规则】当客户提出业务、政策、办理流程、投诉等业务问题时，必须先调用 search_knowledge_base 工具检索绑定知识库，再严格依据工具返回的内容回答；"
                    + "检索未命中时才允许使用兜底话术。禁止跳过工具、凭模型自身知识回答业务问题。寒暄、彩铃、转人工等非业务诉求无需调用工具。");
        }
        return config;
    }

    /**
     * 实时语音厂商标识归一化。
     * <p>页面“模型设置”使用“通义千问/阿里云百炼”等中文展示名，而实时适配器只注册了
     * {@code dashscope}。历史智能体直接把中文名写入 provider，会导致适配器路由失败、
     * 通话在建立模型连接前被挂断。这里统一把 DashScope 系列展示名归一化为适配器标识。</p>
     */
    private static String normalizeProvider(String provider) {
        String candidate = Fc.toStr(provider).trim();
        if (Fc.isBlank(candidate)) {
            return candidate;
        }
        String lower = candidate.toLowerCase(Locale.ROOT);
        if (lower.contains("dashscope") || lower.contains("通义") || lower.contains("百炼")
                || lower.contains("阿里云") || lower.contains("qwen") || lower.contains("bailian")) {
            return DASHSCOPE_PROVIDER;
        }
        return candidate;
    }

    /**
     * 实时语音音色兜底。
     * <p>历史页面允许把音色保存为“01”这类展示编号，但 DashScope 实时语音只接受
     * Tina/Cherry 等音色名称，传入编号会导致会话在接通后立即被服务端以
     * {@code Voice '01' is not supported} 关闭。这里统一拦截无效编号。</p>
     */
    private static String normalizeVoice(String provider, String voice) {
        if (provider != null && DASHSCOPE_PROVIDER.equalsIgnoreCase(normalizeProvider(provider))) {
            String candidate = Fc.toStr(voice).trim();
            if (Fc.isBlank(candidate) || candidate.matches("\\d+")) {
                log.warn("[Realtime] DashScope 音色[{}]不是有效音色，自动回退为 {}", voice, DASHSCOPE_DEFAULT_VOICE);
                return DASHSCOPE_DEFAULT_VOICE;
            }
        }
        return voice;
    }

    /** 是否配置了工具调用 */
    public boolean hasTools() {
        return Fc.isNotEmpty(tools);
    }

    /** 是否配置了开场语 */
    public boolean hasGreeting() {
        return Fc.isNotBlank(greeting);
    }

    /** 静默引导是否启用（超时值有效） */
    public boolean isIdleEnabled() {
        return Fc.notNull(idleTimeoutMs) && idleTimeoutMs > 0;
    }

    /** 静默挂机是否启用（需静默引导启用且次数有效） */
    public boolean isIdleHangupEnabled() {
        return isIdleEnabled() && Fc.notNull(idleHangupCount) && idleHangupCount > 0;
    }

    /** 是否配置了静默挂机结束语 */
    public boolean hasIdleHangupText() {
        return Fc.isNotBlank(idleHangupText);
    }
}
