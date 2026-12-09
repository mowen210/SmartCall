package com.qidiangk.smart.aster.realtime.transfer.asr;

import com.qidiangk.smart.aster.constants.CallMessageTypeEnum;
import com.qidiangk.smart.aster.realtime.transfer.SplitTracks;
import com.qidiangk.smart.aster.service.IProcessService;
import com.qidiangk.smart.aster.utils.RecordUtil;
import com.qidiangk.smart.resource.api.dto.FileDTO;
import com.qidiangk.smart.resource.api.feign.FileClient;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;
import top.jpower.core.util.rsp.R;
import top.jpower.core.util.utils.Fc;

import java.util.List;

/**
 * 转人工人工段录音转写编排服务
 * <br/>
 * 流程（全部在 {@code @Async} 线程执行，不占用 AGI 通道线程与转接收尾路径）：
 * <ol>
 *   <li>等待通话主录音上传完成，取得录音文件 ID（{@link RecordUtil#waitRecordFileId}）；</li>
 *   <li>按文件 ID 下载录音字节（{@link FileClient#getFileDetail}，内网 Feign，无需公网可访问地址）；</li>
 *   <li>解析 WAV 头并归一化为 16kHz/8kHz 16bit 单声道 PCM（{@link PcmAudio}）；</li>
 *   <li>按坐席通话时长切出人工段（录音结束时系统立即挂断客户，故人工段位于录音尾部）；</li>
 *   <li>调用 ASR 转写（{@link TransferAudioTranscriber}），按句写入 {@code call_info_detail}
 *       （类型 {@link CallMessageTypeEnum#TRANSFER_TALK}）。</li>
 * </ol>
 * 任何一步失败只记录日志，不影响已经完成的转接留痕与通话收尾。
 *
 * @author mr.g
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class TransferTranscriptService {

    private final FileClient fileClient;
    private final TransferAudioTranscriber transcriber;
    private final TransferAsrProperties properties;

    /**
     * 会话记录服务。
     * <br/>
     * 必须延迟注入：依赖链为 {@code ProcessServiceImpl → RealtimeSessionRunner → RealtimeQueueTransfer
     * → 本服务 → IProcessService}，构造器直接注入会形成循环依赖，Spring Boot 3 默认禁止循环引用，
     * 后端将无法启动（表现为前端 502）。
     */
    @Lazy
    @Autowired
    private IProcessService processService;

    /**
     * 异步转写人工段并写入对话流水（双轨优先，混音兑底）。
     * <br/>
     * 双轨模式：转接时启动的分轨录音（客户轨/坐席轨分别上传），分别转写后按「客户 {分机}」/「坐席 {分机}」
     * 前缀写入，能区分说话人；AI 播报发生在转接前，天然不进这两条轨。
     * 双轨任一轨不可用时兑底用主录音（混音）切片转写，此时无法区分说话人，逐句以「人工段」前缀写入。
     *
     * @param uniqueId    呼叫者通道 uniqueid（通话记录 linkedId）
     * @param recordId    通话主录音标识（混音，兑底转写用）
     * @param talkSeconds 坐席通话秒数（≤0 时按配置的兑底时长切尾部）
     * @param apiKey      智能体模型的 API KEY（为空时回退 {@code ivr.dashscope.api-key}）
     * @param callerLabel 客户侧标签（如「客户 1001」，可空）
     * @param agentLabel  坐席侧标签（如「坐席 1002」，可空）
     * @param tracks      分轨录音句柄（可为 null，走混音兑底）
     */
    @Async
    public void transcribe(String uniqueId, String recordId, int talkSeconds, String apiKey,
                           String callerLabel, String agentLabel, SplitTracks tracks) {
        if (!properties.isEnabled()) {
            return;
        }
        if (Fc.isBlank(uniqueId)) {
            log.warn("[TransferASR] 转写入参不完整, 跳过, uniqueId={}", uniqueId);
            return;
        }
        // ── 双轨路径：两轨分别等待上传、下载、转写，按角色前缀写入；任一轨成功即返回 ──
        // swap-tracks=true 时交换客户/坐席标签（个别 Asterisk 版本 r/t 方向语义不同时的现场开关）
        String customerLabel = properties.isSwapTracks() ? agentLabel : callerLabel;
        String seatLabel = properties.isSwapTracks() ? callerLabel : agentLabel;
        if (tracks != null
                && (transcribeTrack(uniqueId, tracks.customerRecordId(), customerLabel, apiKey)
                | transcribeTrack(uniqueId, tracks.agentRecordId(), seatLabel, apiKey))) {
            return;
        }
        // ── 混音兑底：与 3.2.7 起的逻辑一致 ──
        transcribeMixed(uniqueId, recordId, talkSeconds, apiKey);
    }

    /**
     * 转写一条分轨并落库；成功返回 true。等待上传最多 60 秒（挂机后 curl 上传存在延迟），
     * 超时/为空/识别失败都返回 false，由调用方兑底走混音。
     */
    private boolean transcribeTrack(String uniqueId, String trackRecordId, String label, String apiKey) {
        if (Fc.isBlank(trackRecordId)) {
            return false;
        }
        try {
            Long fileId = RecordUtil.waitRecordFileId(trackRecordId);
            if (Fc.isNull(fileId)) {
                log.warn("[TransferASR] 分轨未取到文件ID, uniqueId={}, track={}, recordId={}",
                        uniqueId, label, trackRecordId);
                return false;
            }
            byte[] raw = download(fileId);
            if (raw == null || raw.length == 0) {
                log.warn("[TransferASR] 分轨内容为空, uniqueId={}, track={}, fileId={}", uniqueId, label, fileId);
                return false;
            }
            PcmAudio audio = PcmAudio.parse(raw);
            log.info("[TransferASR] 开始分轨转写, uniqueId={}, track={}, fileId={}, 时长={}秒, 采样率={}",
                    uniqueId, label, fileId, audio.durationSeconds(), audio.sampleRate());
            List<String> sentences = transcriber.transcribe(raw, audio.sampleRate(), apiKey);
            if (sentences.isEmpty()) {
                log.warn("[TransferASR] 分轨未识别到有效文本, uniqueId={}, track={}", uniqueId, label);
                return false;
            }
            String prefix = Fc.isBlank(label) ? "" : label + "：";
            for (String sentence : sentences) {
                if (Fc.isBlank(sentence)) {
                    continue;
                }
                processService.saveMessage(uniqueId, prefix + sentence, (byte[]) null, CallMessageTypeEnum.TRANSFER_TALK);
            }
            log.info("[TransferASR] 分轨转写已写入对话记录, uniqueId={}, track={}, 句数={}", uniqueId, label, sentences.size());
            return true;
        } catch (Exception e) {
            log.error("[TransferASR] 分轨转写失败, uniqueId={}, track={}, recordId={}==>>{}",
                    uniqueId, label, trackRecordId, e.getMessage(), e);
            return false;
        }
    }

    /** 混音兑底转写：切片取尾部，无法区分说话人，逐句加「人工段」前缀 */
    private void transcribeMixed(String uniqueId, String recordId, int talkSeconds, String apiKey) {
        if (Fc.isBlank(recordId)) {
            log.warn("[TransferASR] 无主录音, 跳过人工段转写, uniqueId={}", uniqueId);
            return;
        }
        try {
            Long fileId = RecordUtil.waitRecordFileId(recordId);
            if (Fc.isNull(fileId)) {
                log.warn("[TransferASR] 未取到录音文件ID, 跳过人工段转写, recordId={}", recordId);
                return;
            }
            byte[] raw = download(fileId);
            if (raw == null || raw.length == 0) {
                log.warn("[TransferASR] 录音内容为空, 跳过人工段转写, fileId={}", fileId);
                return;
            }

            PcmAudio audio = PcmAudio.parse(raw);
            int total = audio.durationSeconds();
            int wanted = talkSeconds > 0
                    ? talkSeconds + Math.max(0, properties.getTailMarginSeconds())
                    : properties.getFallbackSeconds();
            wanted = Math.min(wanted, Math.max(1, properties.getMaxSeconds()));
            byte[] segment = audio.tail(wanted);
            log.info("[TransferASR] 开始人工段转写(混音兑底), uniqueId={}, fileId={}, 录音={}秒, 切片={}秒, 坐席通话={}秒, 采样率={}",
                    uniqueId, fileId, total, segment.length / (audio.sampleRate() * 2), talkSeconds, audio.sampleRate());

            List<String> sentences = transcriber.transcribe(segment, audio.sampleRate(), apiKey);
            if (sentences.isEmpty()) {
                log.warn("[TransferASR] 人工段未识别到有效文本, uniqueId={}, fileId={}", uniqueId, fileId);
                return;
            }
            for (String sentence : sentences) {
                if (Fc.isBlank(sentence)) {
                    continue;
                }
                processService.saveMessage(uniqueId, "人工段：" + sentence, (byte[]) null, CallMessageTypeEnum.TRANSFER_TALK);
            }
            log.info("[TransferASR] 人工段转写已写入对话记录, uniqueId={}, 句数={}", uniqueId, sentences.size());
        } catch (Exception e) {
            log.error("[TransferASR] 人工段转写失败, uniqueId={}, recordId={}==>>{}", uniqueId, recordId, e.getMessage(), e);
        }
    }

    /** 按文件 ID 下载录音字节（Feign 内网调用，不依赖公网下载地址） */
    private byte[] download(Long fileId) {
        R<FileDTO> response = fileClient.getFileDetail(fileId);
        if (response == null || !response.isStatus() || response.getData() == null) {
            log.warn("[TransferASR] 录音下载失败, fileId={}, response={}", fileId,
                    response == null ? "null" : response.getMessage());
            return null;
        }
        return response.getData().getContent();
    }
}