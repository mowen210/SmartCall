package com.qidiangk.smart.aster.dbs.dao.cdr;

import com.qidiangk.smart.aster.dbs.dao.cdr.mapper.CallTicketMapper;
import com.qidiangk.smart.aster.dbs.entity.cdr.CallTicketDO;
import org.springframework.stereotype.Repository;
import top.jpower.core.dbs.dbs.dao.JpowerServiceImpl;
import top.jpower.core.dbs.support.Wrappers;

@Repository
public class CallTicketDao extends JpowerServiceImpl<CallTicketMapper, CallTicketDO> {

    public CallTicketDO getByTicketNo(String ticketNo) {
        return super.getOne(Wrappers.getQueryWrapper().eq(CallTicketDO::getTicketNo, ticketNo));
    }

    public CallTicketDO getByCallId(Long callId) {
        return super.getOne(Wrappers.getQueryWrapper().eq(CallTicketDO::getCallId, callId));
    }
}
