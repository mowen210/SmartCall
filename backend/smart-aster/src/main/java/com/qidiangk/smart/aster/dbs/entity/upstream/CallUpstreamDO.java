package com.qidiangk.smart.aster.dbs.entity.upstream;

import com.mybatisflex.annotation.Id;
import com.mybatisflex.annotation.KeyType;
import com.mybatisflex.annotation.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import top.jpower.core.dbs.dbs.entity.base.BaseEntity;

/**
 * 外线（向上级 SIP 注册为客户端）配置。
 *
 * <p>配置本身保存在业务库 call_upstream；应用时再同步到 Asterisk 的 PJSIP
 * realtime 表，避免页面上的“保存”变成假动作。</p>
 */
@Table("call_upstream")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CallUpstreamDO extends BaseEntity {

    @Id(keyType = KeyType.None)
    private Long id;

    /** 公网 IP，用于 PJSIP 的 external_media_address / external_signaling_address */
    private String publicIp;

    /** 是否启用外线 */
    private Boolean enabled;

    /** 分机账号/用户 */
    private String account;

    /** SIP 密码（接口不返回） */
    private String password;

    /** 上级 SIP 地址 */
    private String sipHost;

    /** 上级 SIP 端口 */
    private Integer sipPort;

    /** 注册有效期（秒） */
    private Integer expiry;
}