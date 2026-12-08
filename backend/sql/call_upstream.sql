SET NAMES utf8mb4;

-- ----------------------------
-- 外线（向上级 SIP 注册为客户端）配置
-- 单租户演示环境固定一条记录，id = 1
-- ----------------------------
CREATE TABLE IF NOT EXISTS `call_upstream` (
  `id` bigint NOT NULL COMMENT '主键',
  `public_ip` varchar(128) DEFAULT NULL COMMENT '公网 IP',
  `enabled` tinyint NOT NULL DEFAULT 0 COMMENT '是否启用外线',
  `account` varchar(80) DEFAULT NULL COMMENT '分机账号/用户',
  `password` varchar(255) DEFAULT NULL COMMENT 'SIP 密码',
  `sip_host` varchar(150) DEFAULT NULL COMMENT '上级 SIP 地址',
  `sip_port` int DEFAULT 5060 COMMENT '上级 SIP 端口',
  `expiry` int DEFAULT 3600 COMMENT '注册有效期（秒）',
  `create_org` bigint DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint DEFAULT 1 COMMENT '创建人',
  `update_user` bigint DEFAULT 1 COMMENT '更新人',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `delete_time` bigint NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='外线 SIP 注册配置';

INSERT INTO `call_upstream`
  (`id`, `public_ip`, `enabled`, `account`, `password`, `sip_host`, `sip_port`, `expiry`)
VALUES
  (1, NULL, 0, NULL, NULL, NULL, 5060, 3600)
ON DUPLICATE KEY UPDATE `id` = VALUES(`id`);