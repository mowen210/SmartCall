package com.qidiangk.smart.aster.controller;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.qidiangk.smart.aster.constants.CallHangStateEnum;
import com.qidiangk.smart.aster.constants.CallOutTypeEnum;
import com.qidiangk.smart.aster.constants.CallTypeEnum;
import com.qidiangk.smart.aster.dbs.dao.agent.CallAgentDao;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallInfoDao;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallInfoDetailDao;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallTicketDao;
import com.qidiangk.smart.aster.dbs.entity.agent.AgentDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallInfoDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallInfoDetailDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallTicketDO;
import com.qidiangk.smart.aster.service.CallTicketService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import top.jpower.core.auth.utils.ShieldUtil;
import top.jpower.core.dbs.support.Wrappers;
import top.jpower.core.util.rsp.R;
import top.jpower.core.util.utils.Fc;

import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 通话工单接口。
 *
 * <p>工单从通话记录创建，也可以在工单页手工创建；数据持久化在 call_ticket 表。</p>
 */
@Tag(name = "通话工单")
@RestController
@RequiredArgsConstructor
@RequestMapping("/call/tickets")
public class CallTicketController {

    private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final List<String> STATUSES = List.of("待处理", "处理中", "已完成", "已关闭", "已解决");

    private final CallTicketDao callTicketDao;
    private final CallInfoDao callInfoDao;
    private final CallInfoDetailDao callInfoDetailDao;
    private final CallAgentDao callAgentDao;
    private final CallTicketService callTicketService;
    private final ObjectMapper objectMapper;

    @Operation(summary = "工单分页")
    @GetMapping
    public R<Map<String, Object>> list(@RequestParam(defaultValue = "1") int pageNum,
                                       @RequestParam(defaultValue = "10") int pageSize,
                                       @RequestParam(required = false) String keyword,
                                       @RequestParam(required = false) String status,
                                       @RequestParam(required = false) String priority) {
        pageNum = Math.max(1, pageNum);
        pageSize = Math.min(100, Math.max(1, pageSize));

        List<CallTicketDO> all = callTicketDao.list(Wrappers.getQueryWrapper()
                .orderBy(CallTicketDO::getCreateTime).desc());

        Map<String, Object> stats = new LinkedHashMap<>();
        stats.put("total", all.size());
        stats.put("pending", countStatus(all, "待处理"));
        stats.put("processing", countStatus(all, "处理中"));
        stats.put("resolved", all.stream().filter(t -> "已完成".equals(t.getStatus()) || "已解决".equals(t.getStatus())).count());

        String kw = Fc.toStr(keyword).trim().toLowerCase();
        List<CallTicketDO> filtered = all.stream()
                .filter(t -> Fc.isBlank(status) || status.equals(t.getStatus()))
                .filter(t -> Fc.isBlank(priority) || priority.equals(t.getPriority()))
                .filter(t -> kw.isEmpty() || searchText(t).toLowerCase().contains(kw))
                .collect(Collectors.toList());

        int from = Math.min(filtered.size(), (pageNum - 1) * pageSize);
        int to = Math.min(filtered.size(), from + pageSize);
        List<Map<String, Object>> list = filtered.subList(from, to).stream()
                .map(this::toView)
                .collect(Collectors.toList());

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("list", list);
        result.put("total", filtered.size());
        result.put("pageNum", pageNum);
        result.put("pageSize", pageSize);
        result.put("stats", stats);
        return R.data(result);
    }

    @Operation(summary = "工单详情")
    @GetMapping("/{id}")
    public R<Map<String, Object>> detail(@PathVariable Long id) {
        CallTicketDO ticket = callTicketDao.getById(id);
        if (ticket == null) {
            return R.fail("工单不存在");
        }
        return R.data(detailView(ticket));
    }

