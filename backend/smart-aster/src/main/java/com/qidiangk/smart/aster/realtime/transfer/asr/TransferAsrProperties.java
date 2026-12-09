package com.qidiangk.smart.aster.realtime.transfer.asr;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

import java.io.Serializable;

/**
 * 转人工人工段录音转写配置
 * <br/>
 * 配置前缀：{@code smartcall.transfer-asr}
 * <br/>
 * 转人工结束后，系统把通话主录音尾部（坐席接听至挂机）切片送 ASR 识别，
 * 结果按句写入 {@code call_info_detail}（类型 {@code TRANSFER_TALK}）供通话记录展示。
 *
 * @author mr.g
 */
@Data
@Component
@ConfigurationProperties(prefix = "smartcall.transfer-asr")
public class TransferAsrProperties implements Serializable {

    /**
     * 是否启用人工段录音转写
     * <br/>
     * 关闭后转人工仍留痕“人工坐席已接听”，但没有逐句转写
     */
    private boolean enabled = true;

    /**
     * 转写模型
     * <br/>
     * 留空则复用 {@code ivr.dashscope.asr-option.model}（默认 qwen3-asr-flash-realtime）
     */
    private String model;

    /**
     * 音频语言（中文 zh）
     */
    private String language = "zh";

    /**
     * 音频送速倍率：1=实时速率
     * <br/>
     * 大于 1 可缩短转写耗时，过大会影响服务端 VAD 断句质量，建议 2~4
     */
    private double feedSpeed = 3.0d;

    /**
     * 单次转写送识别的音频上限（秒），超出部分只取尾部
     * <br/>
     * 防止超长通话占用线程与流量
     */
    private int maxSeconds = 180;

    /**
     * 人工段尾部补偿（秒）
     * <br/>
     * 坐席通话时长由 AMI/通道变量给出，存在 1~2 秒误差，取尾部时额外向前多取该时长
     */
    private int tailMarginSeconds = 3;

    /**
     * 无法获取坐席通话时长时的默认切片长度（秒）
     */
    private int fallbackSeconds = 60;

    /**
     * VAD 断句静音时长（ms）
     */
    private int maxEndSilence = 800;

    /**
     * 结束后等待服务端吐出最后一句转写的超时（秒）
     */
    private int drainTimeoutSeconds = 20;

    /**
     * 双轨分轨方向交换。
     * <br/>
     * 默认 r 轨=客户、t 轨=坐席；若现场验证发现标签反了（个别 Asterisk 版本方向语义不同），
     * 置为 true 即交换客户/坐席标签，无需发版。
     */
    private boolean swapTracks = false;
}