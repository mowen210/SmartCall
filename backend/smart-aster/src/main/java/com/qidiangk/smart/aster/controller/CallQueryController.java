package com.qidiangk.smart.aster.controller;

import com.mybatisflex.core.query.QueryWrapper;
import com.qidiangk.smart.aster.constants.CallHangStateEnum;
import com.qidiangk.smart.aster.constants.CallOutTypeEnum;
import com.qidiangk.smart.aster.constants.CallTypeEnum;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallInfoDao;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallInfoDetailDao;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallInfoDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallInfoDetailDO;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import top.jpower.core.dbs.support.Wrappers;
import top.jpower.core.util.rsp.R;
import top.jpower.core.util.utils.Fc;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 呼叫中心只读查询接口，供前端分析页和通话记录页使用。
 */
@Tag(name = "呼叫中心查询")
@RestController
@RequiredArgsConstructor
@RequestMapping("/call")
public class CallQueryController {

    private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final DateTimeFormatter MONTH_DAY = DateTimeFormatter.ofPattern("MM-dd");

    private final CallInfoDao callInfoDao;
    private final CallInfoDetailDao callInfoDetailDao;

    @Operation(summary = "分析页概览")
    @GetMapping("/overview")
    public R<Map<String, Object>> overview(@RequestParam(defaultValue = "today") String period) {
        Date start = startOf(period);
        List<CallInfoDO> calls = callInfoDao.list(Wrappers.getQueryWrapper()
                .ge(CallInfoDO::getCallTime, start)
                .le(CallInfoDO::getCallTime, new Date())
                .orderBy(CallInfoDO::getCallTime).desc());

        long total = calls.size();
        long ai = calls.stream().filter(this::isAi).count();
        double avgSeconds = calls.stream()
                .filter(c -> c.getAnswerTime() != null && c.getHangupTime() != null)
                .mapToLong(c -> Math.max(0, (c.getHangupTime().getTime() - c.getAnswerTime().getTime()) / 1000))
                .average()
                .orElse(0);

        Map<String, Object> result = new LinkedHashMap<>();
        Map<String, Object> kpi = new LinkedHashMap<>();
        kpi.put("total", total);
        kpi.put("ai", ai);
        kpi.put("human", total - ai);
        kpi.put("avgDurationSec", Math.round(avgSeconds));
        result.put("kpi", kpi);
        result.put("trend", buildTrend(calls, period));
        // 当前数据库没有独立的意图字段，先返回空数组，前端显示空态。
        result.put("intentDist", new ArrayList<>());
        result.put("seatStatus", buildSeatStatus(calls));
        result.put("seats", new ArrayList<>());
        result.put("recent", calls.stream().limit(6).map(this::toView).collect(Collectors.toList()));
        result.put("period", period);
        return R.data(result);
    }

    @Operation(summary = "通话记录分页")
    @GetMapping("/records")
    public R<Map<String, Object>> records(@RequestParam(defaultValue = "1") int pageNum,
                                          @RequestParam(defaultValue = "8") int pageSize,
                                          @RequestParam(required = false) String keyword,
                                          @RequestParam(required = false) String direction,
                                          @RequestParam(required = false) String type,
                                          @RequestParam(required = false) String status) {
        pageNum = Math.max(1, pageNum);
        pageSize = Math.min(100, Math.max(1, pageSize));

        QueryWrapper qw = Wrappers.getQueryWrapper().orderBy(CallInfoDO::getCallTime).desc();
        CallTypeEnum callType = parseDirection(direction);
        if (callType != null) {
            qw.eq(CallInfoDO::getType, callType);
        }
        List<CallInfoDO> all = callInfoDao.list(qw);

        String kw = Fc.toStr(keyword).trim();
        List<CallInfoDO> filtered = all.stream()
                .filter(c -> Fc.isBlank(type) || type.equals(typeName(c)))
                .filter(c -> Fc.isBlank(status) || status.equals(statusName(c)))
                .filter(c -> Fc.isBlank(kw) || searchText(c).contains(kw))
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
        return R.data(result);
    }

