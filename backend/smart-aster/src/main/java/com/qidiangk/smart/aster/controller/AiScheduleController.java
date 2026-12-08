package com.qidiangk.smart.aster.controller;

import com.qidiangk.smart.aster.service.AiScheduleService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import top.jpower.core.util.rsp.R;

import java.util.Map;

/**
 * AI 接听时段页面接口。
 *
 * <p>路径独立于通用的 {@code /ui/call/{module}} 资源接口，避免与通用资源路由冲突。</p>
 */
@Slf4j
@RestController
@RequiredArgsConstructor
@RequestMapping("/ui/call/ai-schedule")
public class AiScheduleController {

    private final AiScheduleService aiScheduleService;

    @GetMapping("/overview")
    public R<Map<String, Object>> overview() {
        return R.data(aiScheduleService.overview());
    }

    @PutMapping("/config")
    public R<Map<String, Object>> saveConfig(@RequestBody Map<String, Object> payload) {
        try {
            return R.data(aiScheduleService.saveConfig(payload));
        } catch (IllegalArgumentException e) {
            return R.print(400, e.getMessage(), false);
        } catch (Exception e) {
            log.error("[AI-Schedule] 保存配置失败", e);
            return R.print(500, "保存配置失败，请稍后重试", false);
        }
    }

    @PostMapping("/ranges")
    public R<Map<String, Object>> createRange(@RequestBody Map<String, Object> payload) {
        try {
            return R.data(aiScheduleService.createRange(payload));
        } catch (IllegalArgumentException e) {
            return R.print(400, e.getMessage(), false);
        } catch (Exception e) {
            log.error("[AI-Schedule] 新增时段失败", e);
            return R.print(500, "新增时段失败，请稍后重试", false);
        }
    }

    @PutMapping("/ranges/{id}")
    public R<Map<String, Object>> updateRange(@PathVariable String id,
                                              @RequestBody Map<String, Object> payload) {
        try {
            return R.data(aiScheduleService.updateRange(id, payload));
        } catch (IllegalArgumentException e) {
            return R.print(400, e.getMessage(), false);
        } catch (Exception e) {
            log.error("[AI-Schedule] 修改时段失败, id={}", id, e);
            return R.print(500, "修改时段失败，请稍后重试", false);
        }
    }

    @DeleteMapping("/ranges/{id}")
    public R<Boolean> deleteRange(@PathVariable String id) {
        try {
            return R.data(aiScheduleService.deleteRange(id));
        } catch (Exception e) {
            log.error("[AI-Schedule] 删除时段失败, id={}", id, e);
            return R.print(500, "删除时段失败，请稍后重试", false);
        }
    }
}
