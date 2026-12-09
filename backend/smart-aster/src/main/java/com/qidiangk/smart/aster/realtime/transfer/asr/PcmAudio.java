package com.qidiangk.smart.aster.realtime.transfer.asr;

import lombok.extern.slf4j.Slf4j;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;

/**
 * 录音字节解析与切片工具（WAV / 裸 PCM）
 * <br/>
 * 通话主录音由 Asterisk {@code MixMonitor} 上传，通常为 8kHz / 16bit / 单声道 WAV；
 * 这里做最小可用的解析与归一化：解析 RIFF 头、声道下混、采样率转换，并支持按“尾部秒数”切片。
 * <br/>
 * 不引入第三方音频库：仅处理 PCM 16bit（电话场景唯一格式），非 16bit 输入按 16bit 处理并告警。
 *
 * @author mr.g
 */
@Slf4j
public record PcmAudio(byte[] pcm, int sampleRate) {

    /** ASR 支持的采样率，其他采样率统一转换为 8000 */
    private static final int TARGET_SAMPLE_RATE = 8000;

    /**
     * 解析录音字节：识别 WAV 头并归一化为 16bit 单声道 PCM
     *
     * @param raw 录音文件字节（WAV 或裸 PCM）
     * @return 归一化后的 PCM 与采样率
     */
    public static PcmAudio parse(byte[] raw) {
        int sampleRate = TARGET_SAMPLE_RATE;
        int channels = 1;
        int bits = 16;
        int dataOffset = 0;
        int dataLength = raw == null ? 0 : raw.length;

        if (isRiff(raw)) {
            int pos = 12;
            while (pos + 8 <= raw.length) {
                String id = new String(raw, pos, 4, StandardCharsets.US_ASCII);
                int size = le32(raw, pos + 4);
                int body = pos + 8;
                if (size < 0 || body + size > raw.length + 1) {
                    // 头部长度异常（截断文件等）：保底按剩余全部数据当作 PCM
                    break;
                }
                if ("fmt ".equals(id)) {
                    channels = Math.max(1, le16(raw, body + 2));
                    sampleRate = Math.max(1, le32(raw, body + 4));
                    bits = Math.max(8, le16(raw, body + 14));
                } else if ("data".equals(id)) {
                    dataOffset = body;
                    dataLength = Math.min(size, raw.length - body);
                    break;
                }
                pos = body + size + (size & 1);
            }
        }

        byte[] pcm = Arrays.copyOfRange(raw, dataOffset, dataOffset + Math.max(0, dataLength));
        if (bits == 8) {
            pcm = unsigned8To16(pcm);
        } else if (bits != 16) {
            log.warn("[TransferASR] 录音位深 {}bit 不受支持，按 16bit 处理", bits);
        }
        if (channels > 1) {
            pcm = downmix(pcm, channels);
        }
        if (sampleRate != TARGET_SAMPLE_RATE && sampleRate != 16000) {
            pcm = resample(pcm, sampleRate, TARGET_SAMPLE_RATE);
            sampleRate = TARGET_SAMPLE_RATE;
        }
        return new PcmAudio(pcm, sampleRate);
    }

    /** 音频总时长（秒），按 16bit 单声道估算 */
    public int durationSeconds() {
        return pcm.length / (sampleRate * 2);
    }

    /**
     * 取录音尾部指定秒数的 PCM
     *
     * @param seconds 目标秒数（≤0 或超过总时长时返回全部音频）
     * @return 尾部 PCM（按样本对齐）
     */
    public byte[] tail(int seconds) {
        if (seconds <= 0) {
            return pcm;
        }
        int bytes = seconds * sampleRate * 2;
        if (bytes >= pcm.length) {
            return pcm;
        }
        int offset = pcm.length - bytes;
        // 对齐到 16bit 样本边界，避免半字节错位产生爆音
        if ((offset & 1) == 1) {
            offset++;
        }
        return Arrays.copyOfRange(pcm, offset, pcm.length);
    }

    private static boolean isRiff(byte[] raw) {
        return raw != null && raw.length > 44
                && raw[0] == 'R' && raw[1] == 'I' && raw[2] == 'F' && raw[3] == 'F';
    }

    private static int le16(byte[] raw, int pos) {
        if (pos + 2 > raw.length) {
            return 0;
        }
        return (raw[pos] & 0xFF) | ((raw[pos + 1] & 0xFF) << 8);
    }

    private static int le32(byte[] raw, int pos) {
        if (pos + 4 > raw.length) {
            return 0;
        }
        return (raw[pos] & 0xFF) | ((raw[pos + 1] & 0xFF) << 8)
                | ((raw[pos + 2] & 0xFF) << 16) | ((raw[pos + 3] & 0xFF) << 24);
    }

    private static short sample(byte[] pcm, int pos) {
        return (short) ((pcm[pos] & 0xFF) | (pcm[pos + 1] << 8));
    }

    /** 8bit 无符号 PCM 转 16bit 有符号 */
    private static byte[] unsigned8To16(byte[] src) {
        byte[] out = new byte[src.length * 2];
        for (int i = 0; i < src.length; i++) {
            short value = (short) (((src[i] & 0xFF) - 128) << 8);
            out[i * 2] = (byte) (value & 0xFF);
            out[i * 2 + 1] = (byte) ((value >> 8) & 0xFF);
        }
        return out;
    }

    /** 多声道下混为单声道（算术平均，避免削顶） */
    private static byte[] downmix(byte[] src, int channels) {
        int frames = src.length / (2 * channels);
        byte[] out = new byte[frames * 2];
        for (int f = 0; f < frames; f++) {
            int sum = 0;
            for (int c = 0; c < channels; c++) {
                sum += sample(src, (f * channels + c) * 2);
            }
            short value = (short) (sum / channels);
            out[f * 2] = (byte) (value & 0xFF);
            out[f * 2 + 1] = (byte) ((value >> 8) & 0xFF);
        }
        return out;
    }

    /** 线性插值重采样（电话窄带场景足够） */
    private static byte[] resample(byte[] src, int fromRate, int toRate) {
        int frames = src.length / 2;
        if (frames == 0) {
            return src;
        }
        int outFrames = (int) ((long) frames * toRate / fromRate);
        byte[] out = new byte[outFrames * 2];
        for (int i = 0; i < outFrames; i++) {
            double srcIndex = (double) i * fromRate / toRate;
            int i0 = (int) srcIndex;
            int i1 = Math.min(frames - 1, i0 + 1);
            double frac = srcIndex - i0;
            short s0 = sample(src, i0 * 2);
            short s1 = sample(src, i1 * 2);
            short value = (short) Math.round(s0 + (s1 - s0) * frac);
            out[i * 2] = (byte) (value & 0xFF);
            out[i * 2 + 1] = (byte) ((value >> 8) & 0xFF);
        }
        return out;
    }
}