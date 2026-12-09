package com.qidiangk.smart.aster.realtime.transfer;

import cn.hutool.core.thread.ThreadUtil;
import com.qidiangk.smart.aster.constants.CallMessageTypeEnum;
import com.qidiangk.smart.aster.constants.VariableNameEnum;
import com.qidiangk.smart.aster.realtime.RealtimeCallSession;
import com.qidiangk.smart.aster.realtime.skill.utils.SkillConstants;
import com.qidiangk.smart.aster.realtime.transfer.QueueTransferListener.TransferState;
import com.qidiangk.smart.aster.realtime.transfer.asr.TransferTranscriptService;
import com.qidiangk.smart.aster.service.IProcessService;
import com.qidiangk.smart.aster.service.support.QueueNameMapper;
import com.qidiangk.smart.aster.utils.RecordUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.asteriskjava.fastagi.AgiHangupException;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Component;
import top.jpower.core.asterisk.agi.fastagi.support.AgiSupport;
import top.jpower.core.asterisk.properties.AsteriskMediaProperties;
import top.jpower.core.asterisk.properties.AsteriskProperties;
import top.jpower.core.deploy.property.JpowerProperties;
import top.jpower.core.util.utils.Fc;

/**
 * 端对端实时对话转人工执行器（{@code Queue()} 排队 + AMI 事件校验 + 智能回切）
 * <br/>
 * 呼叫者入队只能由 {@code Queue()} 拨号计划应用完成（Asterisk 无对应的入队 AMI 动作），因此本执行器
 * 直接在<b>持有通道的 AGI 线程</b>上执行 {@code Queue()}：无需为转接编写拨号计划上下文，通道始终留在
 * AGI 脚本手中，排队返回后即可原路回切 AI 客服。
 * <br/>
 * 结束策略（对应 {@code Queue()} 的 {@code c}/{@code n} 选项，见 {@link SkillConstants#QUEUE_OPTIONS}）：
 * <ul>
 *   <li><b>坐席未接听</b>（无空闲坐席/振铃超时/排队超时/呼叫者放弃）→ {@code Queue()} 返回，
 *       通道仍存活 → 回切 AI 客服并播报致歉承接</li>
 *   <li><b>坐席接听后挂断</b> → 选项 {@code c} 使通话回到调用方，本执行器随即<b>主动挂断客户通道</b>，
 *       不再回切 AI。呼叫中心语义下人工通话结束即整通结束，避免客户继续听到 AI 而误以为没有挂断</li>
 *   <li><b>通道已挂断</b>（用户在排队或坐席通话中挂机）→ 不可回切，交由主循环收尾</li>
 *   <li><b>排队执行异常</b> → 通道存活则按“未接通”回切（降级保服务），通道已失则收尾</li>
 * </ul>
 * <br/>
 * 录音：复用 {@code AgiHandler} 在接通时启动的通话主录音（{@code RECORD_ID}），该录音会持续覆盖
 * 排队/人工通话直到挂机；只有主录音缺失时才启动转人工临时录音，避免第二个 {@code MixMonitor}
 * 与主录音抢占或提前停止，导致人工段没有声音。
 * 结果判定以 {@code Queue()} 写入的通道变量为权威依据（{@code ABANDONED}/{@code ANSWEREDTIME}），
 * AMI 事件（{@link QueueTransferListener} 聚合的 {@code AgentConnect}）作为变量不可读时的降级依据。
 * <br/>
 * <b>线程约束</b>：必须在 AGI 主线程调用——排队期间 AGI 通道被 {@code EXEC Queue} 占用，
 * 回切所需的 {@code EXEC AudioSocket} 只能在排队返回后由同一线程串行发起（AGI 命令通道互斥）。
 *
 * @author mr.g
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RealtimeQueueTransfer {

    /** 通道变量不可读时，等待 AMI 事件补齐“坐席已接听”信号的宽限窗口（ms） */
    private static final long EVENT_GRACE_MS = 500L;

    /** 排队过程 AMI 事件跟踪器 */
    private final QueueTransferListener tracker;

    /** 转接目标解析器：按当前在线坐席校正目标，避免配置组无人导致“转不动” */
    private final TransferTargetResolver targetResolver;

    /** 人工段录音转写（坐席接听后异步识别并写入对话记录） */
    private final TransferTranscriptService transcriptService;

    private final JpowerProperties jpowerProperties;
    private final AsteriskMediaProperties mediaProperties;
    /** 语音文件根目录（asterisk.voice-root-dir，分轨录音文件落盘位置） */
    private final AsteriskProperties asteriskProperties;

    /** 会话记录服务：转人工留痕，对齐同步拨号计划 {@code TransferGranter} 的 saveMessage 语义 */
    @Lazy
    @Autowired
    private IProcessService processService;

    /**
     * 在来电方通道上启动一路分轨 MixMonitor：r 轨=客户语音、t 轨=坐席语音，
     * 挂机后两轨分别上传，人工段转写可区分说话人。主录音不受影响。
     * <br/>
     * 文件路径与上传机制完全对齐框架 {@code mixMonitor}：{voiceRootDir}/{recordId}.wav，
     * 挂机后 curl 上传到 /record/upload 并回写 redis，转写服务按 recordId 等待文件 ID。
     */
    private SplitTracks startSplitTracks(AgiSupport support) {
        try {
            String customerRecordId = "sc" + java.util.UUID.randomUUID().toString().replace("-", "");
            String agentRecordId = "sa" + java.util.UUID.randomUUID().toString().replace("-", "");
            String voiceRoot = asteriskProperties == null ? null : asteriskProperties.getVoiceRootDir();
            if (Fc.isBlank(voiceRoot)) {
                log.warn("[Realtime] 未配置 voice-root-dir, 分轨录音不可用, channel={}", support.getName());
                return null;
            }
            String customerFile = voiceRoot + "/" + customerRecordId + ".wav";
            String agentFile = voiceRoot + "/" + agentRecordId + ".wav";
            String mixedFile = voiceRoot + "/" + customerRecordId + "m.wav";
            String dir = voiceRoot;
            support.exec("System", "mkdir -p '" + voiceRoot + "'");
            String uploadBase = RecordUtil.getServerRecord();
            // r()=读方向(客户) t()=写方向(坐席)；挂机后由 command 依次上传两轨并清理全部临时文件
            String options = "r(" + customerFile + ")t(" + agentFile + ")";
            String command = "curl -sf -m 120 -F recordId=" + customerRecordId + " -F file=@'" + customerFile + "' "
                    + uploadBase + " ; curl -sf -m 120 -F recordId=" + agentRecordId + " -F file=@'" + agentFile + "' "
                    + uploadBase + " ; rm -f '" + mixedFile + "' '" + customerFile + "' '" + agentFile + "'";
            support.exec(SkillConstants.MIX_MONITOR_APP, mixedFile, options, command);
            log.info("[Realtime] 分轨录音已启动, customer={}, agent={}, channel={}",
                    customerRecordId, agentRecordId, support.getName());
            return new SplitTracks(customerRecordId, agentRecordId, mixedFile, customerFile, agentFile);
        } catch (Exception e) {
            log.warn("[Realtime] 分轨录音启动失败, 转写将兑底混音, channel={}==>>{}", support.getName(), e.getMessage());
            return null;
        }
    }

    /**
     * 执行一次转人工；未接通时按 {@code request.resumeAfter()} 决定是否回切 AI，
     * 坐席接听后结束通话则统一挂断客户通道。
     *
     * @param support AGI 支撑（须为持有当前通话的 AGI 线程上下文）
     * @param session 实时对话会话
     * @param request 转接请求（目标 + 超时 + 结束后是否回切 AI）
     * @return true=已回切，主循环继续等待；false=通道挂断/不回切/回切失败，主循环收尾
     */
    public boolean transfer(AgiSupport support, RealtimeCallSession session, TransferRequest request) {
        // 分轨录音：先于转接启动，覆盖排队/人工通话；失败不影响主流程（转写兑底混音）
        SplitTracks tracks = startSplitTracks(support);
        // 目标解析：配置组队列无人时改投可用队列，队列全无人时直呼在线坐席分机；
        // 这样客户说“转人工”时不会因为坐席签入到别的组而直接落空。
        TransferTargetResolver.Resolution resolution;
        String callerNumber;
        try {
            callerNumber = support.request().getCallerIdNumber();
        } catch (Exception e) {
            callerNumber = null;
        }
        resolution = targetResolver.resolve(request, support.getName(), callerNumber);
        TransferRequest effective = resolution.request() != null ? resolution.request() : request;
        if (resolution.request() != null && !Fc.equalsValue(effective.target(), request.target())) {
            log.info("[Realtime] 转人工目标已调整, 原目标={}, 实投={}, 原因={}, channel={}",
                    request.target(), effective.target(), resolution.reason(), support.getName());
        }
        if (resolution.request() == null) {
            log.warn("[Realtime] 转人工无可用坐席, 原因={}, 原目标={}, channel={}",
                    resolution.reason(), request.target(), support.getName());
        }

        // 发起即留痕：让通话详情里立刻能看到“转到了哪个目标、为什么”，
        // 尤其是排队等待中（尚未出结果）时，避免详情只停留在 AI 的“正在转接”话术上。
        try {
            processService.saveMessage(support.getUniqueId(),
                    "转接人工：已发起, 目标=" + effective.target()
                            + (Fc.isNotBlank(resolution.reason()) ? "（" + resolution.reason() + "）" : ""),
                    (String) null, CallMessageTypeEnum.TRANSFER);
        } catch (Exception e) {
            log.warn("[Realtime] 转人工发起留痕失败, channel={}==>>{}", support.getName(), e.getMessage());
        }

        // 优先复用通话接通时启动的主录音：Queue()/Dial() 阻塞期间通道没有更换，主录音会自然覆盖
        // 排队、人工通话直到最终挂机。只有主录音缺失时才启动转人工临时录音。
        String monitorId = null;
        boolean transferMonitorStarted = false;
        try {
            monitorId = support.getVariable(VariableNameEnum.RECORD_ID.getName());
        } catch (Exception e) {
            log.warn("[Realtime] 读取通话主录音ID失败, 将启动转人工临时录音, channel={}==>>{}",
                    support.getName(), e.getMessage());
        }
        if (Fc.isBlank(monitorId)) {
            try {
                monitorId = support.mixMonitor(RecordUtil.getServerRecord());
                transferMonitorStarted = Fc.isNotBlank(monitorId);
            } catch (Exception e) {
                log.error("[Realtime] 转人工临时录音启动失败, channel={}", support.getName(), e);
            }
        } else {
            log.info("[Realtime] 复用通话主录音, recordId={}, channel={}", monitorId, support.getName());
        }

        TransferOutcome outcome = resolution.request() != null
                ? executeTransfer(support, effective)
                : TransferOutcome.unanswered("NO_AGENT", 0, resolution.reason());

        // 仅停止本执行器启动的临时录音；主录音留给通话挂机时由框架统一收尾上传。
        if (transferMonitorStarted) {
            try {
                support.setVariable(VariableNameEnum.TRANSFER_RECORD_ID.getName(), monitorId);
                support.stopMixMonitor(monitorId);
            } catch (Exception e) {
                log.error("[Realtime] 转人工临时录音停止失败, channel={}", support.getName(), e);
            }
        }

        log.info("[Realtime] 转人工结束, 目标={}, 结果={}, 状态={}, 坐席={}, 等待={}秒, 通话={}秒, 回切={}, {}, 目标依据={}, channel={}",
                effective.target(), outcome.status(), outcome.queueStatus(), outcome.agent(),
                outcome.waitSeconds(), outcome.talkSeconds(), request.resumeAfter(), outcome.detail(),
                resolution.reason(), support.getName());
        // 会话记录留痕：无论成功/失败/通道挂断，每次转人工尝试都落库；置于 isHangup 判定之前，
        // 确保通道已挂断（CHANNEL_GONE）场景同样留痕（saveMessage 异步且仅依赖 uniqueId 查库，不依赖通道存活）
        saveTransferMessage(support, effective, outcome, monitorId);
        // 人工段转写：坐席确实接通过才转写；异步执行，不阻塞挂机与收尾路径。
        // 标签：客户=来电方号码/分机，坐席=接听坐席；双轨失败自动兑底混音。
        triggerTranscript(session, support, outcome, monitorId, tracks);
        if (support.isHangup()) {
            return false;
        }
        // 坐席已接听并结束通话：结束整通电话，不再回切 AI。
        // 这是呼叫中心的常规语义，也修复了“人工挂断后客户还停留在 AI 接待中、迟迟不挂机”的问题。
        if (outcome.status() == TransferOutcome.Status.ANSWERED) {
            log.info("[Realtime] 人工坐席已结束通话, 挂断客户通道, 目标={}, 坐席={}, 通话={}秒, channel={}",
                    effective.target(), outcome.agent(), outcome.talkSeconds(), support.getName());
            hangupCaller(support);
            return false;
        }
        // resumeAfter=false：转接结束且未接通时不回切 AI，返回 false 让主循环收尾挂断
        if (!request.resumeAfter()) {
            log.info("[Realtime] 转接结束不回切 AI, 挂断通话, 目标={}, 结果={}, channel={}",
                    effective.target(), outcome.status(), support.getName());
            return false;
        }
        if (!outcome.resumable()) {
            log.warn("[Realtime] 转人工不可回切, 结束会话, 结果={}, channel={}", outcome.status(), support.getName());
            return false;
        }
        return session.resumeAfterTransfer(outcome);
    }

    /**
     * 主动挂断客户通道。AGI 线程已经脱离 Queue()，此时 channel.hangup() 可以正常生效；
     * 若通道已先一步挂断，{@link AgiHangupException} 属于正常收尾，不向上抛出。
     */
    private void hangupCaller(AgiSupport support) {
        try {
            if (!support.isHangup()) {
                support.hangup();
            }
        } catch (Exception e) {
            log.debug("[Realtime] 挂断客户通道时通道已结束, channel={}==>>{}", support.getName(), e.getMessage());
        }
    }

    /**
     * 触发人工段录音转写（仅坐席已接听时）：录音尾部的坐席通话段送 ASR，结果按句落入对话记录。
     * <br/>
     * 复用智能体模型 API KEY（与实时通话同一密钥），避免额外配置；密钥缺失时转写器自动回退
     * {@code ivr.dashscope.api-key}。转写失败只影响“对话内容”，不影响转接与挂机主流程。
     */
    private void triggerTranscript(RealtimeCallSession session, AgiSupport support, TransferOutcome outcome,
                                   String monitorId, SplitTracks tracks) {
        if (outcome.status() != TransferOutcome.Status.ANSWERED) {
            return;
        }
        String apiKey = null;
        try {
            if (session != null && session.config() != null) {
                apiKey = session.config().getApiKey();
            }
        } catch (Exception e) {
            log.debug("[Realtime] 读取模型密钥用于转写失败, 将回退配置密钥, channel={}==>>{}", support.getName(), e.getMessage());
        }
        // 坐席标签：优先坐席分机（PJSIP/1002 → 坐席 1002）
        String agentLabel = Fc.isBlank(outcome.agent()) ? null : "坐席 " + outcome.agent().replace("PJSIP/", "");
        // 客户标签：从来电方通道名解析分机
        String callerLabel = null;
        try {
            String channel = support.getName();
            int slash = channel.indexOf('/');
            String rest = slash >= 0 ? channel.substring(slash + 1) : channel;
            int dash = rest.indexOf('-');
            String ext = (dash >= 0 ? rest.substring(0, dash) : rest).trim();
            callerLabel = Fc.isBlank(ext) ? null : "客户 " + ext;
        } catch (Exception ignored) {
            // 标签解析失败不影响转写，仅退化为无前缀
        }
        try {
            transcriptService.transcribe(support.getUniqueId(), monitorId, outcome.talkSeconds(), apiKey,
                    callerLabel, agentLabel, tracks);
        } catch (Exception e) {
            log.warn("[Realtime] 人工段转写任务提交失败, channel={}==>>{}", support.getName(), e.getMessage());
        }
    }

    /**
     * 保存转人工会话记录（对齐同步拨号计划 {@code TransferGranter} 的留痕语义）：
     * 录音使用通话主录音的 recordId，pcm 传 null；content 按结果分类拼接人类可读描述。
     * 留痕失败不得影响转人工主流程（回切/收尾），故 catch 降级为告警。
     */
    private void saveTransferMessage(AgiSupport support, TransferRequest request, TransferOutcome outcome, String monitorId) {
        try {
            // 已接听的留痕带主录音（录音在挂机后上传，异步线程会等待关联到 fileId）；
            // 未接通/失败的留痕立即落库，不再等录音——通话尚未结束，等待只会让消息延迟一分钟才显示
            String recordId = outcome.status() == TransferOutcome.Status.ANSWERED ? monitorId : null;
            processService.saveMessage(support.getUniqueId(),
                    buildTransferContent(request, outcome), recordId, CallMessageTypeEnum.TRANSFER);
        } catch (Exception e) {
            log.warn("[Realtime] 转人工会话记录保存失败, channel={}==>>{}", support.getName(), e.getMessage());
        }
    }

    /** 按转人工结果分类拼接会话记录描述文本（坐席组/坐席/等待/通话时长/失败原因） */
    private String buildTransferContent(TransferRequest request, TransferOutcome outcome) {
        String target = request.target();
        return switch (outcome.status()) {
            case ANSWERED -> "人工坐席已接听：坐席=" + Fc.toStr(outcome.agent(), "未知")
                    + "，坐席组=" + Fc.toStr(target, "未知")
                    + "，等待=" + outcome.waitSeconds() + "秒"
                    + "，通话=" + outcome.talkSeconds() + "秒";
            case UNANSWERED -> "转接人工：失败-目标=" + target + "-坐席未接听"
                    + (Fc.isNotBlank(outcome.queueStatus()) ? "-状态=" + outcome.queueStatus() : "")
                    + "-等待=" + outcome.waitSeconds() + "秒";
            case CHANNEL_GONE -> "转接人工：通道挂断-目标=" + target
                    + (Fc.isNotBlank(outcome.detail()) ? "-" + outcome.detail() : "");
            case FAILED -> "转接人工：异常-目标=" + target
                    + (Fc.isNotBlank(outcome.detail()) ? "-" + outcome.detail() : "");
        };
    }

    /**
     * 执行转接并判定结果（异常一律转换为不可抛出的结果对象，保证主循环收尾路径唯一）：
     * 直呼分机走 {@code Dial(PJSIP/{endpoint})} 直接桥接，队列走 {@code Queue()} 排队。
     */
    private TransferOutcome executeTransfer(AgiSupport support, TransferRequest request) {
        String uniqueId = support.getUniqueId();
        TransferState state = tracker.arm(uniqueId, support.getName());
        try {
            // EXEC Queue/Dial 同步阻塞直至转接结束；框架会先行释放 AudioSocket 媒体流，回切时按需重建
            int appResult = request.isDirectDial()
                    ? support.exec(SkillConstants.DIAL_APP, request.dialString(),
                            String.valueOf(request.ringTime()), SkillConstants.DIAL_OPTIONS)
                    : support.exec(SkillConstants.QUEUE_APP, QueueNameMapper.toAsteriskName(request.queueName()),
                            SkillConstants.QUEUE_OPTIONS, SkillConstants.QUEUE_ARG_UNUSED,
                            SkillConstants.QUEUE_ARG_UNUSED, String.valueOf(request.ringTime()));
            return readOutcome(support, state, appResult, request);
        } catch (Exception e) {
            // AgiHangupException 由 @SneakyThrows 透出（未声明受检异常），此处按 instanceof 与挂机信号双重判定
            boolean gone = e instanceof AgiHangupException || support.isHangup();
            log.warn("[Realtime] 转接执行异常, 目标={}, 通道已挂断={}, channel={}==>>{}",
                    request.target(), gone, support.getName(), e.getMessage());
            // 坐席已接听且通话已结束（含坐席挂断后本系统主动挂断客户）：按“已接听”留痕，
            // 保留坐席与通话时长，避免客户先被挂断而丢失“转接成功”记录与人工段转写。
            if (state.isAgentConnected()) {
                return TransferOutcome.answered(null, state.getAgent(), state.getWaitSeconds(),
                        state.getTalkSeconds(), "坐席结束通话后系统挂断客户通道");
            }
            return gone ? TransferOutcome.channelGone("转接期间通道挂断")
                    : TransferOutcome.failed("转接执行异常: " + e.getMessage());
        } finally {
            tracker.disarm(uniqueId);
        }
    }

    /**
     * 转接返回后判定结果：通道存活性 → 直呼分机(DIALSTATUS) / 队列(通道变量 → AMI 事件)
     */
    private TransferOutcome readOutcome(AgiSupport support, TransferState state, int appResult, TransferRequest request) {
        // 用户在转接或坐席通话中挂断：通道已失，不再回切。
        // 若 AMI 已确认坐席接听，仍按“已接听”留痕；否则按通道挂断处理。
        if (support.isHangup()) {
            if (state.isAgentConnected()) {
                return TransferOutcome.answered(null, state.getAgent(), state.getWaitSeconds(),
                        state.getTalkSeconds(), "坐席结束通话后通道挂断");
            }
            return TransferOutcome.channelGone("转接返回时通道已挂断");
        }
        // 直呼分机：以 Dial() 写入的 DIALSTATUS 为权威判定（无队列变量/事件）
        if (request.isDirectDial()) {
            return readDialOutcome(support, appResult, request);
        }
        QueueVariables vars = readVariables(support, state);
        boolean answered;
        if (vars.readable()) {
            // ABANDONED 仅在呼叫者被队列“处理过”时写入：FALSE=坐席已接听；TRUE=未接听
            // ANSWEREDTIME>0 与 AMI AgentConnect 均为“已接听”的正向证据，任一命中即认定接通
            answered = "FALSE".equalsIgnoreCase(vars.abandoned())
                    || vars.talkSeconds() > 0
                    || state.isAgentConnected();
        } else {
            // 降级：通道变量不可读（AGI 通道异常等），等待 AMI 事件补齐后仅凭坐席接听信号判定
            answered = awaitAgentConnect(state);
        }
        String detail = describe(vars, state, appResult);
        int talkSeconds = vars.talkSeconds() > 0 ? vars.talkSeconds() : state.getTalkSeconds();
        return answered
                ? TransferOutcome.answered(vars.status(), state.getAgent(), vars.waitSeconds(), talkSeconds, detail)
                : TransferOutcome.unanswered(vars.status(), vars.waitSeconds(), detail);
    }

    /**
     * 直呼分机结果判定：以 {@code Dial()} 写入的 {@code DIALSTATUS} 为权威依据。
     * ANSWER=坐席已接听（通话结束后回切承接）；BUSY/NOANSWER/CHANUNAVAIL/CONGESTION 等为未接通（回切致歉）。
     * <br/>
     * 通话时长读取 {@code ANSWEREDTIME}、振铃时长由 {@code DIALEDTIME-ANSWEREDTIME} 推算：
     * 直呼路径没有队列的 {@code AgentComplete} 事件，转人工留痕与人工段转写切片都依赖这两个值。
     */
    private TransferOutcome readDialOutcome(AgiSupport support, int appResult, TransferRequest request) {
        String dialStatus;
        try {
            dialStatus = support.getVariable(SkillConstants.VAR_DIAL_STATUS);
        } catch (Exception e) {
            log.warn("[Realtime] 直呼分机结果变量读取失败, channel={}==>>{}", support.getName(), e.getMessage());
            dialStatus = null;
        }
        boolean answered = SkillConstants.DIAL_STATUS_ANSWER.equalsIgnoreCase(dialStatus);
        int dialedSeconds = 0;
        int talkSeconds = 0;
        try {
            dialedSeconds = Fc.toInt(support.getVariable(SkillConstants.VAR_DIAL_TOTAL_TIME), 0);
            talkSeconds = Fc.toInt(support.getVariable(SkillConstants.VAR_ANSWERED_TIME), 0);
        } catch (Exception e) {
            log.warn("[Realtime] 直呼时长变量读取失败, 按未记录处理, channel={}==>>{}", support.getName(), e.getMessage());
        }
        if (talkSeconds < 0) {
            talkSeconds = 0;
        }
        int waitSeconds = Math.max(0, dialedSeconds - talkSeconds);
        String detail = "目标=" + request.dialString()
                + ", DIALSTATUS=" + (Fc.isBlank(dialStatus) ? "未写入" : dialStatus)
                + ", 振铃=" + waitSeconds + "秒, 通话=" + talkSeconds + "秒"
                + ", 应用返回码=" + appResult;
        return answered
                ? TransferOutcome.answered(dialStatus, request.dialString(), waitSeconds, talkSeconds, detail)
                : TransferOutcome.unanswered(dialStatus, waitSeconds, detail);
    }

    /**
     * 一次性读取 {@code Queue()} 结果变量：任一读取抛错即整体降级为“不可读”，避免半可信判定
     */
    private QueueVariables readVariables(AgiSupport support, TransferState state) {
        try {
            return new QueueVariables(true,
                    support.getVariable(SkillConstants.VAR_QUEUE_STATUS),
                    support.getVariable(SkillConstants.VAR_ABANDONED),
                    Fc.toInt(support.getVariable(SkillConstants.VAR_QUEUE_WAIT), state.getWaitSeconds()),
                    Fc.toInt(support.getVariable(SkillConstants.VAR_ANSWERED_TIME), 0));
        } catch (Exception e) {
            log.warn("[Realtime] 排队结果变量读取失败, 降级为仅凭 AMI 事件判定, channel={}==>>{}",
                    support.getName(), e.getMessage());
            return new QueueVariables(false, null, null, state.getWaitSeconds(), 0);
        }
    }

    /**
     * 宽限窗口内轮询等待坐席接听事件（仅在通道变量不可读的降级路径使用）
     * <br/>
     * AMI 事件经 TCP 异步送达，可能晚于 {@code Queue()} 返回数毫秒，短窗口轮询消除该竞态
     */
    private boolean awaitAgentConnect(TransferState state) {
        long deadline = System.currentTimeMillis() + EVENT_GRACE_MS;
        while (!state.isAgentConnected() && System.currentTimeMillis() < deadline) {
            ThreadUtil.sleep(50);
        }
        return state.isAgentConnected();
    }

    /** 组装人类可读的过程描述（诊断日志用） */
    private String describe(QueueVariables vars, TransferState state, int appResult) {
        StringBuilder sb = new StringBuilder();
        sb.append("入队=").append(state.isJoined() ? "是" : "否");
        if (Fc.notNull(state.getPosition())) {
            sb.append(", 位次=").append(state.getPosition());
        }
        sb.append(", 变量可读=").append(vars.readable() ? "是" : "否");
        if (vars.readable()) {
            sb.append(", ABANDONED=").append(Fc.isBlank(vars.abandoned()) ? "未写入" : vars.abandoned());
        }
        sb.append(", 坐席接听事件=").append(state.isAgentConnected() ? "是" : "否");
        if (state.isAgentConnected()) {
            sb.append(", 坐席=").append(state.getAgent());
            sb.append(", 通话=").append(state.getTalkSeconds()).append("秒");
        }
        sb.append(", 应用返回码=").append(appResult);
        return sb.toString();
    }

    /**
     * {@code Queue()} 结果通道变量快照
     *
     * @param readable    变量是否读取成功（false 时其余字段不可信，须走 AMI 降级判定）
     * @param status      {@code QUEUESTATUS} 原值（未入队时不写入）
     * @param abandoned   {@code ABANDONED} 原值（TRUE=未被坐席接听，FALSE=已接听，未入队时不写入）
     * @param waitSeconds 接通坐席前的排队等待秒数
     * @param talkSeconds 与坐席的通话秒数
     */
    private record QueueVariables(boolean readable, String status, String abandoned, int waitSeconds, int talkSeconds) {
    }
}
