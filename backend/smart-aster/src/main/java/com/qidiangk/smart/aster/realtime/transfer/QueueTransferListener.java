package com.qidiangk.smart.aster.realtime.transfer;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.asteriskjava.manager.ManagerConnection;
import org.asteriskjava.manager.action.HangupAction;
import org.asteriskjava.manager.response.ManagerResponse;
import org.asteriskjava.manager.event.AgentCompleteEvent;
import org.asteriskjava.manager.event.AgentConnectEvent;
import org.asteriskjava.manager.event.QueueCallerAbandonEvent;
import org.asteriskjava.manager.event.QueueCallerJoinEvent;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.stereotype.Component;
import top.jpower.core.asterisk.ami.annotation.AmiEvent;
import top.jpower.core.asterisk.ami.annotation.AmiListener;
import top.jpower.core.asterisk.ami.listener.EventAbstractListener;
import top.jpower.core.util.utils.Fc;

import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;

/**
 * 转人工排队过程跟踪器（AMI 事件侧）
 * <br/>
 * {@code Queue()} 应用在 AGI 线程上同步阻塞执行，排队期间的事件由 AMI 线程异步送达，
 * 本监听器按<b>呼叫者通道 uniqueid</b> 聚合这些事件，供排队返回后判定结果：
 * <ul>
 *   <li>{@link QueueCallerJoinEvent}：呼叫者已入队（含队列名与排队位次）</li>
 *   <li>{@link AgentConnectEvent}：坐席已接听（判定“转接成功”的关键信号）</li>
 *   <li>{@link AgentCompleteEvent}：坐席结束通话（补齐通话时长，通道已挂断时仍可留痕）</li>
 *   <li>{@link QueueCallerAbandonEvent}：呼叫者在排队中放弃（多为用户挂断）</li>
 * </ul>
 * 跟踪范围由 {@link #arm} / {@link #disarm} 显式界定：仅登记过的通道会被记录，
 * 其他通话（含 IVR 流程转人工）的同类事件在此被直接忽略，互不干扰。
 * <br/>
 * 未继承 {@code LinkedEventListener}：本监听器不参与链路事件缓存与计数，
 * 避免影响 {@code RecordCallListener} 等既有 CDR 链路的事件计数配对。
 *
 * @author mr.g
 */
@Slf4j
@Component
@RequiredArgsConstructor
@AmiListener({QueueCallerJoinEvent.class, AgentConnectEvent.class, AgentCompleteEvent.class, QueueCallerAbandonEvent.class})
public class QueueTransferListener extends EventAbstractListener {

    /** 主动挂断客户通道的 AMI 超时（ms） */
    private static final int HANGUP_TIMEOUT_MS = 5000;

    /**
     * AMI 连接提供者（按需取，不能直接注入）。
     * <br/>
     * 本类实现 {@code ManagerEventListener}，而 {@code AmiConfig#managerConnection(..)} 的入参是
     * {@code List<ManagerEventListener>}：直接注入 {@code ManagerConnection} 会形成
     * “创建 ManagerConnection → 创建监听器 → 需要 ManagerConnection” 的循环依赖，
     * Spring Boot 3 默认禁止循环引用，后端将无法启动（前端 502）。
     */
    private final ObjectProvider<ManagerConnection> managerConnectionProvider;

    /** 进行中的转接跟踪状态（key=呼叫者通道 uniqueid） */
    private final ConcurrentMap<String, TransferState> states = new ConcurrentHashMap<>();

    /**
     * 登记一次转接跟踪（排队执行前调用）
     * <br/>
     * 重复登记（同一通道再次转人工）返回全新状态，避免沿用上一轮残留标记
     *
     * @param uniqueId      呼叫者通道 uniqueid
     * @param callerChannel 呼叫者通道名（坐席结束通话时由 AMI 主动挂断用）
     * @return 本次转接的状态载体，由调用方持有并在排队返回后读取
     */
    public TransferState arm(String uniqueId, String callerChannel) {
        TransferState state = new TransferState();
        state.callerChannel = callerChannel;
        if (Fc.isNotBlank(uniqueId)) {
            states.put(uniqueId, state);
        }
        return state;
    }