    @Operation(summary = "通话记录详情")
    @GetMapping("/records/{id}")
    public R<Map<String, Object>> detail(@PathVariable Long id) {
        CallInfoDO call = callInfoDao.getById(id);
        if (call == null) {
            return R.fail("通话记录不存在");
        }
        Map<String, Object> view = toView(call);
        List<Map<String, Object>> transcript = new ArrayList<>();
        for (CallInfoDetailDO item : callInfoDetailDao.listByCallInfoId(id)) {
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
        view.put("summary", transcript.isEmpty() ? "暂无通话摘要" : "共 " + transcript.size() + " 条对话消息");
        return R.data(view);
    }

    private Date startOf(String period) {
        LocalDate today = LocalDate.now();
        LocalDate start = switch (Fc.toStr(period)) {
            case "week" -> today.minusDays(6);
            case "month" -> today.minusDays(29);
            default -> today;
        };
        return Date.from(start.atStartOfDay(ZoneId.systemDefault()).toInstant());
    }

    private List<Map<String, Object>> buildTrend(List<CallInfoDO> calls, String period) {
        List<Map<String, Object>> trend = new ArrayList<>();
        LocalDate today = LocalDate.now();
        if ("today".equals(period)) {
            long[][] counts = new long[3][24];
            for (CallInfoDO call : calls) {
                LocalDateTime time = localDateTime(call.getCallTime());
                if (time == null) {
                    continue;
                }
                int hour = time.getHour();
                counts[0][hour] += call.getType() == CallTypeEnum.IN ? 1 : 0;
                counts[1][hour] += call.getType() == CallTypeEnum.OUT ? 1 : 0;
                counts[2][hour] += isAi(call) ? 1 : 0;
            }
            for (int hour = 0; hour < 24; hour++) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("label", String.format("%02d:00", hour));
                row.put("inbound", counts[0][hour]);
                row.put("outbound", counts[1][hour]);
                row.put("ai", counts[2][hour]);
                trend.add(row);
            }
            return trend;
        }

        int buckets = "week".equals(period) ? 7 : 4;
        long[][] counts = new long[3][buckets];
        LocalDate startDate = "week".equals(period) ? today.minusDays(6) : today.minusDays(29);
        for (CallInfoDO call : calls) {
            LocalDateTime time = localDateTime(call.getCallTime());
            if (time == null) {
                continue;
            }
            long days = ChronoUnit.DAYS.between(startDate, time.toLocalDate());
            int bucket = "week".equals(period)
                    ? (int) Math.max(0, Math.min(6, days))
                    : (int) Math.max(0, Math.min(3, days / 7));
            counts[0][bucket] += call.getType() == CallTypeEnum.IN ? 1 : 0;
            counts[1][bucket] += call.getType() == CallTypeEnum.OUT ? 1 : 0;
            counts[2][bucket] += isAi(call) ? 1 : 0;
        }
        for (int i = 0; i < buckets; i++) {
            Map<String, Object> row = new LinkedHashMap<>();
            if ("week".equals(period)) {
                row.put("label", startDate.plusDays(i).format(MONTH_DAY));
            } else {
                row.put("label", "第" + (i + 1) + "周");
            }
            row.put("inbound", counts[0][i]);
            row.put("outbound", counts[1][i]);
            row.put("ai", counts[2][i]);
            trend.add(row);
        }
        return trend;
    }

    private List<Map<String, Object>> buildSeatStatus(List<CallInfoDO> calls) {
        Map<String, Boolean> status = new LinkedHashMap<>();
        for (CallInfoDO call : calls) {
            if (Fc.isNotBlank(call.getExtension())) {
                status.put(call.getExtension(), call.getHangupTime() == null);
            }
        }
        long busy = status.values().stream().filter(Boolean::booleanValue).count();
        long offline = status.size() - busy;
        List<Map<String, Object>> rows = new ArrayList<>();
        rows.add(seatStatus("通话中", busy, "#2f6bff"));
        rows.add(seatStatus("离线", offline, "#94a3b8"));
        return rows;
    }

