package com.qidiangk.smart.aster.controller;

import com.qidiangk.smart.aster.service.MaxKbKnowledgeService;
import com.qidiangk.smart.aster.service.SeatSipAccountService;
import com.qidiangk.smart.aster.service.SeatSignInService;
import com.qidiangk.smart.common.ui.UiDataService;
import com.qidiangk.smart.common.ui.UiOperationLogService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import top.jpower.core.util.rsp.R;

import java.util.List;
import java.util.Map;

/**
 * 呼叫中心页面统一数据接口。
 * <p>模型、音色、变量、智能体、线路、外呼、坐席与坐席组均落库。</p>
 */
@RestController
@RequestMapping("/ui/call")
@RequiredArgsConstructor
public class UiCallController {

    private final UiDataService uiDataService;
    private final UiOperationLogService operationLogService;
    private final MaxKbKnowledgeService maxKbKnowledgeService;
    private final SeatSignInService seatSignInService;
    private final SeatSipAccountService seatSipAccountService;

    @GetMapping("/maxkb/knowledge-bases")
    public R<List<Map<String, Object>>> maxkbKnowledgeBases() {
        long started = System.nanoTime();
        try {
            List<Map<String, Object>> data = maxKbKnowledgeService.listKnowledgeBases();
            operationLogService.success("agents", "同步知识库", null, started);
            return R.data(data);
        } catch (Exception e) {
            operationLogService.failure("agents", "同步知识库", null, e.getMessage(), started);
            return R.print(400, e.getMessage(), false);
        }
    }

    @GetMapping("/{module}")
    public R<List<Map<String, Object>>> list(@PathVariable String module,
                                             @RequestParam(required = false) String keyword,
                                             @RequestParam(required = false) String status) {
        try {
            return R.data(uiDataService.list(module, keyword, status));
        } catch (Exception e) {
            return R.print(400, e.getMessage(), false);
        }
    }

    /**
     * 坐席上线：把分机加入坐席组队列并同步业务状态。
     */
    @PostMapping("/seats/{id}/checkin")
    public R<Map<String, Object>> seatCheckin(@PathVariable String id) {
        try {
            return R.data(seatSignInService.checkin(id));
        } catch (Exception e) {
            return R.print(400, e.getMessage(), false);
        }
    }

    /**
     * 坐席下线：从队列移除分机并同步业务状态。
     */
    @PostMapping("/seats/{id}/checkout")
    public R<Map<String, Object>> seatCheckout(@PathVariable String id) {
        try {
            return R.data(seatSignInService.checkout(id));
        } catch (Exception e) {
            return R.print(400, e.getMessage(), false);
        }
    }

    @PostMapping("/{module}")
    public R<Map<String, Object>> create(@PathVariable String module, @RequestBody Map<String, Object> payload) {
        try {
            Map<String, Object> saved = uiDataService.create(module, payload);
            if ("seats".equals(module)) {
                try {
                    seatSipAccountService.sync(saved, payload);
                } catch (RuntimeException sipError) {
                    uiDataService.delete(module, saved.get("id"));
                    throw new IllegalStateException("坐席已保存，但 SIP 账号创建失败：" + sipError.getMessage(), sipError);
                }
            }
            return R.data(saved);
        } catch (Exception e) {
            return R.print(400, e.getMessage(), false);
        }
    }

    @PutMapping("/{module}/{id}")
    public R<Map<String, Object>> update(@PathVariable String module, @PathVariable String id,
                                         @RequestBody Map<String, Object> payload) {
        try {
            Map<String, Object> saved = uiDataService.update(module, id, payload);
            if ("seats".equals(module)) {
                seatSipAccountService.sync(saved, payload);
            }
            return R.data(saved);
        } catch (Exception e) {
            return R.print(400, e.getMessage(), false);
        }
    }

    @DeleteMapping("/{module}/{id}")
    public R<Boolean> delete(@PathVariable String module, @PathVariable String id) {
        try {
            return R.status(uiDataService.delete(module, id));
        } catch (Exception e) {
            return R.print(400, e.getMessage(), false);
        }
    }
}
