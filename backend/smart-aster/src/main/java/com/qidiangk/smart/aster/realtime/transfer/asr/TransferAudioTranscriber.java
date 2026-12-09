package com.qidiangk.smart.aster.realtime.transfer.asr;

import cn.hutool.core.thread.ThreadUtil;
import com.alibaba.dashscope.audio.omni.OmniRealtimeCallback;
import com.alibaba.dashscope.audio.omni.OmniRealtimeConfig;
import com.alibaba.dashscope.audio.omni.OmniRealtimeConversation;
import com.alibaba.dashscope.audio.omni.OmniRealtimeModality;
import com.alibaba.dashscope.audio.omni.OmniRealtimeParam;
import com.alibaba.dashscope.audio.omni.OmniRealtimeTranscriptionParam;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.qidiangk.smart.aster.tripartite.property.DashScopeProperty;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import top.jpower.core.util.utils.Fc;

import java.util.ArrayList;
import java.util.Base64;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicReference;

/**
 * 人工段录音转写器（DashScope Qwen-ASR 实时接口，一次性会话）
 * <br/>
 * 与实时通话中的 {@code DashScopeQwenAsrClient} 不同：本类<b>不是一个麦克风流</b>的服务端代理，
 * 而是把一段已有 PCM 录音整段送识别，累计<b>所有</b>断句结果后返回文本列表：
 * <ul>
 *   <li>实时 ASR 客户端每轮只返回第一句（用于打断判定），无法用于整段转写；</li>
 *   <li>本类持续 appendAudio 直至录音结束，再 endSession 排空服务端残留事件，最后汇总全部句子。</li>
 * </ul>
 * 音频按配置倍速分片推送（默认 3 倍速），既避免一次性灌入导致服务端 VAD 误判，也压缩转写耗时。
 *
 * @author mr.g
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class TransferAudioTranscriber {

    /** 每片音频时长（ms） */
    private static final int CHUNK_MILLIS = 200;

    private final TransferAsrProperties properties;
    private final DashScopeProperty dashScopeProperty;

    /**
     * 转写一段 16bit 单声道 PCM
     *
     * @param pcm        音频数据（16bit 小端单声道）
     * @param sampleRate 采样率（8000/16000）
     * @param apiKey     模型 API KEY（优先用智能体模型 Key，为空回退配置）
     * @return 识别出的句子列表（按时间顺序，已去空白；失败或无语音返回空列表）
     */
    public List<String> transcribe(byte[] pcm, int sampleRate, String apiKey) {
        if (pcm == null || pcm.length < sampleRate) {
            return Collections.emptyList();
        }
        String key = Fc.isNotBlank(apiKey) ? apiKey : dashScopeProperty.getApiKey();
        if (Fc.isBlank(key)) {
            log.warn("[TransferASR] 未配置 DashScope API KEY，跳过人工段转写");
            return Collections.emptyList();
        }
        String model = Fc.isNotBlank(properties.getModel())
                ? properties.getModel()
                : Fc.toStr(dashScopeProperty.getAsrOption().getModel(), "qwen3-asr-flash-realtime");

        List<String> sentences = Collections.synchronizedList(new ArrayList<>());
        CountDownLatch finished = new CountDownLatch(1);
        AtomicReference<String> error = new AtomicReference<>();
        AtomicBoolean opened = new AtomicBoolean(false);

        OmniRealtimeCallback callback = new OmniRealtimeCallback() {
            @Override
            public void onOpen() {
                opened.set(true);
                log.info("[TransferASR] 连接已建立, model={}, sampleRate={}", model, sampleRate);
            }

            @Override
            public void onEvent(JsonObject message) {
                String type = getString(message, "type");
                if (Fc.isBlank(type)) {
                    return;
                }
                switch (type) {
                    case "conversation.item.input_audio_transcription.completed" -> {
                        String text = getString(message, "transcript");
                        if (Fc.isNotBlank(text)) {
                            sentences.add(text.trim());
                        }
                    }
                    case "conversation.item.input_audio_transcription.failed" -> {
                        error.set(message.toString());
                        log.warn("[TransferASR] 单句识别失败: {}", message);
                    }
                    case "error" -> {
                        error.set(message.toString());
                        finished.countDown();
                    }
                    case "session.finished", "session.ended" -> finished.countDown();
                    default -> {
                        // 其余事件（speech_started/committed 等）无需处理
                    }
                }
            }

            @Override
            public void onClose(int code, String reason) {
                log.info("[TransferASR] 连接关闭, code={}, reason={}", code, reason);
                finished.countDown();
            }
        };

        OmniRealtimeTranscriptionParam transcription = new OmniRealtimeTranscriptionParam();
        transcription.setLanguage(Fc.toStr(properties.getLanguage(), "zh"));
        transcription.setInputSampleRate(sampleRate);
        transcription.setInputAudioFormat("pcm");

        OmniRealtimeConfig config = OmniRealtimeConfig.builder()
                .modalities(Collections.singletonList(OmniRealtimeModality.TEXT))
                .enableTurnDetection(Boolean.TRUE)
                .turnDetectionSilenceDurationMs(properties.getMaxEndSilence())
                .transcriptionConfig(transcription)
                .build();

        OmniRealtimeParam param = OmniRealtimeParam.builder()
                .model(model)
                .apikey(key)
                .url(Fc.isNotBlank(dashScopeProperty.getWebsocketUrl()) ? dashScopeProperty.getWebsocketUrl() : null)
                .build();

        OmniRealtimeConversation conversation = null;
        try {
            conversation = new OmniRealtimeConversation(param, callback);
            conversation.connect();
            conversation.updateSession(config);

            int chunkBytes = sampleRate * 2 * CHUNK_MILLIS / 1000;
            long sleepMillis = Math.max(10L, (long) (CHUNK_MILLIS / Math.max(1.0d, properties.getFeedSpeed())));
            Base64.Encoder encoder = Base64.getEncoder();
            for (int offset = 0; offset < pcm.length; offset += chunkBytes) {
                int end = Math.min(pcm.length, offset + chunkBytes);
                conversation.appendAudio(encoder.encodeToString(java.util.Arrays.copyOfRange(pcm, offset, end)));
                ThreadUtil.sleep(sleepMillis);
            }
            // 录音推送结束：通知服务端收尾并排空最后一句的识别结果
            conversation.endSessionAsync();
            boolean drained = finished.await(Math.max(5, properties.getDrainTimeoutSeconds()), TimeUnit.SECONDS);
            if (!drained) {
                log.warn("[TransferASR] 等待收尾超时, 已识别句数={}", sentences.size());
            }
            if (Fc.isNotBlank(error.get())) {
                log.warn("[TransferASR] 识别过程中出现异常事件, 已识别句数={}, detail={}", sentences.size(), error.get());
            }
            log.info("[TransferASR] 转写完成, 模型={}, 音频={}秒, 句数={}", model, pcm.length / (sampleRate * 2), sentences.size());
            return new ArrayList<>(sentences);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            log.warn("[TransferASR] 转写被中断, 已识别句数={}", sentences.size());
            return new ArrayList<>(sentences);
        } catch (Exception e) {
            log.error("[TransferASR] 人工段转写失败, model={}, opened={}==>>{}", model, opened.get(), e.getMessage(), e);
            return new ArrayList<>(sentences);
        } finally {
            if (conversation != null) {
                try {
                    conversation.close();
                } catch (Exception ignored) {
                    // 关闭失败不影响已获取的识别结果
                }
            }
        }
    }

    /** 从事件中安全读取字符串字段 */
    private static String getString(JsonObject obj, String key) {
        if (obj == null || !obj.has(key)) {
            return null;
        }
        JsonElement element = obj.get(key);
        if (element == null || element.isJsonNull()) {
            return null;
        }
        return element.getAsString();
    }
}