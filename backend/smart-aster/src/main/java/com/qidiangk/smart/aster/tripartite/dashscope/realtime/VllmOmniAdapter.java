package com.qidiangk.smart.aster.tripartite.dashscope.realtime;

import com.qidiangk.smart.aster.realtime.model.RealtimeModelAdapter;
import com.qidiangk.smart.aster.realtime.model.RealtimeModelSession;
import com.qidiangk.smart.aster.realtime.model.RealtimeSessionConfig;
import com.qidiangk.smart.aster.realtime.model.RealtimeSessionListener;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;

/**
 * Omni开源模型使用VLLM推理框架 协议端对端实时模型适配策略
 *
 * <p>
 * 模型地址：<a href="https://huggingface.co/Qwen/Qwen3-Omni-30B-A3B-Instruct">Qwen3-Omni-30B-A3B-Instruct</a>
 * <p>
 * VLLM推理框架地址：<a href="https://github.com/vllm-project/vllm-omni">vllm-omni</a>
 *
 * @author mr.g
 * @see VllmOmniSession
 */
@Slf4j
@Component
@Order(1)
public class VllmOmniAdapter implements RealtimeModelAdapter {

    /** 厂商标识 */
    public static final String PROVIDER = "dashscope";

    /** 固定输入采样率（Hz） */
    public static final int INPUT_RATE = 16000;

    /** 固定输出采样率（Hz） */
    public static final int OUTPUT_RATE = 24000;

    @Override
    public String provider() {
        return PROVIDER;
    }

    /**
     * url 为空表示走厂商默认（百炼公网地址）；当前工程未注册独立的百炼公网适配器，
     * 因此由本适配器统一接管官方默认地址、显式百炼地址以及自建/第三方 vLLM 地址。
     */
    @Override
    public boolean supports(RealtimeSessionConfig config) {
        if (config == null) {
            return false;
        }
        return true;
    }

    @Override
    public Integer getOutputSampleRate(RealtimeSessionConfig config) {
        return OUTPUT_RATE;
    }

    @Override
    public Integer getInputSampleRate(RealtimeSessionConfig config) {
        return INPUT_RATE;
    }

    @Override
    public RealtimeModelSession createSession(RealtimeSessionConfig config, RealtimeSessionListener listener) {
        return new VllmOmniSession(config, listener);
    }
}