    /**
     * 注销转接跟踪（排队返回后调用，无论成功失败均须释放）
     *
     * @param uniqueId 呼叫者通道 uniqueid
     */
    public void disarm(String uniqueId) {
        if (Fc.isNotBlank(uniqueId)) {
            states.remove(uniqueId);
        }
    }

    /** 呼叫者入队：记录队列名与排队位次 */
    @AmiEvent(QueueCallerJoinEvent.class)
    public void onCallerJoin(QueueCallerJoinEvent event) {
        TransferState state = states.get(event.getUniqueId());
        if (Fc.isNull(state)) {
            return;
        }
        state.queue = event.getQueue();
        state.position = event.getPosition();
        state.joined = true;
        log.info("[Realtime] 转人工已入队, 坐席组={}, 位次={}, 队列长度={}, uniqueId={}",
                event.getQueue(), event.getPosition(), event.getCount(), event.getUniqueId());
    }

    /** 坐席接听：记录接听坐席标识（转接成功的判定依据） */
    @AmiEvent(AgentConnectEvent.class)
    public void onAgentConnect(AgentConnectEvent event) {
        TransferState state = states.get(event.getUniqueId());
        if (Fc.isNull(state)) {
            return;
        }
        state.agent = Fc.isNotBlank(event.getMemberName()) ? event.getMemberName() : event.getInterface();
        state.waitSeconds = Fc.toInt(event.getHoldTime(), 0);
        state.agentConnected = true;
        log.info("[Realtime] 坐席已接听, 坐席组={}, 坐席={}, 等待={}秒, uniqueId={}",
                event.getQueue(), state.agent, state.waitSeconds, event.getUniqueId());
    }

    /** 坐席结束通话：记录实际通话秒数，作为通道变量不可读时的留痕兜底 */
    @AmiEvent(AgentCompleteEvent.class)
    public void onAgentComplete(AgentCompleteEvent event) {
        // AgentComplete 的 Uniqueid 在不同 Asterisk 版本上可能是坐席通道，也可能是主叫通道；
        // 两个 ID 都尝试匹配，避免通道先挂断时丢坐席通话时长。
        String uniqueId = event.getUniqueId();
        TransferState state = Fc.isNotBlank(uniqueId) ? states.get(uniqueId) : null;
        if (Fc.isNull(state) && Fc.isNotBlank(event.getDestUniqueId())) {
            state = states.get(event.getDestUniqueId());
        }
        if (Fc.isNull(state)) {
            return;
        }
        state.talkSeconds = Fc.toInt(event.getTalkTime(), 0);
        if (Fc.isBlank(state.agent)) {
            state.agent = Fc.isNotBlank(event.getMemberName()) ? event.getMemberName() : event.getInterface();
        }
        log.info("[Realtime] 坐席结束通话, 坐席组={}, 坐席={}, 等待={}秒, 通话={}秒, uniqueId={}",
                event.getQueue(), state.agent, Fc.toInt(event.getHoldTime(), state.waitSeconds),
                state.talkSeconds, event.getUniqueId());
        // 坐席挂断后 Asterisk 会把客户重新排回队列（Queue() 不返回），必须在此时主动挂断客户通道，
        // 否则客户会一直听排队音乐而不挂机。AgentComplete 只对“已接听并结束”的通话触发，
        // 未接听的振铃尝试不会误触发。
        hangupCaller(state);
    }