    @Operation(summary = "创建工单")
    @PostMapping
    public R<Map<String, Object>> create(@RequestBody(required = false) Map<String, Object> body) {
        Map<String, Object> payload = body == null ? Collections.emptyMap() : body;
        Long callId = toLong(payload.get("callId"));
        CallInfoDO call = callId == null ? null : callInfoDao.getById(callId);
        if (callId != null && call == null) {
            return R.fail("关联的通话记录不存在");
        }

        String phone = str(payload.get("phone"), call == null ? "" : Fc.toStr(call.getPhone()));
        String title = str(payload.get("title"), call == null ? "手工工单" : "客户来电工单 · " + phone);
        String description = str(payload.get("description"),
                call == null ? "" : "来电号码 " + phone + "，请及时跟进。");

        CallTicketDO ticket = new CallTicketDO();
        ticket.setTicketNo(callTicketService.nextTicketNo());
        ticket.setCallId(callId);
        ticket.setPhone(phone);
        ticket.setCustomerName(str(payload.get("customerName"), ""));
        ticket.setTitle(title);
        ticket.setType(str(payload.get("type"), "咨询"));
        ticket.setPriority(str(payload.get("priority"), "普通"));
        ticket.setStatus("待处理");
        ticket.setDescription(description);
        ticket.setAssignee(str(payload.get("assignee"), "未分配"));
        ticket.setAssigneeId(str(payload.get("assigneeId"), ""));
        ticket.setCompletionNote(str(payload.get("completionNote"), ""));
        ticket.setAttachmentsJson(attachmentsJson(payload.get("attachments")));
        ticket.setSource(call == null ? "手工创建" : "通话记录");
        ticket.setRecording(call == null ? "" : Fc.toStr(call.getFileId()));
        ticket.setTenantCode(call != null ? call.getTenantCode() : Fc.toStr(ShieldUtil.getTenantCode(), "000000"));
        ticket.setCreateTime(LocalDateTime.now());
        ticket.setUpdateTime(LocalDateTime.now());
        callTicketDao.save(ticket);
        return R.data(detailView(ticket));
    }

    @Operation(summary = "更新工单")
    @PutMapping("/{id}")
    public R<Map<String, Object>> update(@PathVariable Long id,
                                          @RequestBody(required = false) Map<String, Object> body) {
        CallTicketDO ticket = callTicketDao.getById(id);
        if (ticket == null) {
            return R.fail("工单不存在");
        }
        Map<String, Object> payload = body == null ? Collections.emptyMap() : body;
        if (payload.containsKey("title") && Fc.isNotBlank(Fc.toStr(payload.get("title")))) {
            ticket.setTitle(Fc.toStr(payload.get("title")));
        }
        if (payload.containsKey("type")) {
            ticket.setType(str(payload.get("type"), ticket.getType()));
        }
        if (payload.containsKey("priority")) {
            ticket.setPriority(str(payload.get("priority"), ticket.getPriority()));
        }
        if (payload.containsKey("status")) {
            String nextStatus = str(payload.get("status"), ticket.getStatus());
            if ("已解决".equals(nextStatus)) {
                nextStatus = "已完成";
            }
            if (!STATUSES.contains(nextStatus)) {
                return R.fail("不支持的工单状态：" + nextStatus);
            }
            ticket.setStatus(nextStatus);
            if (("已完成".equals(nextStatus) || "已关闭".equals(nextStatus)) && ticket.getCompletedAt() == null) {
                ticket.setCompletedAt(LocalDateTime.now());
            }
        }
        if (payload.containsKey("description")) {
            ticket.setDescription(str(payload.get("description"), ""));
        }
        if (payload.containsKey("assignee")) {
            ticket.setAssignee(str(payload.get("assignee"), "未分配"));
        }
        if (payload.containsKey("assigneeId")) {
            ticket.setAssigneeId(str(payload.get("assigneeId"), ""));
        }
        if (payload.containsKey("completionNote")) {
            ticket.setCompletionNote(str(payload.get("completionNote"), ""));
        }
        if (payload.containsKey("attachments")) {
            ticket.setAttachmentsJson(attachmentsJson(payload.get("attachments")));
        }
        ticket.setUpdateTime(LocalDateTime.now());
        callTicketDao.updateById(ticket);
        return R.data(detailView(ticket));
    }

    private Map<String, Object> detailView(CallTicketDO ticket) {
        Map<String, Object> view = toView(ticket);
        CallInfoDO call = ticket.getCallId() == null ? null : callInfoDao.getById(ticket.getCallId());
        if (call != null) {
            view.put("callTime", format(call.getCallTime()));
            view.put("callDuration", duration(call));
            view.put("direction", call.getType() == null ? "—" : call.getType().getName());
            view.put("callType", typeName(call));
            view.put("recording", Fc.toStr(call.getFileId()));
            AgentDO agent = call.getIvrId() == null ? null : callAgentDao.getById(call.getIvrId());
            view.put("agentName", agent == null ? "—" : Fc.toStr(agent.getName(), "—"));
            List<Map<String, Object>> transcript = new ArrayList<>();
            for (CallInfoDetailDO item : callInfoDetailDao.listByCallInfoId(call.getId())) {
                if (Fc.isBlank(item.getMessage())) {
                    continue;
                }
                Map<String, Object> row = new LinkedHashMap<>();
                Integer type = item.getType();
                // 0=用户 1=AI客服 2=转人工事件 3=人工通话转写；转接/人工段必须单独标识，不能混成用户发言
                row.put("role", type == null ? "user" : (type == 1 ? "ai"
                        : (type == 2 ? "transfer" : (type == 3 ? "transferTalk" : "user"))));
                row.put("text", item.getMessage());
                row.put("time", relativeTime(call.getCallTime(), item.getCreateTime()));
                transcript.add(row);
            }
            view.put("transcript", transcript);
        } else {
            view.put("transcript", Collections.emptyList());
        }
        view.put("attachments", parseAttachments(ticket.getAttachmentsJson()));
        return view;
    }

