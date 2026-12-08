package com.qidiangk.smart.aster.dbs.dao.upstream;

import com.qidiangk.smart.aster.dbs.dao.upstream.mapper.CallUpstreamMapper;
import com.qidiangk.smart.aster.dbs.entity.upstream.CallUpstreamDO;
import org.springframework.stereotype.Repository;
import top.jpower.core.dbs.dbs.dao.JpowerServiceImpl;

@Repository
public class CallUpstreamDao extends JpowerServiceImpl<CallUpstreamMapper, CallUpstreamDO> {
}