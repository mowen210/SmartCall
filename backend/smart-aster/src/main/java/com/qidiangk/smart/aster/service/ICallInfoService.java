package com.qidiangk.smart.aster.service;

import com.qidiangk.smart.aster.dbs.entity.asterisk.EndpointsDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallInfoDO;
import top.jpower.core.asterisk.agi.fastagi.support.AgiSupport;
import top.jpower.core.dbs.service.BaseService;

public interface ICallInfoService extends BaseService<CallInfoDO> {

    void saveFile(Long fileId, String recordId);

    /**
     * AGI 接通时创建通话记录（同一 linkedId 幂等）。
     *
     * @param support   AGI 上下文
     * @param endpoint  主叫分机/中继端点
     * @param ivrId     智能体 ID 或路由 ID
     * @param agentCall 是否智能体通话
     * @param recordId  MixMonitor 录音占位 ID，录音上传后由 saveFile 回写为文件 ID
     */
    void start(AgiSupport support, EndpointsDO endpoint, Long ivrId, boolean agentCall, String recordId);

    /**
     * AGI 检测到挂断时补齐通话记录。
     *
     * @param linkedId 通道 linkedId
     */
    void finish(String linkedId);
}