    private Map<String, Object> seatStatus(String label, long value, String color) {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("label", label);
        row.put("value", value);
        row.put("color", color);
        return row;
    }

    private Map<String, Object> toView(CallInfoDO call) {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("id", String.valueOf(call.getId()));
        row.put("phone", Fc.toStr(call.getPhone()));
        row.put("direction", call.getType() == null ? "—" : call.getType().getName());
        row.put("type", typeName(call));
        row.put("intent", "—");
        row.put("status", statusName(call));
        row.put("duration", duration(call));
        row.put("startTime", format(call.getCallTime()));
        row.put("line", Fc.isNotBlank(call.getChannelLine()) ? call.getChannelLine() : Fc.toStr(call.getChannelName()));
        row.put("seat", Fc.isNotBlank(call.getExtension()) ? call.getExtension() : (isAi(call) ? "AI 机器人" : "未分配"));
        row.put("sentiment", "neutral");
        row.put("summary", "");
        row.put("recording", Fc.toStr(call.getFileId()));
        return row;
    }

    private boolean isAi(CallInfoDO call) {
        if (call.getOutType() == CallOutTypeEnum.OUT_ROBOT) {
            return true;
        }
        return call.getType() == CallTypeEnum.IN && call.getIvrId() != null;
    }

    private String typeName(CallInfoDO call) {
        if (call.getType() == CallTypeEnum.INNER) {
            return "内部";
        }
        return isAi(call) ? "AI" : "人工";
    }

    private String statusName(CallInfoDO call) {
        if (call.getHangupTime() == null) {
            return "通话中";
        }
        if (Boolean.TRUE.equals(call.getIsTransfer())) {
            return "已转接";
        }
        CallHangStateEnum hangup = call.getHangupState();
        if (hangup == null || hangup == CallHangStateEnum.NORMALLY) {
            return "已完成";
        }
        if (hangup == CallHangStateEnum.AGENT_FULL) {
            return "排队放弃";
        }
        if (hangup == CallHangStateEnum.EMPTY
                || hangup == CallHangStateEnum.UN_ANSWER
                || hangup == CallHangStateEnum.BUSY
                || hangup == CallHangStateEnum.NO_ANSWER
                || hangup == CallHangStateEnum.REJECTED) {
            return "未接通";
        }
        return "异常";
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
        // call_info_detail.create_time 由 MySQL 的 CURRENT_TIMESTAMP 生成，容器数据库按 UTC 存储；
        // 如果按 JVM 的 Asia/Shanghai 解释会比 call_time 早 8 小时，导致转写时间全部显示 00:00。
        long seconds = Math.max(0, ChronoUnit.SECONDS.between(
                callTime.toInstant(), messageTime.atZone(ZoneOffset.UTC).toInstant()));
        return String.format("%02d:%02d", seconds / 60, seconds % 60);
    }

    private String searchText(CallInfoDO call) {
        return Fc.toStr(call.getId()) + Fc.toStr(call.getPhone())
                + Fc.toStr(call.getExtension()) + Fc.toStr(call.getChannelLine());
    }

    private CallTypeEnum parseDirection(String direction) {
        if ("呼入".equals(direction)) {
            return CallTypeEnum.IN;
        }
        if ("呼出".equals(direction)) {
            return CallTypeEnum.OUT;
        }
        if ("内部".equals(direction) || "内部通话".equals(direction)) {
            return CallTypeEnum.INNER;
        }
        return null;
    }

    private String format(Date date) {
        return date == null ? "" : localDateTime(date).format(DATE_TIME);
    }

    private LocalDateTime localDateTime(Date date) {
        return date == null ? null : LocalDateTime.ofInstant(date.toInstant(), ZoneId.systemDefault());
    }
}
