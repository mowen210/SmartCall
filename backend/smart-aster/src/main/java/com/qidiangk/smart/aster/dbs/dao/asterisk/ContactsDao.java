package com.qidiangk.smart.aster.dbs.dao.asterisk;

import com.mybatisflex.core.query.QueryWrapper;
import org.springframework.stereotype.Repository;
import top.jpower.core.dbs.dbs.dao.JpowerServiceImpl;
import top.jpower.core.dbs.support.Wrappers;
import com.qidiangk.smart.aster.dbs.dao.asterisk.mapper.ContactsMapper;
import com.qidiangk.smart.aster.dbs.entity.asterisk.ContactsDO;

import java.util.List;

@Repository
public class ContactsDao extends JpowerServiceImpl<ContactsMapper, ContactsDO> {

    /**
     * 只读取外线注册状态需要的字段，兼容旧版 ps_contacts 表结构。
     */
    public List<ContactsDO> listStatusByEndpoint(String endpoint) {
        return super.list(Wrappers.getQueryWrapper()
                .select(ContactsDO::getId, ContactsDO::getUri, ContactsDO::getExpirationTime,
                        ContactsDO::getEndpoint)
                .eq(ContactsDO::getEndpoint, endpoint));
    }
}