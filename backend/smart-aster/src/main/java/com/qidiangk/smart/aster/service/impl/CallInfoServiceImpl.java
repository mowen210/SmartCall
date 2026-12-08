package com.qidiangk.smart.aster.service.impl;

import cn.hutool.core.thread.ThreadUtil;
import com.qidiangk.smart.aster.constants.CallHangStateEnum;
import com.qidiangk.smart.aster.constants.CallOutTypeEnum;
import com.qidiangk.smart.aster.constants.CallStateEnum;
import com.qidiangk.smart.aster.constants.CallTypeEnum;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallInfoDao;
import com.qidiangk.smart.aster.dbs.dao.cdr.CallTransferInfoDao;
import com.qidiangk.smart.aster.dbs.dao.cdr.mapper.CallInfoMapper;
import com.qidiangk.smart.aster.dbs.entity.asterisk.EndpointsDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallInfoDO;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallTransferInfoDO;
import com.qidiangk.smart.aster.service.ICallInfoService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.apache.ibatis.session.SqlSessionFactory;
import org.mybatis.spring.SqlSessionHolder;
import org.redisson.api.RedissonClient;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import top.jpower.core.asterisk.agi.fastagi.support.AgiSupport;
import top.jpower.core.dbs.service.impl.BaseServiceImpl;
import top.jpower.core.dbs.tenant.TenantBroker;
import top.jpower.core.util.utils.Fc;

import java.util.Date;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

import static com.qidiangk.smart.common.constants.CacheNames.RECORD_ID_KEY;

@Slf4j
@Service
@RequiredArgsConstructor
public class CallInfoServiceImpl extends BaseServiceImpl<CallInfoMapper, CallInfoDO> implements ICallInfoService {

    private final CallInfoDao callInfoDao;
    private final CallTransferInfoDao callTransferInfoDao;
    private final RedissonClient redissonClient;
    private final SqlSessionFactory sqlSessionFactory;

    /** 在途通话：linkedId → call_info.id，供 AGI 挂断回调快速定位 */
    private final Map<String, Long> activeCalls = new ConcurrentHashMap<>();

    /** 等待录音关联记录出现的轮询间隔（ms） */
    private static final long FILE_ASSOCIATE_POLL_MS = 250L;
    /** 等待录音关联记录出现的总超时（ms）：转接录音上传与 TRANSFER_RECORD_ID 变量回写存在竞态，此为兜底上限 */
    private static final long FILE_ASSOCIATE_WAIT_MS = 5_000L;

    @Override
    public void start(AgiSupport support, EndpointsDO endpoint, Long ivrId, boolean agentCall, String recordId) {
        if (support == null || endpoint == null || Fc.isBlank(support.getUniqueId())) {
            return;
        }
        String linkedId = support.getUniqueId();
        try {
            TenantBroker.runAs(endpoint.getTenantid(), tenantCode -> {
                CallInfoDO existing = callInfoDao.getByLinkedId(linkedId);
                if (existing != null) {
                    activeCalls.put(linkedId, existing.getId());
                    return;
                }

                Integer rawType = Fc.toInt(support.getCallType(), CallTypeEnum.IN.getValue());
                CallTypeEnum type = CallTypeEnum.valueOf(rawType);
                if (type == null) {
                    type = CallTypeEnum.IN;
                }

                Date now = new Date();
                CallInfoDO call = new CallInfoDO();
                call.setType(type);
                // 呼入号码取主叫号码；呼出号码取被叫号码（getPhone 会优先返回 DNID）
                String phone = type == CallTypeEnum.OUT
                        ? Fc.toStr(support.getPhone())
                        : Fc.toStr(support.request().getCallerIdNumber(), support.getPhone());
                call.setPhone(phone);
                call.setExtension(Fc.toStr(endpoint.getId()));
                call.setIvrId(ivrId);
                call.setIsTransfer(false);
                call.setLinkedId(linkedId);
                call.setChannelLine(Fc.isNotBlank(endpoint.getCallerid()) ? endpoint.getCallerid() : endpoint.getId());
                call.setChannelName(support.getName());
                call.setContext(endpoint.getContext());
                call.setState(CallStateEnum.ANSWER);
                call.setCallTime(now);
                call.setAnswerTime(now);
                call.setFileId(recordId);
                call.setTenantCode(endpoint.getTenantid());
                if (type == CallTypeEnum.OUT && agentCall) {
                    call.setOutType(CallOutTypeEnum.OUT_ROBOT);
                }
                callInfoDao.save(call);
                activeCalls.put(linkedId, call.getId());
            });
        } catch (Exception e) {
            log.warn("创建通话记录失败, linkedId={}, channel={}==>>{}", linkedId, support.getName(), e.getMessage());
        }
    }

    @Override
    public void finish(String linkedId) {
        if (Fc.isBlank(linkedId)) {
            return;
        }
        Long callId = activeCalls.remove(linkedId);
        try {
            TenantBroker.noneAs(() -> {
                CallInfoDO call = Fc.notNull(callId) ? callInfoDao.getById(callId) : callInfoDao.getByLinkedId(linkedId);
                if (call != null && call.getHangupTime() == null) {
                    call.setHangupTime(new Date());
                    call.setState(CallStateEnum.HANG);
                    call.setHangupState(CallHangStateEnum.NORMALLY);
                    call.setHangupCause("NORMAL_CLEARING");
                    call.setHangupUser("user");
                    callInfoDao.updateById(call);
                }
                return null;
            });
        } catch (Exception e) {
            log.warn("更新通话挂断记录失败, linkedId={}==>>{}", linkedId, e.getMessage());
        }
    }

    @Async
    @Override
    @Transactional(propagation = Propagation.NOT_SUPPORTED)
    public void saveFile(Long fileId, String recordId) {
        if (Fc.isNull(fileId)) {
            return;
        }

        redissonClient.getMapCache(RECORD_ID_KEY).put(recordId, fileId, 1, TimeUnit.HOURS);

        long deadline = System.currentTimeMillis() + FILE_ASSOCIATE_WAIT_MS;
        while (true) {
            // 每轮查询前清空一级缓存，确保重新打库读到 varSetEvent 稍后写入的占位记录
            SqlSessionHolder holder = (SqlSessionHolder) TransactionSynchronizationManager.getResource(sqlSessionFactory);
            if (holder != null) {
                holder.getSqlSession().clearCache();
            }

            Boolean associated = TenantBroker.noneAs(() -> {
                CallInfoDO callInfo = callInfoDao.getOneByField(CallInfoDO::getFileId, recordId);
                if (Fc.notNull(callInfo)) {
                    callInfo.setFileId(Fc.toStr(fileId));
                    callInfoDao.updateById(callInfo);
                    return Boolean.TRUE;
                }


                CallTransferInfoDO transfer = callTransferInfoDao.getOneByField(CallTransferInfoDO::getFileId, recordId);
                if (Fc.notNull(transfer)) {
                    transfer.setFileId(Fc.toStr(fileId));
                    callTransferInfoDao.updateById(transfer);
                    return Boolean.TRUE;
                }
                return Boolean.FALSE;
            });
            if (Boolean.TRUE.equals(associated)) {
                return;
            }
            if (System.currentTimeMillis() >= deadline) {
                log.warn("录音回写超时，未找到关联记录==recordId={}, fileId={}", recordId, fileId);
                return;
            }
            ThreadUtil.sleep(FILE_ASSOCIATE_POLL_MS);
        }
    }

}
