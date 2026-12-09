package com.qidiangk.smart.aster.realtime.transfer;

/**
 * 人工段双轨录音句柄（转接发起时在来电方通道上启动的一路分轨 MixMonitor）
 * <br/>
 * 单独一条 MixMonitor 以 {@code r()/t()} 选项同时落两个方向：
 * <ul>
 *   <li><b>客户轨</b>（read 方向）：来电方自己说的话，不含坐席/AI 声音；</li>
 *   <li><b>坐席轨</b>（write 方向）：来电方听到的声音，接通后即坐席语音（不含客户说话）。</li>
 * </ul>
 * 录音在整通电话挂机时由 Asterisk 自动收尾，并按 command 参数分别以各自的
 * recordId 调 {@code /record/upload} 上传回写，转写服务按 recordId 等待文件 ID。
 * 主录音（混音）不受影响，仍用于页面回放与降级转写。
 *
 * @param customerRecordId 客户轨录音 recordId（redis 回写键）
 * @param agentRecordId    坐席轨录音 recordId（redis 回写键）
 * @param mixedFile        MixMonitor 主文件路径（混音，转写不使用，上传后删除）
 * @param customerFile     客户轨文件路径
 * @param agentFile        坐席轨文件路径
 * @author mr.g
 */
public record SplitTracks(String customerRecordId,
                          String agentRecordId,
                          String mixedFile,
                          String customerFile,
                          String agentFile) {
}