    private Map<String, Object> toView(CallTicketDO ticket) {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("id", String.valueOf(ticket.getId()));
        row.put("ticketNo", Fc.toStr(ticket.getTicketNo()));
        row.put("callId", ticket.getCallId() == null ? "" : String.valueOf(ticket.getCallId()));
        row.put("phone", Fc.toStr(ticket.getPhone()));
        row.put("customerName", Fc.toStr(ticket.getCustomerName()));
        row.put("title", Fc.toStr(ticket.getTitle()));
        row.put("type", Fc.toStr(ticket.getType()));
        row.put("priority", Fc.toStr(ticket.getPriority()));
        row.put("status", Fc.toStr(ticket.getStatus()));
        row.put("description", Fc.toStr(ticket.getDescription()));
        row.put("assignee", Fc.toStr(ticket.getAssignee()));
        row.put("assigneeId", Fc.toStr(ticket.getAssigneeId()));
        row.put("completionNote", Fc.toStr(ticket.getCompletionNote()));
        row.put("completedAt", format(ticket.getCompletedAt()));
        row.put("source", Fc.toStr(ticket.getSource()));
        row.put("recording", Fc.toStr(ticket.getRecording()));
        row.put("createTime", format(ticket.getCreateTime()));
        row.put("updateTime", format(ticket.getUpdateTime()));
        return row;
    }

    private long countStatus(List<CallTicketDO> rows, String status) {
        return rows.stream().filter(t -> status.equals(t.getStatus())).count();
    }

    private String searchText(CallTicketDO ticket) {
        return Fc.toStr(ticket.getTicketNo()) + Fc.toStr(ticket.getPhone())
                + Fc.toStr(ticket.getTitle()) + Fc.toStr(ticket.getAssignee())
                + Fc.toStr(ticket.getAssigneeId()) + Fc.toStr(ticket.getCallId());
    }

    private String attachmentsJson(Object value) {
        if (value == null) {
            return "[]";
        }
        try {
            return objectMapper.writeValueAsString(value);
        } catch (Exception e) {
            return "[]";
        }
    }

    private List<Map<String, Object>> parseAttachments(String json) {
        if (Fc.isBlank(json)) {
            return Collections.emptyList();
        }
        try {
            List<Map<String, Object>> list = objectMapper.readValue(json, new TypeReference<>() {
            });
            return list == null ? Collections.emptyList() : list;
        } catch (Exception e) {
            return Collections.emptyList();
        }
    }

    private String typeName(CallInfoDO call) {
        if (call.getType() == CallTypeEnum.INNER) {
            return "内部";
        }
        if (call.getOutType() == CallOutTypeEnum.OUT_ROBOT
                || (call.getType() == CallTypeEnum.IN && call.getIvrId() != null)) {
            return "AI";
        }
        return "人工";
    }

    private String duration(CallInfoDO call) {
        if (call.getAnswerTime() == null || call.getHangupTime() == null) {
            return "00:00";
        }
        long seconds = Math.max(0, (call.getHangupTime().getTime() - call.getAnswerTime().getTime()) / 1000);
        return String.format("%02d:%02d", seconds / 60, seconds % 60);
    }

    private String relativeTime(Date callTime, LocalDateTime messageTime) {
        if (callTime == null || messageTime == null) {
            return "00:00";
        }
        long seconds = Math.max(0, ChronoUnit.SECONDS.between(
                callTime.toInstant(), messageTime.atZone(ZoneOffset.UTC).toInstant()));
        return String.format("%02d:%02d", seconds / 60, seconds % 60);
    }

    private String format(Date date) {
        if (date == null) {
            return "";
        }
        return LocalDateTime.ofInstant(date.toInstant(), ZoneId.systemDefault()).format(DATE_TIME);
    }

    private String format(LocalDateTime time) {
        return time == null ? "" : time.format(DATE_TIME);
    }

    private Long toLong(Object value) {
        if (value == null || Fc.isBlank(String.valueOf(value))) {
            return null;
        }
        try {
            return Long.valueOf(String.valueOf(value));
        } catch (NumberFormatException ignored) {
            return null;
        }
    }

    private String str(Object value, String fallback) {
        String text = Fc.toStr(value);
        return Fc.isBlank(text) ? fallback : text;
    }
}
