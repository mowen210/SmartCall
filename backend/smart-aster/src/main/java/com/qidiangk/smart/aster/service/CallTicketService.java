package com.qidiangk.smart.aster.service;

import com.qidiangk.smart.aster.constants.CallTypeEnum;
import com.qidiangk.smart.aster.dbs.dao.agent.CallAgentDao;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallTicketDao;
import com.qidiangk.smart.aster.dbs.entity.agent.AgentDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallInfoDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallTicketDO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import top.jpower.core.util.utils.Fc;

import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.concurrent.ThreadLocalRandom;

/**
 * 工单生成服务。
 *
 * <p>AI 接听成功后按通话记录幂等生成工单，避免同一通电话重复建单。</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class CallTicketService {

    private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final DateTimeFormatter TICKET_NO_TIME = DateTimeFormatter.ofPattern("yyyyMMddHHmmss");

    private final CallTicketDao callTicketDao;
    private final CallAgentDao callAgentDao;

    /**
     * AI 呼入接听后自动创建工单。
     *
     * @param call 已落库的通话记录
     * @return 已存在或新建的工单；非 AI 呼入返回 null
     */
    public CallTicketDO createForAiCall(CallInfoDO call) {
        if (call == null || call.getId() == null || !CallTypeEnum.IN.equals(call.getType())) {
            return null;
        }
        CallTicketDO existing = callTicketDao.getByCallId(call.getId());
        if (existing != null) {
            return existing;
        }

        AgentDO agent = call.getIvrId() == null ? null : callAgentDao.getById(call.getIvrId());
        String phone = Fc.toStr(call.getPhone(), "未知号码");
        String agentName = agent == null ? "AI 智能体" : Fc.toStr(agent.getName(), "AI 智能体");

        CallTicketDO ticket = new CallTicketDO();
        ticket.setTicketNo(nextTicketNo());
        ticket.setCallId(call.getId());
        ticket.setPhone(phone);
        ticket.setTitle("AI来电工单 · " + phone);
        ticket.setType("咨询");
        ticket.setPriority("普通");
        ticket.setStatus("待处理");
        ticket.setDescription(description(call, phone, agent, agentName));
        ticket.setAssignee("未分配");
        ticket.setSource("AI接听");
        ticket.setRecording(Fc.toStr(call.getFileId()));
        ticket.setTenantCode(call.getTenantCode());
        ticket.setCreateTime(LocalDateTime.now());
        ticket.setUpdateTime(LocalDateTime.now());
        callTicketDao.save(ticket);
        log.info("[Ticket] AI 接听自动建单成功, callId={}, ticketNo={}, phone={}", call.getId(), ticket.getTicketNo(), phone);
        return ticket;
    }

    public String nextTicketNo() {
        String prefix = "GD" + LocalDateTime.now().format(TICKET_NO_TIME);
        for (int i = 0; i < 10; i++) {
            String no = prefix + String.format("%03d", ThreadLocalRandom.current().nextInt(1000));
            if (callTicketDao.getByTicketNo(no) == null) {
                return no;
            }
        }
        return prefix + (System.currentTimeMillis() % 1000);
    }

    private String description(CallInfoDO call, String phone, AgentDO agent, String agentName) {
        StringBuilder text = new StringBuilder();
        text.append("AI 接听自动建单\n");
        text.append("来电号码：").append(phone).append('\n');
        text.append("来电时间：").append(format(call)).append('\n');
        text.append("接待方式：AI 智能体\n");
        if (agent != null) {
            text.append("智能体：").append(agentName).append("（").append(agent.getId()).append("）\n");
        }
        text.append("通话方向：呼入\n");
        text.append("通话记录ID：").append(call.getId());
        return text.toString();
    }

    private String format(CallInfoDO call) {
        if (call.getCallTime() == null) {
            return "—";
        }
        return LocalDateTime.ofInstant(call.getCallTime().toInstant(), ZoneId.systemDefault()).format(DATE_TIME);
    }
}