package com.qidiangk.smart.aster.controller;

import com.qidiangk.smart.aster.service.CallUpstreamService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import top.jpower.core.util.rsp.R;

import java.util.Map;

/**
 * 外线（向上级 SIP 注册为客户端）配置接口。
 */
@Tag(name = "外线接入")
@RestController
@RequiredArgsConstructor
@RequestMapping("/call/upstream")
public class CallUpstreamController {

    private final CallUpstreamService upstreamService;

    @Operation(summary = "外线配置与实时注册状态")
    @GetMapping
    public R<Map<String, Object>> status() {
        try {
            return R.data(upstreamService.status());
        } catch (Exception e) {
            return R.fail(e.getMessage());
        }
    }

    @Operation(summary = "保存外线配置")
    @PostMapping("/config")
    public R<Map<String, Object>> save(@RequestBody(required = false) Map<String, Object> payload) {
        try {
            return R.data(upstreamService.save(payload));
        } catch (Exception e) {
            return R.fail(e.getMessage());
        }
    }

    @Operation(summary = "保存并应用公网 IP")
    @PostMapping("/network")
    public R<Map<String, Object>> network(@RequestBody(required = false) Map<String, Object> payload) {
        try {
            String publicIp = payload == null ? "" : String.valueOf(payload.getOrDefault("publicIp", ""));
            return R.data(upstreamService.saveNetwork(publicIp));
        } catch (Exception e) {
            return R.fail(e.getMessage());
        }
    }

    @Operation(summary = "启动或停止外线注册")
    @PostMapping("/apply")
    public R<Map<String, Object>> apply(@RequestParam(defaultValue = "start") String action) {
        try {
            return R.data(upstreamService.apply(action));
        } catch (Exception e) {
            return R.fail(e.getMessage());
        }
    }
}