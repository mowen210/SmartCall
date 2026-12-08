-- SmartCall 前端页面数据扩展表
-- 说明：后端启动时会自动执行等价的 CREATE TABLE IF NOT EXISTS / ADD COLUMN；
-- 本文件用于手工部署或 DBA 审核。不会删除或修改已有业务数据。

CREATE TABLE IF NOT EXISTS `call_line` (
  `id` bigint NOT NULL COMMENT '主键',
  `name` varchar(80) NOT NULL COMMENT '线路名称',
  `number` varchar(50) DEFAULT NULL COMMENT '线路号码',
  `host` varchar(150) DEFAULT NULL COMMENT 'SIP 主机',
  `port` int DEFAULT 5060 COMMENT '端口',
  `protocol` varchar(10) DEFAULT 'UDP' COMMENT '传输协议',
  `type` varchar(30) DEFAULT NULL COMMENT '线路类型',
  `channels` int DEFAULT 30 COMMENT '最大通道',
  `used` int DEFAULT 0 COMMENT '已用通道',
  `status` varchar(20) DEFAULT '待注册' COMMENT '状态',
  `register_at` datetime DEFAULT NULL COMMENT '注册时间',
  `create_user` bigint DEFAULT 1,
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_user` bigint DEFAULT 1,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `delete_time` bigint DEFAULT 0,
  `tenant_code` varchar(6) DEFAULT '000000',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='SIP 线路配置';

CREATE TABLE IF NOT EXISTS `call_seat` (
  `id` bigint NOT NULL COMMENT '主键',
  `name` varchar(50) NOT NULL COMMENT '姓名',
  `username` varchar(50) DEFAULT NULL COMMENT '登录账号',
  `extension` varchar(20) DEFAULT NULL COMMENT '分机号',
  `group_name` varchar(50) DEFAULT NULL COMMENT '坐席组',
  `role` varchar(20) DEFAULT '坐席',
  `phone` varchar(30) DEFAULT NULL COMMENT '手机号',
  `status` varchar(20) DEFAULT '离线',
  `login_at` datetime DEFAULT NULL,
  `calls` int DEFAULT 0 COMMENT '今日接听',
  `avg_duration` varchar(20) DEFAULT '00:00',
  `create_user` bigint DEFAULT 1,
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_user` bigint DEFAULT 1,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `delete_time` bigint DEFAULT 0,
  `tenant_code` varchar(6) DEFAULT '000000',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='坐席配置';

CREATE TABLE IF NOT EXISTS `call_seat_group` (
  `id` bigint NOT NULL,
  `name` varchar(50) NOT NULL COMMENT '坐席组名称',
  `leader` varchar(50) DEFAULT NULL,
  `members` int DEFAULT 0,
  `strategy` varchar(30) DEFAULT '轮询',
  `max_wait` int DEFAULT 60,
  `today_calls` int DEFAULT 0,
  `answer_rate` decimal(6,2) DEFAULT 0,
  `status` varchar(20) DEFAULT '启用',
  `create_user` bigint DEFAULT 1,
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_user` bigint DEFAULT 1,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `delete_time` bigint DEFAULT 0,
  `tenant_code` varchar(6) DEFAULT '000000',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='坐席组';

CREATE TABLE IF NOT EXISTS `tb_core_city` (
  `id` bigint NOT NULL,
  `name` varchar(80) NOT NULL,
  `code` varchar(20) NOT NULL,
  `level` varchar(10) DEFAULT '市',
  `parent_id` bigint DEFAULT -1,
  `sort` int DEFAULT 0,
  `status` tinyint DEFAULT 1,
  `create_user` bigint DEFAULT 1,
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_user` bigint DEFAULT 1,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `delete_time` bigint DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_city_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='行政区划';

CREATE TABLE IF NOT EXISTS `call_ai_config` (
  `id` bigint NOT NULL COMMENT '主键',
  `enabled` tinyint NOT NULL DEFAULT 1 COMMENT '是否启用时段策略',
  `queue_group` varchar(64) NOT NULL DEFAULT '售后一组' COMMENT '非AI时段人工坐席组',
  `agent_id` varchar(64) NOT NULL DEFAULT '' COMMENT '默认接听智能体ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='AI接听时段全局配置';

CREATE TABLE IF NOT EXISTS `call_ai_time_range` (
  `id` bigint NOT NULL COMMENT '主键',
  `name` varchar(80) NOT NULL COMMENT '时段名称',
  `start_time` varchar(5) NOT NULL COMMENT '开始 HH:mm',
  `end_time` varchar(5) NOT NULL COMMENT '结束 HH:mm，00:00 表示24点',
  `enabled` tinyint NOT NULL DEFAULT 1 COMMENT '是否启用',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `delete_time` bigint NOT NULL DEFAULT 0,
  `tenant_code` varchar(6) DEFAULT '000000',
  PRIMARY KEY (`id`),
  KEY `idx_ai_range_time` (`start_time`, `end_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='AI接听时间段';

INSERT IGNORE INTO `call_ai_config` (`id`, `enabled`, `queue_group`) VALUES (1, 1, '售后一组');

-- 已存在的 call_ai_config 由后端启动时自动补列：
-- ALTER TABLE `call_ai_config` ADD COLUMN `agent_id` varchar(64) NOT NULL DEFAULT '' COMMENT '默认接听智能体ID';

INSERT IGNORE INTO `call_ai_time_range`
  (`id`, `name`, `start_time`, `end_time`, `enabled`, `delete_time`, `tenant_code`)
VALUES
  (900000000000000101, '夜间 AI 接听', '00:00', '07:00', 1, 0, '000000'),
  (900000000000000102, '晚间 AI 接听', '20:00', '00:00', 1, 0, '000000');

CREATE TABLE IF NOT EXISTS `tb_ui_monitor` (
  `id` bigint NOT NULL,
  `module` varchar(20) NOT NULL,
  `name` varchar(100) NOT NULL,
  `endpoint` varchar(255) DEFAULT NULL,
  `status` varchar(20) DEFAULT '正常',
  `latency` int DEFAULT 0,
  `note` varchar(255) DEFAULT NULL,
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `delete_time` bigint DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='系统监控展示数据';

-- 已有表补充页面需要的可选字段（重复执行前请确认字段不存在）
-- ALTER TABLE `call_model_voice` ADD COLUMN `status` tinyint NOT NULL DEFAULT 1 COMMENT '状态 1启用 0停用';
-- ALTER TABLE `call_info` ADD COLUMN `callback_status` varchar(20) DEFAULT '未回拨' COMMENT '呼损回拨状态';