    /**
     * 坐席结束通话后主动挂断客户通道（幂等，失败只告警）
     * <br/>
     * 客户先挂断时通道已不存在，AMI 会返回失败；此处按正常收尾处理，不再上抛。
     */
    private void hangupCaller(TransferState state) {
        if (state.hangupSent) {
            return;
        }
        if (Fc.isBlank(state.callerChannel)) {
            log.warn("[Realtime] 坐席已结束通话, 但缺少客户通道名, 跳过主动挂断");
            return;
        }
        state.hangupSent = true;
        try {
            ManagerConnection connection = managerConnectionProvider.getIfAvailable();
            if (connection == null) {
                log.warn("[Realtime] AMI 连接不可用, 无法主动挂断客户通道, channel={}", state.callerChannel);
                return;
            }
            ManagerResponse response = connection.sendAction(
                    new HangupAction(state.callerChannel), HANGUP_TIMEOUT_MS);
            log.info("[Realtime] 人工坐席已结束通话, 主动挂断客户通道, channel={}, 结果={}",
                    state.callerChannel, response == null ? "无响应" : response.getResponse());
        } catch (Exception e) {
            log.warn("[Realtime] 主动挂断客户通道失败, channel={}==>>{}", state.callerChannel, e.getMessage());
        }
    }

    /** 呼叫者排队中放弃（多为用户挂断）：仅作过程留痕，通道存活性由挂机事件判定 */
    @AmiEvent(QueueCallerAbandonEvent.class)
    public void onCallerAbandon(QueueCallerAbandonEvent event) {
        TransferState state = states.get(event.getUniqueId());
        if (Fc.isNull(state)) {
            return;
        }
        state.abandoned = true;
        log.info("[Realtime] 呼叫者排队中放弃, 坐席组={}, 等待={}秒, uniqueId={}",
                event.getQueue(), event.getHoldTime(), event.getUniqueId());
    }

    /**
     * 单次转接的事件聚合状态
     * <br/>
     * 由 AMI 线程写入、AGI 线程在排队返回后读取，字段均为 volatile 保证可见性；
     * 写入是单向置位（false→true / null→值），无需额外互斥
     */
    public static class TransferState {

        /** 呼叫者是否已入队 */
        private volatile boolean joined = false;
        /** 坐席是否已接听 */
        private volatile boolean agentConnected = false;
        /** 呼叫者是否在排队中放弃 */
        private volatile boolean abandoned = false;
        /** 实际排入的队列名 */
        private volatile String queue;
        /** 接听坐席标识 */
        private volatile String agent;
        /** 入队时的排队位次 */
        private volatile Integer position;
        /** 事件侧记录的接通前等待秒数 */
        private volatile int waitSeconds = 0;
        /** 事件侧记录的坐席通话秒数（AgentComplete 到达后写入） */
        private volatile int talkSeconds = 0;
        /** 呼叫者通道名（坐席结束通话后主动挂断用） */
        private volatile String callerChannel;
        /** 是否已由 AMI 主动挂断客户通道（幂等标记） */
        private volatile boolean hangupSent = false;

        /** 呼叫者是否已入队 */
        public boolean isJoined() {
            return joined;
        }

        /** 坐席是否已接听 */
        public boolean isAgentConnected() {
            return agentConnected;
        }

        /** 呼叫者是否在排队中放弃 */
        public boolean isAbandoned() {
            return abandoned;
        }

        /** 实际排入的队列名 */
        public String getQueue() {
            return Fc.toStr(queue);
        }

        /** 接听坐席标识（未接听为空串） */
        public String getAgent() {
            return Fc.toStr(agent);
        }

        /** 入队时的排队位次（未入队为 null） */
        public Integer getPosition() {
            return position;
        }

        /** 事件侧记录的接通前等待秒数 */
        public int getWaitSeconds() {
            return waitSeconds;
        }

        /** 事件侧记录的坐席通话秒数 */
        public int getTalkSeconds() {
            return talkSeconds;
        }

        /** 是否已由 AMI 主动挂断客户通道 */
        public boolean isHangupSent() {
            return hangupSent;
        }
    }
}
