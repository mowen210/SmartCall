SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------
-- Table structure for call_agent
-- ----------------------------
DROP TABLE IF EXISTS `call_agent`;
CREATE TABLE `call_agent`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `provider` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '厂商 字典：MODEL_PROVIDER',
  `model_id` bigint(0) NOT NULL COMMENT '模型',
  `description` varchar(999) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '描述',
  `voice` varchar(499) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '音色',
  `greeting` varchar(1999) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '开场语 为空则由模型先开口',
  `instructions` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '系统提示词',
  `turn_detection_threshold` double NULL DEFAULT 0.5 COMMENT 'VAD 检测阈值 [-1.0, 1.0] 值越低越灵敏 嘈杂环境建议调高；smart_turn模式下无效',
  `silence_duration_ms` int(0) NULL DEFAULT 800 COMMENT 'VAD 断句静音时长(ms) [200, 6000] 超时触发响应；smart_turn模式下无效',
  `idle_timeout_ms` int(0) NULL DEFAULT NULL COMMENT '静默提示， null代表不提示',
  `idle_hangup_count` int(0) NULL DEFAULT NULL COMMENT '静默提示几次挂机,null代表不挂机',
  `idle_hangup_text` varchar(999) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '静默挂机结束语 为空由模型自动生成',
  `model_params` json NULL COMMENT '模型特异性参数(JSON) Omni:turnDetectionType(server_vad/semantic_vad); Audio:enableSpeechEmotion/maxHistoryTurns/turnDetectionType(server_vad/smart_turn)',
  `status` tinyint(0) NOT NULL DEFAULT 0 COMMENT '状态 （0：未启用 1：启用）',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '智能体对话机器人' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_agent
-- ----------------------------

-- ----------------------------
-- Table structure for call_agent_profile
-- ----------------------------
DROP TABLE IF EXISTS `call_agent_profile`;
CREATE TABLE `call_agent_profile`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `title` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '标题',
  `template` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL COMMENT '用户画像模版',
  `enabled` tinyint(1) NOT NULL DEFAULT 1 COMMENT '是否启用',
  `name` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL DEFAULT NULL COMMENT '姓名占位符',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_ci COMMENT = '用户画像模版' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_agent_profile
-- ----------------------------

