package com.qidiangk.smart.aster.realtime.transfer;

import com.qidiangk.smart.aster.dbs.dao.asterisk.QueueMembersDao;
import com.qidiangk.smart.aster.dbs.dao.asterisk.QueuesDao;
import com.qidiangk.smart.aster.dbs.entity.asterisk.QueueMembersDO;
import com.qidiangk.smart.aster.dbs.entity.asterisk.QueuesDO;
import com.qidiangk.smart.aster.service.support.QueueNameMapper;
import com.qidiangk.smart.common.ui.UiDataService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.asteriskjava.manager.ManagerConnection;
import org.asteriskjava.manager.action.CommandAction;
import org.asteriskjava.manager.response.CommandResponse;
import org.asteriskjava.manager.response.ManagerResponse;
import org.springframework.stereotype.Component;
import top.jpower.core.util.utils.SpringUtil;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;
import top.jpower.core.dbs.support.Wrappers;
import top.jpower.core.util.utils.Fc;

import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 转人工目标解析器：把“配置里的坐席组”解析为“当前真正能接听的通道”
 * <br/>
 * 只按配置组入队会踩两类现场问题：
 * <ul>
 *   <li>配置组（默认 {@code 售后一组}）与坐席实际签入的组不一致 → 队列里没有成员，
 *       {@code Queue()} 干等到超时再回切 AI，客户感知为“说了转人工但没人接”；</li>
 *   <li>坐席已签出/被暂停（{@code queue_members.paused=1}）→ 队列成员存在但不会被分配。</li>
 * </ul>
 * 解析顺序（逐级降级，保证“在线坐席优先”）：
 * <ol>
 *   <li>配置组队列存在未暂停成员 → 直接用该队列；</li>
 *   <li>配置组无可用成员 → 改用其他存在未暂停成员的队列（优先同组展示名）；</li>
 *   <li>所有队列都无可用成员，但 {@code call_seat} 有在线坐席 → 直呼该坐席分机（{@code Dial(PJSIP/ext)}）；</li>
 *   <li>都没有 → 返回 {@code null}，由调用方按“无在线坐席”留痕并回切 AI。</li>
 * </ol>
 * 解析结果与原因会写入日志和转接留痕，便于现场核对“转到了哪个队列/分机、为什么”。
 *
 * @author mr.g
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class TransferTargetResolver {

    /** 坐席分机直呼前缀（与 {@code SkillConstants.DIAL_TARGET_PREFIX} 保持一致） */
    private static final String DIAL_PREFIX = "PJSIP/";

    /** 坐席离线的业务状态值（{@code call_seat.status}） */
    private static final String SEAT_OFFLINE = "离线";

    private final QueueMembersDao queueMembersDao;
    private final QueuesDao queuesDao;
    private final UiDataService uiDataService;

    // 注意：本类在 ProcessServiceImpl → RealtimeSessionRunner → RealtimeQueueTransfer 的启动链上，
    // 不能构造器注入 ManagerConnection（AmiConfig#managerConnection 需要 List<ManagerEventListener>，
    // 会把监听器连带拉进装配图形成循环依赖，Spring Boot 3 默认禁止，启动即失败）。
    // 与 CallListener 等既有监听器保持同一模式：运行时经 SpringUtil 按需获取。

    /**
     * 解析可接听的转接目标
     *
     * @param requested    原始请求（配置组队列或直呼）
     * @param callerChannel 来电方通道名（如 {@code PJSIP/1002-abcd123}），用于排除“转给来电方自己”
     * @param callerNumber  来电主叫号码（可空）；坐席分机等于该号码时同样排除，避免转到拨入方自身
     * @return 解析结果；{@link Resolution#request()} 为 {@code null} 表示当前没有任何可接听通道
     */
    public Resolution resolve(TransferRequest requested, String callerChannel, String callerNumber) {
        if (requested == null) {
            return new Resolution(null, "转接请求为空", true);
        }
        // 直呼模式（外部/技能已指定分机或中继串）：尊重调用方选择，不再改写
        if (requested.isDirectDial()) {
            return new Resolution(requested, "直呼目标=" + requested.dialString(), false);
        }

        String wanted = QueueNameMapper.toAsteriskName(requested.queueName());
        try {
            // 数据库计数只是底账；真正决定 Queue() 能不能响铃的是 Asterisk 运行时状态
            // （成员忙/暂停/联系人失效）。先取运行时值，取不到的队列回退数据库计数。
            Map<String, Integer> dbAvailable = availableMembersByQueue();
            java.util.Set<String> candidates = new java.util.HashSet<>(dbAvailable.keySet());
            candidates.add(wanted);
            Map<String, Integer> runtime = runtimeAvailability(candidates);
            Map<String, Integer> available = new LinkedHashMap<>(dbAvailable);
            available.putAll(runtime);
            Map<String, String> showNames = showNamesByQueue();

            int hit = available.getOrDefault(wanted, 0);
            if (hit > 0) {
                return new Resolution(requested, "坐席组 " + wanted + " 空闲成员=" + hit + " 人", false);
            }

            // 配置组无人：优先同展示名（历史数据/别名差异），其次挑空闲成员最多的队列
            String fallback = pickFallbackQueue(wanted, requested.queueName(), available, showNames);
            if (Fc.isNotBlank(fallback)) {
                String runtimeNote = runtime.containsKey(wanted) ? "运行时空闲=" + runtime.get(wanted) : "数据库无未暂停成员";
                String reason = "坐席组 " + wanted + " 无可接听成员(" + runtimeNote + "), 改投队列 " + fallback
                        + "(空闲=" + available.getOrDefault(fallback, 0) + " 人)";
                log.warn("[Realtime] 转人工配置坐席组无可用成员, 已改投可用队列, 原组={}, 实投={}, channel目标={}",
                        wanted, fallback, requested.queueName());
                return new Resolution(new TransferRequest(fallback, requested.ringTime(), null, requested.resumeAfter()),
                        reason, true);
            }
        } catch (Exception e) {
            log.warn("[Realtime] 转人工队列可用性检查失败, 按配置组原样转接, queue={}==>>{}", wanted, e.getMessage());
        }

        // 队列全部无人：退回直呼在线坐席分机，避免“转人工”完全落空。
        // 候选必须排除来电方自身：通道分机（客户正占用该分机）与主叫号码（拨入方号码），
        // 转给其中任何一个都必然无人接听；多个候选时随机挑选，避免每次都落在同一个坐席。
        Set<String> forbidden = new LinkedHashSet<>();
        String selfExtension = callerExtension(callerChannel);
        if (Fc.isNotBlank(selfExtension)) {
            forbidden.add(selfExtension);
        }
        if (Fc.isNotBlank(callerNumber)) {
            forbidden.add(callerNumber.trim());
        }
        String extension = pickOnlineSeatExtension(forbidden);
        if (Fc.isNotBlank(extension)) {
            String reason = "所有队列均无可接听成员, 随机直呼在线坐席分机 " + extension
                    + "（候选=" + lastCandidateCount + ", 排除来电方=" + String.join("/", forbidden) + "）";
            log.warn("[Realtime] 转人工队列无可用成员, 随机直呼在线坐席, 分机={}, 候选数={}, 排除={}, 原组={}",
                    extension, lastCandidateCount, forbidden, requested.queueName());
            return new Resolution(TransferRequest.toDial(DIAL_PREFIX + extension, requested.ringTime(), requested.resumeAfter()),
                    reason, true);
        }

        String noAgentReason = "无在线坐席: 队列 " + wanted + " 及全部队列均无空闲成员";
        if (!forbidden.isEmpty()) {
            noAgentReason += ", 在线分机 " + String.join("/", forbidden) + " 为当前来电方自身（不能转给来电方）";
        } else {
            noAgentReason += ", 且 call_seat 无在线坐席";
        }
        return new Resolution(null, noAgentReason, true);
    }

    /** 上一次直呼候选数量（日志/留痕用） */
    private int lastCandidateCount = 0;

    /** 从通道名解析来电方分机（{@code PJSIP/1002-abcd123} → {@code 1002}），用于排除“转给自己” */
    private String callerExtension(String channelName) {
        if (Fc.isBlank(channelName)) {
            return null;
        }
        int slash = channelName.indexOf('/');
        String rest = slash >= 0 ? channelName.substring(slash + 1) : channelName;
        int dash = rest.indexOf('-');
        String extension = (dash >= 0 ? rest.substring(0, dash) : rest).trim();
        return extension.isEmpty() ? null : extension;
    }

    /**
     * 运行时可用成员统计：逐个队列执行 {@code queue show <name>}，只统计
     * {@code (Not in use)} 且未 {@code (paused)} 的成员（正在通话/振铃/失效/暂停的成员
     * 即使数据库里 paused=0 也不会被 {@code Queue()} 分配）。
     * <br/>
     * AMI 不可用或单个队列查询失败只告警，该队列回退数据库计数。
     */
    private Map<String, Integer> runtimeAvailability(java.util.Set<String> queueNames) {
        Map<String, Integer> result = new LinkedHashMap<>();
        if (Fc.isEmpty(queueNames)) {
            return result;
        }
        ManagerConnection connection;
        try {
            connection = SpringUtil.getBean(ManagerConnection.class);
        } catch (Exception e) {
            log.warn("[Realtime] AMI 连接不可用, 队列可用性全部回退数据库计数==>>{}", e.getMessage());
            return result;
        }
        for (String queue : queueNames) {
            try {
                ManagerResponse response = connection.sendAction(new CommandAction("queue show " + queue), 4000);
                if (!(response instanceof CommandResponse commandResponse)) {
                    continue;
                }
                int members = 0;
                int idle = 0;
                for (String line : commandResponse.getResult()) {
                    String trimmed = line == null ? "" : line.trim();
                    if (trimmed.isEmpty()) {
                        continue;
                    }
                    // 成员行以通道技术前缀开头，如 “PJSIP/1001 (dynamic) (Not in use) has taken no calls yet”
                    boolean memberLine = trimmed.startsWith("PJSIP/") || trimmed.startsWith("Local/") || trimmed.startsWith("SIP/");
                    if (!memberLine) {
                        continue;
                    }
                    members++;
                    if (trimmed.contains("(Not in use)") && !trimmed.contains("(paused")) {
                        idle++;
                    }
                }
                result.put(queue, idle);
                log.info("[Realtime] 队列运行时可用性, queue={}, 成员={}, 空闲={}", queue, members, idle);
            } catch (Exception e) {
                log.warn("[Realtime] 读取队列运行时状态失败, 回退数据库计数, queue={}==>>{}", queue, e.getMessage());
            }
        }
        return result;
    }

    /** 统计每个队列“未暂停”的成员数 */
    private Map<String, Integer> availableMembersByQueue() {
        List<QueueMembersDO> members = queueMembersDao.list(Wrappers.getQueryWrapper());
        Map<String, Integer> counter = new LinkedHashMap<>();
        if (Fc.isEmpty(members)) {
            return counter;
        }
        for (QueueMembersDO member : members) {
            if (member == null || Fc.isBlank(member.getQueueName())) {
                continue;
            }
            if (Boolean.TRUE.equals(member.getPaused())) {
                continue;
            }
            counter.merge(member.getQueueName(), 1, Integer::sum);
        }
        return counter;
    }

    /** 队列名 → 页面展示组名（用于优先匹配同组） */
    private Map<String, String> showNamesByQueue() {
        List<QueuesDO> queues = queuesDao.list(Wrappers.getQueryWrapper());
        Map<String, String> result = new HashMap<>();
        if (Fc.isNotEmpty(queues)) {
            for (QueuesDO queue : queues) {
                if (queue != null && Fc.isNotBlank(queue.getName())) {
                    result.put(queue.getName(), Fc.toStr(queue.getShowName()));
                }
            }
        }
        return result;
    }

    /** 选取备用队列：展示名与原请求组名一致的优先，其次空闲成员最多的 */
    private String pickFallbackQueue(String wanted, String originalGroup, Map<String, Integer> available, Map<String, String> showNames) {
        String wantedGroup = Fc.toStr(showNames.get(wanted), originalGroup);
        return available.entrySet().stream()
                .filter(entry -> entry.getValue() > 0)
                .max(Comparator
                        .comparingInt((Map.Entry<String, Integer> entry) ->
                                wantedGroup.equals(Fc.toStr(showNames.get(entry.getKey()), entry.getKey())) ? 1 : 0)
                        .thenComparingInt(Map.Entry::getValue))
                .map(Map.Entry::getKey)
                .orElse(null);
    }

    /**
     * 随机选取在线坐席分机：只认可签入过的坐席（状态不是“离线”且分机非空），
     * 排除来电方自身的分机/号码后，从剩余候选中随机挑选；无候选返回 {@code null}。
     */
    private String pickOnlineSeatExtension(Set<String> forbidden) {
        lastCandidateCount = 0;
        try {
            List<Map<String, Object>> seats = uiDataService.list("seats", null, null);
            if (Fc.isEmpty(seats)) {
                return null;
            }
            List<String> candidates = new ArrayList<>();
            for (Map<String, Object> seat : seats) {
                String extension = Fc.toStr(seat.get("extension")).trim();
                String status = Fc.toStr(seat.get("status")).trim();
                if (Fc.isBlank(extension) || SEAT_OFFLINE.equals(status)) {
                    continue;
                }
                // 来电方自身（通道分机或主叫号码）正在通话中，转给同一个分机必然无人接听
                if (forbidden.contains(extension)) {
                    continue;
                }
                candidates.add(extension);
            }
            lastCandidateCount = candidates.size();
            if (candidates.isEmpty()) {
                return null;
            }
            return candidates.get(ThreadLocalRandom.current().nextInt(candidates.size()));
        } catch (Exception e) {
            log.warn("[Realtime] 读取在线坐席失败, 跳过直呼降级==>>{}", e.getMessage());
            return null;
        }
    }

    /**
     * 解析结果
     *
     * @param request 最终用于执行的转接请求（null=无可用目标）
     * @param reason  解析原因（日志/留痕）
     * @param fallback 是否发生过降级（配置组不可用）
     */
    public record Resolution(TransferRequest request, String reason, boolean fallback) {
    }
}