package com.qidiangk.smart.system.controller;

import com.qidiangk.smart.common.ui.UiDataService;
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
 * 系统设置页面统一数据接口。
 * <p>对应租户、组织、权限、系统管理、资源与日志页面，数据均来自数据库。</p>
 */
@RestController
@RequestMapping("/ui/resource")
@RequiredArgsConstructor
public class UiResourceController {

    private final UiDataService uiDataService;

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

    @PostMapping("/{module}")
    public R<Map<String, Object>> create(@PathVariable String module, @RequestBody Map<String, Object> payload) {
        try {
            return R.data(uiDataService.create(module, payload));
        } catch (Exception e) {
            return R.print(400, e.getMessage(), false);
        }
    }

    @PutMapping("/{module}/{id}")
    public R<Map<String, Object>> update(@PathVariable String module, @PathVariable String id,
                                         @RequestBody Map<String, Object> payload) {
        try {
            return R.data(uiDataService.update(module, id, payload));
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
