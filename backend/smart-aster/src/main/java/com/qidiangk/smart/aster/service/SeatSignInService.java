package com.qidiangk.smart.aster.service;

import com.mybatisflex.core.update.UpdateWrapper;
import com.qidiangk.smart.aster.constants.QueueStrategyEnum;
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
import org.springframework.stereotype.Service;
import top.jpower.core.dbs.support.Wrappers;

import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Pattern;

/**
 * 坐席签入/签出服务。
 *
 * <p>签入不是只改页面状态：先把分机加入坐席组对应的 Asterisk 队列，
 * 再执行 {@code queue reload} 并确认成员已加载，最后才把业务状态更新为空闲。
 * 签出反向移除队列成员并置为离线。</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class SeatSignInService {

    private static final Pattern EXTENSION_PATTERN = Pattern.compile("^[A-Za-z0-9_.-]{1,32}$");
    private static final int QUEUE_TIMEOUT = 20;
    private static final int QUEUE_RETRY = 5;
    private static final int QUEUE_MAX_LEN = 50;

    private final UiDataService uiDataService;
    private final QueuesDao queuesDao;
    private final QueueMembersDao queueMembersDao;
    private final ManagerConnection managerConnection;

    public Map<String, Object> checkin(Object seatId) {
        Map<String, Object> seat = requireSeat(seatId);
        String extension = text(seat.get("extension"));
        String group = text(seat.get("group"));
        if (extension.isEmpty()) {
            throw new IllegalArgumentException("请先为坐席配置分机号");
        }
        if (!EXTENSION_PATTERN.matcher(extension).matches()) {
            throw new IllegalArgumentException("分机号格式不正确，只能包含字母、数字、下划线、点和短横线");
        }
        if (group.isEmpty()) {
            throw new IllegalArgumentException("请先为坐席配置坐席组");
        }

        requireRegisteredEndpoint(extension);

        String queueName = ensureQueue(group);
        boolean memberCreated = ensureMember(queueName, extension);
        try {
            reloadQueues();
            requireQueueMember(queueName, extension);
            uiDataService.updateSeatPresence(seatId, true);
            log.info("[Seat] 坐席签入成功, seatId={}, extension={}, queue={}", seatId, extension, queueName);
            Map<String, Object> result = new HashMap<>(uiDataService.get("seats", seatId));
            result.put("queueName", queueName);
            return result;
        } catch (RuntimeException e) {
            log.warn("[Seat] 坐席签入失败, seatId={}, extension={}, queue={}, error={}",
                    seatId, extension, queueName, e.getMessage());
            if (memberCreated) {
                try {
                    removeMember(queueName, extension);
                    reloadQueues();
                } catch (Exception rollbackError) {
                    log.warn("[Seat] 签入失败回滚队列成员异常, queue={}, extension={}==>>{}",
                            queueName, extension, rollbackError.getMessage());
                }
            }
            uiDataService.updateSeatPresence(seatId, false);
            throw e;
        }
    }

    public Map<String, Object> checkout(Object seatId) {
        Map<String, Object> seat = requireSeat(seatId);
        String extension = text(seat.get("extension"));
        String group = text(seat.get("group"));

        if (!extension.isEmpty() && !group.isEmpty()) {
            QueuesDO queue = findQueue(group);
            if (queue != null && removeMember(queue.getName(), extension)) {
                reloadQueues();
            }
        }
        uiDataService.updateSeatPresence(seatId, false);
        log.info("[Seat] 坐席签出成功, seatId={}, extension={}, queueGroup={}", seatId, extension, group);
        return uiDataService.get("seats", seatId);
    }

    private Map<String, Object> requireSeat(Object seatId) {
        if (seatId == null || text(seatId).isEmpty()) {
            throw new IllegalArgumentException("坐席ID不能为空");
        }
        Map<String, Object> seat = uiDataService.get("seats", seatId);
        if (seat == null || text(seat.get("extension")).isEmpty() && text(seat.get("name")).isEmpty()) {
            throw new IllegalArgumentException("坐席不存在或已删除");
        }
        return seat;
    }

    /**
     * Asterisk 的 PJSIP 注册状态是“能否真正接听”的前置条件。
     * 只根据 Contact 行判断，不能把表头 Contact: 当成已注册。
     */
    private void requireRegisteredEndpoint(String extension) {
        String output = command("pjsip show endpoint " + extension);
        boolean registered = output.lines()
                .map(line -> line.toLowerCase(Locale.ROOT))
                .anyMatch(line -> line.contains("contact:") && line.contains("sip:"));
        if (!registered) {
            throw new IllegalStateException("分机 " + extension + " 尚未在 SIP 软电话注册，请先在 MicroSIP 登录后再上线");
        }
    }

    /**
     * 队列名必须是 ASCII；坐席组中文名只作为 show_name 展示。
     * 这样 Asterisk 的 {@code queue show <name>} 才能稳定校验成员。
     */
    private String ensureQueue(String group) {
        QueuesDO queue = findQueue(group);
        if (queue != null) {
            return queue.getName();
        }

        // 清理旧版本用中文名创建的队列，避免 Asterisk 加载出 name=???? 的无效队列。
        QueuesDO legacy = queuesDao.getOne(Wrappers.getQueryWrapper().eq(QueuesDO::getShowName, group));
        if (legacy != null) {
            queueMembersDao.remove(Wrappers.getQueryWrapper()
                    .eq(QueueMembersDO::getQueueName, legacy.getName()));
            queuesDao.remove(Wrappers.getQueryWrapper().eq(QueuesDO::getName, legacy.getName()));
            log.info("[Seat] 已清理旧的非 ASCII 队列, name={}, group={}", legacy.getName(), group);
        }

        String queueName = queueNameFor(group);
        QueuesDO created = new QueuesDO();
        created.setName(queueName);
        created.setShowName(group);
        created.setStrategy(QueueStrategyEnum.RINGALL);
        created.setTimeout(QUEUE_TIMEOUT);
        created.setRetry(QUEUE_RETRY);
        created.setMaxlen(QUEUE_MAX_LEN);
        created.setServicelevel(QUEUE_TIMEOUT);
        created.setWrapuptime(0);
        created.setWeight(0);
        created.setRinginuse(Boolean.FALSE);
        created.setAutofill(Boolean.TRUE);
        created.setJoinempty("yes");
        created.setLeavewhenempty("no");
        created.setTimeoutrestart(Boolean.TRUE);
        queuesDao.save(created);
        log.info("[Seat] 已创建 Asterisk 队列, name={}, showName={}", queueName, group);
        return queueName;
    }

    private QueuesDO findQueue(String group) {
        String queueName = queueNameFor(group);
        QueuesDO queue = queuesDao.getOne(Wrappers.getQueryWrapper().eq(QueuesDO::getName, queueName));
        if (queue != null) {
            return queue;
        }
        QueuesDO byShowName = queuesDao.getOne(Wrappers.getQueryWrapper().eq(QueuesDO::getShowName, group));
        if (byShowName != null && queueName.equals(byShowName.getName())) {
            return byShowName;
        }
        return null;
    }

    private String queueNameFor(String group) {
        return QueueNameMapper.toAsteriskName(group);
    }

    /**
     * 队列成员使用实时表落库，重启 Asterisk 后仍可通过 queue reload 恢复。
     */
    private boolean ensureMember(String queueName, String extension) {
        String interfaceName = "PJSIP/" + extension;
        QueueMembersDO member = queueMembersDao.getOne(Wrappers.getQueryWrapper()
                .eq(QueueMembersDO::getQueueName, queueName)
                .eq(QueueMembersDO::getInterfaceName, interfaceName));
        if (member != null) {
            if (Boolean.TRUE.equals(member.getPaused())) {
                queueMembersDao.update(UpdateWrapper.of(QueueMembersDO.class)
                                .set(QueueMembersDO::getPaused, false)
                                .set(QueueMembersDO::getReasonPaused, null)
                                .toEntity(),
                        Wrappers.getQueryWrapper()
                                .eq(QueueMembersDO::getQueueName, queueName)
                                .eq(QueueMembersDO::getInterfaceName, interfaceName));
            }
            return false;
        }

        QueueMembersDO created = QueueMembersDO.builder()
                .queueName(queueName)
                .interfaceName(interfaceName)
                .membername(extension)
                .stateInterface(interfaceName)
                .penalty(0)
                .paused(false)
                .wrapuptime(0)
                .ringinuse(false)
                .build();
        queueMembersDao.save(created);
        log.info("[Seat] 已添加队列成员, queue={}, interface={}", queueName, interfaceName);
        return true;
    }

    private boolean removeMember(String queueName, String extension) {
        String interfaceName = "PJSIP/" + extension;
        boolean removed = queueMembersDao.remove(Wrappers.getQueryWrapper()
                .eq(QueueMembersDO::getQueueName, queueName)
                .eq(QueueMembersDO::getInterfaceName, interfaceName));
        if (removed) {
            log.info("[Seat] 已移除队列成员, queue={}, interface={}", queueName, interfaceName);
        }
        return removed;
    }

    private void reloadQueues() {
        // Asterisk 22 requires an explicit reload scope; bare "queue reload" is not a command.
        command("queue reload all");
    }

    private void requireQueueMember(String queueName, String extension) {
        String output = command("queue show " + queueName);
        if (!output.contains("PJSIP/" + extension)) {
            throw new IllegalStateException("Asterisk 队列 " + queueName + " 未加载分机 " + extension
                    + "，请检查队列实时表和 Asterisk 日志");
        }
    }

    private String command(String command) {
        try {
            ManagerResponse response = managerConnection.sendAction(new CommandAction(command), 5000);
            if (response == null) {
                throw new IllegalStateException("Asterisk 无响应");
            }
            if (response instanceof CommandResponse commandResponse) {
                List<String> result = commandResponse.getResult();
                return result == null ? "" : String.join("\n", result);
            }
            String status = response.getResponse();
            if (status == null || !"success".equalsIgnoreCase(status)) {
                throw new IllegalStateException("Asterisk 返回失败：" + status);
            }
            return "";
        } catch (Exception e) {
            throw new IllegalStateException("执行 Asterisk 命令失败[" + command + "]：" + e.getMessage(), e);
        }
    }

    private static String text(Object value) {
        return value == null ? "" : String.valueOf(value).trim();
    }
}