-- ----------------------------
-- Table structure for call_agent_skill
-- ----------------------------
DROP TABLE IF EXISTS `call_agent_skill`;
CREATE TABLE `call_agent_skill`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `agent_id` bigint(0) NOT NULL COMMENT '所属智能体ID（call_agent.id）',
  `skill_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '技能名称',
  `skill_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '技能编码；工具型为模型路由键，同一智能体内须唯一且蛇形命名（如 query_order）',
  `description` varchar(999) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '技能描述',
  `skill_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '技能类型 字典：SKILL_TYPE（INTERCEPTOR：拦截/守护型；FUNCTION：工具型）',
  `hook_point` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '钩子挂载点 字典：SKILL_HOOK_POINT（onSessionStart/interceptUserText/beforeTurn/afterTurn/onSessionEnd）；工具型为 NULL',
  `condition_json` json NULL COMMENT '触发条件',
  `action_json` json NULL COMMENT '动作配置',
  `order_no` int(0) NOT NULL DEFAULT 0 COMMENT '链内执行顺序，越小越先执行（拦截器链按此升序）；工具型恒为 0',
  `enabled` tinyint(1) NOT NULL DEFAULT 1 COMMENT '是否启用',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_agent_skill_agent`(`agent_id`, `delete_time`) USING BTREE,
  INDEX `idx_agent_skill_tenant`(`tenant_code`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '智能体技能' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_agent_skill
-- ----------------------------

-- ----------------------------
-- Table structure for call_info
-- ----------------------------
DROP TABLE IF EXISTS `call_info`;
CREATE TABLE `call_info`  (
  `id` bigint(0) NOT NULL COMMENT '呼叫路由ID',
  `phone` varchar(15) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '用户手机号、内部通话的被叫',
  `type` tinyint(1) NULL DEFAULT NULL COMMENT '呼叫类型 （1：呼入 2：呼出 3：内部通话）',
  `out_type` int(0) NULL DEFAULT NULL COMMENT '呼出类型 （10：机器人呼出 21：分机直拨呼出 22：网页拨号呼出）',
  `extension` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '当分机呼出时分机号、内部通话的主叫、呼入转人工时的最后一个坐席',
  `ivr_id` bigint(0) NULL DEFAULT NULL COMMENT '机器人呼出或者呼入到机器人的IVR ID',
  `is_transfer` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否转人工',
  `linked_id` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '线路ID',
  `channel_line` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '中继线路名称',
  `channel_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '中继线路通道名称',
  `context` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '运行的呼叫计划名称',
  `state` int(0) NULL DEFAULT NULL COMMENT '当前状态 0=开始 1=响铃 2=接听 3=通话保持 10=挂断 101=分机响铃（分机网页呼出时） 102=分机接听（分机网页呼出时）',
  `hangup_state` int(0) NULL DEFAULT NULL COMMENT '挂断状态 1000=正常挂断 1001=空号 1002=拒接/关机/占线/未接听 9999=异常挂断',
  `hangup_cause` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '挂断原因',
  `hangup_user` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '主动挂断方 user=用户 robot=机器人  分机挂断存分机号 机器人转人工情况存最后一个挂断的分机号',
  `call_time` datetime(0) NULL DEFAULT NULL COMMENT '拨打时间',
  `ring_time` datetime(0) NULL DEFAULT NULL COMMENT '响铃时间',
  `answer_time` datetime(0) NULL DEFAULT NULL COMMENT '接听时间',
  `hangup_time` datetime(0) NULL DEFAULT NULL COMMENT '挂断时间',
  `file_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '录音文件ID',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '通话记录' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_info
-- ----------------------------

-- ----------------------------
-- Table structure for call_info_detail
-- ----------------------------
DROP TABLE IF EXISTS `call_info_detail`;
CREATE TABLE `call_info_detail`  (
  `id` bigint(0) NOT NULL COMMENT '消息ID',
  `call_id` bigint(0) NOT NULL COMMENT '通话记录ID',
  `transfer_id` bigint(0) NULL DEFAULT NULL COMMENT '转接ID',
  `type` tinyint(1) NOT NULL COMMENT '消息类型 （0：用户消息 1：客服消息 2：转接客服）',
  `file_id` bigint(0) NULL DEFAULT NULL COMMENT '录音文件',
  `message` varchar(1199) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '消息内容',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '通话聊天记录' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_info_detail
-- ----------------------------

-- ----------------------------
-- Table structure for call_info_profile
-- ----------------------------
DROP TABLE IF EXISTS `call_info_profile`;
CREATE TABLE `call_info_profile`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `call_info_id` bigint(0) NOT NULL COMMENT '通话记录ID',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL DEFAULT NULL COMMENT '用户姓名',
  `profile_info` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL COMMENT '用户画像信息',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_ci COMMENT = '用户画像' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_info_profile
-- ----------------------------

-- ----------------------------
-- Table structure for call_model
-- ----------------------------
DROP TABLE IF EXISTS `call_model`;
CREATE TABLE `call_model`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `name` varchar(299) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模型名称',
  `provider` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '厂商 字典：MODEL_PROVIDER',
  `type` tinyint(1) NOT NULL COMMENT '模型类型 字典：MODEL_TYPE',
  `model` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模型名',
  `url` varchar(299) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模型地址',
  `api_key` varchar(299) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模型KEY',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_ci COMMENT = '模型' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_model
-- ----------------------------

-- ----------------------------
-- Table structure for call_model_voice
-- ----------------------------
DROP TABLE IF EXISTS `call_model_voice`;
CREATE TABLE `call_model_voice`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `name` varchar(299) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '音色名称',
  `description` varchar(999) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '音色描述',
  `model_id` bigint(0) NOT NULL COMMENT '模型ID',
  `voice_file` varchar(999) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL DEFAULT NULL COMMENT '音色文件',
  `voice_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '音色ID，传递给模型得值',
  `create_type` tinyint(1) NOT NULL COMMENT '创建类型 字典：VOICE_CREATE_TYPE',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_ci COMMENT = '音色' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_model_voice
-- ----------------------------

-- ----------------------------
-- Table structure for call_transfer_info
-- ----------------------------
DROP TABLE IF EXISTS `call_transfer_info`;
CREATE TABLE `call_transfer_info`  (
  `id` bigint(0) NOT NULL COMMENT '呼叫路由ID',
  `call_info_id` bigint(0) NOT NULL COMMENT '通话记录ID',
  `extension` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '转接分机号',
  `queue` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '队列名称',
  `state` int(0) NULL DEFAULT NULL COMMENT '当前状态 0=开始 1=响铃 2=接听 3=通话保持 10=挂断',
  `hangup_state` int(0) NULL DEFAULT NULL COMMENT '挂断状态 1000=正常挂断 1002=拒接/关机/占线/未接听 9999=异常挂断',
  `hangup_cause` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '挂断原因',
  `hangup_ext` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否分机主动挂断',
  `unique_id` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '转接线路ID',
  `ready_time` datetime(0) NULL DEFAULT NULL COMMENT '准备转接时间',
  `ring_time` datetime(0) NULL DEFAULT NULL COMMENT '响铃时间',
  `answer_time` datetime(0) NULL DEFAULT NULL COMMENT '接听时间',
  `hangup_time` datetime(0) NULL DEFAULT NULL COMMENT '挂断时间',
  `file_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '录音文件ID',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '通话转接记录' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_transfer_info
-- ----------------------------

-- ----------------------------
-- Table structure for call_variable
-- ----------------------------
DROP TABLE IF EXISTS `call_variable`;
CREATE TABLE `call_variable`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `url` varchar(599) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '接口地址',
  `method` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '请求方式 字典：REQUEST_METHODE',
  `headers` json NULL COMMENT '请求头',
  `forms` json NULL COMMENT '请求参数',
  `variable_info` json NULL COMMENT '变量信息',
  `status` tinyint(0) NOT NULL DEFAULT 0 COMMENT '状态 （0：未启用 1：启用）',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '智能体变量' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of call_variable
-- ----------------------------

-- ----------------------------
-- Table structure for ivr_answer_no_interrupt
-- ----------------------------
DROP TABLE IF EXISTS `ivr_answer_no_interrupt`;
CREATE TABLE `ivr_answer_no_interrupt`  (
  `id` bigint(0) NOT NULL COMMENT 'ID',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `word` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '词',
  `precise` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否精确匹配',
  `enabled` tinyint(1) NOT NULL DEFAULT 1 COMMENT '是否启用',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '不进行打断词' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of ivr_answer_no_interrupt
-- ----------------------------

-- ----------------------------
-- Table structure for ivr_call_route
-- ----------------------------
DROP TABLE IF EXISTS `ivr_call_route`;
CREATE TABLE `ivr_call_route`  (
  `id` bigint(0) NOT NULL COMMENT '呼叫路由ID',
  `route_code` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '路由编码',
  `route_name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '路由名称',
  `calling_reg` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '主叫正则',
  `called_reg` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '被叫正则',
  `process` tinyint(0) NOT NULL DEFAULT 1 COMMENT '流程类型 （1：呼入 2：呼出）',
  `priority` int(0) NOT NULL DEFAULT 0 COMMENT '优先级',
  `status` tinyint(0) NOT NULL DEFAULT 1 COMMENT '状态 （0：不启用 1：启用）',
  `type` tinyint(0) NULL DEFAULT NULL COMMENT '配置类型 （1：主流程 2：子流程）',
  `flow` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '流程配置',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '呼叫路由' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of ivr_call_route
-- ----------------------------

-- ----------------------------
-- Table structure for ivr_out_calls
-- ----------------------------
DROP TABLE IF EXISTS `ivr_out_calls`;
CREATE TABLE `ivr_out_calls`  (
  `id` bigint(0) NOT NULL COMMENT '外呼ID',
  `phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '手机号',
  `content` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '播放内容',
  `times` varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '播放时间段 示例：8:00~18:00',
  `start_date` date NULL DEFAULT NULL COMMENT '最早播放日期',
  `end_date` date NULL DEFAULT NULL COMMENT '最晚播放日期',
  `call_time` datetime(0) NULL DEFAULT NULL COMMENT '通知时间',
  `status` tinyint(1) NULL DEFAULT 0 COMMENT '播放状态 1:已播放 0:未播放 2:播放中',
  `play_count` int(0) NULL DEFAULT 0 COMMENT '拨打失败次数，达到3次就不再重复拨打',
  `type` int(0) NULL DEFAULT NULL COMMENT '播放类型 1:工况 2:工单通知',
  `type_id` bigint(0) NULL DEFAULT NULL COMMENT '播放类型ID，当类型=1时存工况ID，当类型为2时是工单ID',
  `customer_id` bigint(0) NULL DEFAULT NULL COMMENT '通知用户ID',
  `customer_no` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '通知用户编号',
  `customer_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '通知用户名称',
  `path` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '录音存储路径',
  `call_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '通话ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint(0) NOT NULL DEFAULT 0 COMMENT '租户编号',
  `route_id` bigint(0) NULL DEFAULT NULL COMMENT '呼出路由ID',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '外呼任务' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for ivr_out_task
-- ----------------------------
DROP TABLE IF EXISTS `ivr_out_task`;
CREATE TABLE `ivr_out_task`  (
  `id` bigint(0) NOT NULL COMMENT '外呼ID',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '外呼名称',
  `priorities` int(0) NOT NULL DEFAULT 1 COMMENT '任务优先级',
  `rest_seconds` int(0) NOT NULL COMMENT '休息时间(秒)',
  `start_way` int(0) NOT NULL DEFAULT 1 COMMENT '启动方式 1:手动启动 2:定时启动',
  `start_date` date NULL DEFAULT NULL COMMENT '开始时间',
  `times` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '拨打时间段；多个时间段逗号分割',
  `weeks` varchar(15) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '循环拨打周几,多个逗号分割',
  `is_weekend` tinyint(1) NOT NULL DEFAULT 0 COMMENT '周六日是否单独设置时间',
  `weekend_times` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '周六日发送时间',
  `robot_num` int(0) NOT NULL DEFAULT 1 COMMENT '机器人数量',
  `agent_route_id` bigint(0) NULL DEFAULT NULL COMMENT '呼出模板ID',
  `line_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '线路ID',
  `is_re_call` tinyint(1) NULL DEFAULT 0 COMMENT '失败是否重新呼叫',
  `re_call_status` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '重新呼叫状态,多个逗号分割',
  `re_call_num` int(0) NULL DEFAULT NULL COMMENT '重新呼叫次数',
  `re_call_minutes` int(0) NULL DEFAULT NULL COMMENT '重新呼叫间隔时间（分钟）',
  `is_duplicates` tinyint(1) NULL DEFAULT 0 COMMENT '是否自动去除重复导入号码',
  `status` tinyint(1) NULL DEFAULT 0 COMMENT '任务状态 0:未开始 1:已开始',
  `create_user` bigint(0) NULL DEFAULT NULL COMMENT '创建者',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NULL DEFAULT NULL COMMENT '更新者',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '是否删除',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT '000000' COMMENT '租户编号',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '外呼任务' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of ivr_out_task
-- ----------------------------

-- ----------------------------
-- Table structure for ivr_out_task_call
-- ----------------------------
DROP TABLE IF EXISTS `ivr_out_task_call`;
CREATE TABLE `ivr_out_task_call`  (
  `id` bigint(0) NOT NULL COMMENT '外呼ID',
  `task_id` bigint(0) NOT NULL COMMENT '任务ID',
  `phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '手机号',
  `params` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '初始参数',
  `call_time` datetime(0) NULL DEFAULT NULL COMMENT '拨打时间',
  `status` tinyint(1) NULL DEFAULT 0 COMMENT '拨打状态 0:未拨打 1:已拨打 2:拨打中',
  `call_result` int(0) NULL DEFAULT NULL COMMENT '拨打结果',
  `count` int(0) NULL DEFAULT 0 COMMENT '拨打次数',
  `linked_id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '通话链路ID',
  `version` int(0) NOT NULL DEFAULT 0 COMMENT '乐观锁',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '外呼电话' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of ivr_out_task_call
-- ----------------------------

-- ----------------------------
-- Table structure for call_ticket
-- ----------------------------
DROP TABLE IF EXISTS `call_ticket`;
CREATE TABLE `call_ticket`  (
  `id` bigint(0) NOT NULL COMMENT '工单ID',
  `ticket_no` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '工单编号',
  `call_id` bigint(0) NULL DEFAULT NULL COMMENT '关联通话ID',
  `phone` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '客户号码',
  `customer_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '客户姓名',
  `title` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '工单标题',
  `type` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '咨询' COMMENT '工单类型',
  `priority` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '普通' COMMENT '优先级',
  `status` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '待处理' COMMENT '处理状态',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '问题描述',
  `assignee` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '未分配' COMMENT '处理人',
  `assignee_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '处理人用户ID',
  `completed_at` datetime(0) NULL DEFAULT NULL COMMENT '完成时间',
  `completion_note` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '处理备注',
  `attachments_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '附件信息JSON',
  `source` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '通话记录' COMMENT '来源',
  `recording` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '录音文件ID',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` int(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '所属租户',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `uk_call_ticket_no` (`ticket_no`) USING BTREE,
  INDEX `idx_call_ticket_call_id` (`call_id`) USING BTREE,
  INDEX `idx_call_ticket_status` (`status`) USING BTREE,
  INDEX `idx_call_ticket_create_time` (`create_time`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '通话工单' ROW_FORMAT = Dynamic;

SET FOREIGN_KEY_CHECKS = 1;
