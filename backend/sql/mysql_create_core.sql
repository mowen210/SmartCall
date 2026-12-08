
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------
-- Table structure for tb_ai_prompt
-- ----------------------------
DROP TABLE IF EXISTS `tb_ai_prompt`;
CREATE TABLE `tb_ai_prompt`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `context_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT 'KEY',
  `content` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '提示词内容',
  `note` varchar(999) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `create_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `tb_ai_prompt_key_uindex`(`context_key`, `delete_time`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '提示词表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_ai_prompt
-- ----------------------------
INSERT INTO `tb_ai_prompt` VALUES (1, 'INTENT_SYSTEM_PROMPT', '你是一个用户意图分类器。你的任务是根据用户问题，分析其意图。请始终严格按照以下JSON格式输出：{\"intent\": <意图名称>, \"confidence\": <置信度数值>}。例如：{\"intent\": \"other\", \"confidence\": 0.85}\'。如果无法生成有效JSON，请返回空对象 {\"intent\": \"other\", \"confidence\": 0.85}', NULL, -1, '2026-05-13 17:33:16', -1, '2026-06-12 15:05:57', 0, NULL);
INSERT INTO `tb_ai_prompt` VALUES (2, 'INTENT_USER_PROMPT', '意图分类：\n{intentions}\n\n{history}\n用户问题：{question}\n\n请根据上述意图分类和用户问题，输出你的判断\n\n回答要求：\n - 用户问题必须完全符合意图说明，否则就归属于其他\n - 请只输出JSON格式，不要输出其他的解释或者文本', NULL, -1, '2026-05-13 17:33:16', -1, '2026-06-12 15:05:57', 0, NULL);
INSERT INTO `tb_ai_prompt` VALUES (3, 'EXTRACT_USER_PROMPT', '原始文本：{text}\n需要提取的信息KEY：\n{keys}\n要求：\n - 每个KEY都必须输出，找不到就设为null\n - 只输出JSON，不要任何其他内容\n - 不要输出一串纯数字', NULL, -1, '2026-05-13 17:33:16', -1, '2026-06-12 15:05:57', 0, NULL);
INSERT INTO `tb_ai_prompt` VALUES (4, 'EXTRACT_SYSTEM_PROMPT', '你是一个严格的信息提取工具。必须严格遵守以下规则：\n1. 根据原始文本提取指定信息\n2. 输出必须是严格的JSON格式：{\"key1\": \"value1\", \"key2\": \"value2\"}\n3. 如果信息不存在，对应的值为null\n4. 绝对不允许输出任何其他文本、解释、思考过程或额外内容\n5. 只输出纯JSON，不要有任何前缀或后缀\n\n示例输出：{\"name\": \"张三\", \"address\": \"天府花园小区\"}', NULL, -1, '2026-05-13 17:33:16', -1, '2026-06-12 15:05:57', 0, NULL);
INSERT INTO `tb_ai_prompt` VALUES (5, 'SENTIMENT_SYSTEM_PROMPT', '你是一个用户情绪表达分类器。你的任务是根据用户话语，分析并感受其情绪。请始终严格按照以下JSON格式输出：{\"emotion\": <情绪名称>, \"confidence\": <置信度数值>}。例如：{\"emotion\": \"neuter\", \"confidence\": 0.85}\'。如果无法生成有效JSON，请返回空对象 {\"emotion\": \"neuter\", \"confidence\": 0.85}', NULL, -1, '2026-05-13 17:33:16', -1, '2026-06-12 15:05:57', 0, NULL);
INSERT INTO `tb_ai_prompt` VALUES (6, 'SENTIMENT_USER_PROMPT', '意图分类：\r\n - front：表示用户的话语是表达的正面的情绪\r\n - negative：表示用户的话语是表达的负面的情绪\r\n - neuter：感受不出用户的任何情绪，或者用户的话语没有表示自己的任何情绪\r\n\r\n用户话语：{message}\r\n\r\n请根据上述情绪分类和用户话语，输出你的判断\r\n\r\n回答要求：\r\n - 用户话语必须完全符合情绪说明，否则就归属于neuter\r\n - 请只输出JSON格式，不要输出其他的解释或者文本', NULL, -1, '2026-05-13 17:33:16', -1, '2026-06-12 15:05:57', 0, NULL);
INSERT INTO `tb_ai_prompt` VALUES (7, 'PROFILE_NAME_SYSTEM_PROMPT', '你是用户画像模板占位符分析器。模板中所有占位符均以 ${xxx} 形式包裹，请从模板中挑选出用于表示“人名/姓名/称呼”（例如客户的名字、先生的姓氏等）的占位符，只输出 JSON：{\"name\":\"${xxx}\"}；若模板中不存在姓名类占位符，输出 {\"name\":\"\"}，不要输出其他内容。', NULL, -1, '2026-09-27 17:52:39', -1, '2026-09-27 17:52:39', 0, NULL);

-- ----------------------------
-- Table structure for tb_core_client
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_client`;
CREATE TABLE `tb_core_client`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '客户端名称',
  `client_code` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '客户端CODE，唯一约束',
  `client_secret` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '客户端密钥',
  `access_token_validity` int(0) NOT NULL DEFAULT 0 COMMENT 'token过期时间，单位秒',
  `refresh_token_validity` int(0) NOT NULL DEFAULT 0 COMMENT '刷新token时间，单位秒，时间应该比token过期时间更长',
  `login_limit` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '登录限制',
  `sort_num` int(0) NULL DEFAULT NULL COMMENT '排序',
  `note` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL,
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `unique_client_code`(`client_code`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '客户端系统表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_client
-- ----------------------------
INSERT INTO `tb_core_client` VALUES (1728752347702018048, '后台管理平台', 'admin', 'SCewmm', 86400, 25000000, 'NONE', 1, NULL, 1, '2021-03-03 22:33:10', 1, '2026-09-13 16:12:25', 0, 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_data_scope
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_data_scope`;
CREATE TABLE `tb_core_data_scope`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `menu_id` bigint(0) NULL DEFAULT NULL COMMENT '菜单主键',
  `scope_code` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '编号',
  `scope_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '数据权限名称',
  `scope_field` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '数据权限字段',
  `scope_class` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '数据权限类名',
  `scope_column` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '*' COMMENT '数据可见字段',
  `scope_type` tinyint(1) NULL DEFAULT NULL COMMENT '数据权限类型 字典：DATA_SCOPE_TYPE',
  `scope_value` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '数据权限值域',
  `all_role` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否所有角色都执行',
  `note` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '数据权限备注',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `uk_scope_code`(`scope_code`) USING BTREE,
  INDEX `menu_id_pk`(`menu_id`) USING BTREE,
  CONSTRAINT `tb_core_data_scope_ibfk_1` FOREIGN KEY (`menu_id`) REFERENCES `tb_core_function` (`id`) ON DELETE SET NULL ON UPDATE RESTRICT
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '数据权限表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_data_scope
-- ----------------------------
INSERT INTO `tb_core_data_scope` VALUES (1728752350004690944, 1728752670466293760, 'FILE_ALL', '文件管理 [全部可见]', '*', 'top.jpower.dbs.dao.mapper.selectPage', '-', 1, '', 0, NULL, 1, '2021-03-03 22:33:17', 1, '2023-11-26 12:29:34', 1728752845331021824, 0);
INSERT INTO `tb_core_data_scope` VALUES (1728752351065849856, 1728752670466293760, 'FILE_ORG', '文件管理 [所在机构可见]', '*', 'top.jpower.dbs.dao.mapper.selectPage', 'create_org', 3, 'create_org = {orgId}', 0, NULL, 1, '2021-03-03 22:33:17', 1, '2023-11-26 12:29:34', 1728752845331021824, 0);
INSERT INTO `tb_core_data_scope` VALUES (1728752352655491072, 1728752670466293760, 'FILE_ORG_CHILD', '文件管理 [所在机构可见及子级可见]', '*', 'top.jpower.dbs.dao.mapper.selectPage', 'create_org', 4, 'create_org in {orgId}', 0, NULL, 1, '2021-03-03 22:33:17', 1, '2023-11-26 12:29:34', 1728752845331021824, 0);
INSERT INTO `tb_core_data_scope` VALUES (1728752354085748736, 1728752670466293760, 'FILE_USER', '文件管理 [本人可见]', '*', 'top.jpower.dbs.dao.mapper.selectPage', 'create_user', 2, 'create_user = {userId}', 0, NULL, 1, '2021-03-03 22:33:17', 1, '2023-11-26 12:29:34', 1728752845331021824, 0);
INSERT INTO `tb_core_data_scope` VALUES (1728752355893493760, 1728752697632800768, 'ORG_CHILD', '部门管理 [所在机构可见及子级可见]', NULL, 'top.jpower.dbs.dao.org.mapper.TbCoreOrgMapper.listLazyByParent', 'create_org', 4, 'create_org in {orgId}', 0, NULL, 1, '2022-09-15 16:36:12', 1, '2026-04-15 01:03:36', 1728752845331021824, 0);

-- ----------------------------
-- Table structure for tb_core_dict
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_dict`;
CREATE TABLE `tb_core_dict`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `dict_type_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '字典类型代码',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '字典代码',
  `name` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '字典名称',
  `is_stop` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否停用',
  `parent_id` bigint(0) NULL DEFAULT -1 COMMENT '上级ID',
  `locale` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'zh' COMMENT '语言 zh en',
  `note` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '备注',
  `sort_num` int(0) NULL DEFAULT 0 COMMENT '排序',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `dict_level` int(0) NULL DEFAULT NULL COMMENT '树形字典结构的级别',
  `pcode` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '-1' COMMENT '上级代码',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT '000000' COMMENT '租户编码',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '字典表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_dict
-- ----------------------------
INSERT INTO `tb_core_dict` VALUES (95631450064000159, 'OSS_CATEGORY', 'aws', '亚马逊S3', 0, -1, 'zh-CN', NULL, 3, 1, '2026-04-13 09:18:30', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99305926147000190, 'CALL_TYPE', '1', '呼入', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-25 21:59:46', 1, '2026-05-25 21:59:46', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99305934704000139, 'CALL_TYPE', '2', '呼出', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-25 21:59:54', 1, '2026-05-25 21:59:54', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99305942063000171, 'CALL_TYPE', '3', '内部通话', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-25 22:00:02', 1, '2026-05-25 22:00:02', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390768663000133, 'CALL_STATE', '0', '拨号中', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-26 21:33:48', 1, '2026-05-29 12:06:41', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390777884000125, 'CALL_STATE', '1', '响铃', 0, -1, 'zh-CN', NULL, 1, 1, '2026-05-26 21:33:57', 1, '2026-05-26 21:33:57', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390789395000156, 'CALL_STATE', '2', '接听', 0, -1, 'zh-CN', NULL, 2, 1, '2026-05-26 21:34:09', 1, '2026-05-26 21:34:09', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390801601000104, 'CALL_STATE', '3', '通话保持', 0, -1, 'zh-CN', NULL, 3, 1, '2026-05-26 21:34:21', 1, '2026-05-26 21:34:21', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390812897000153, 'CALL_STATE', '10', '挂断', 0, -1, 'zh-CN', NULL, 10, 1, '2026-05-26 21:34:32', 1, '2026-05-26 21:34:32', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390822904000105, 'CALL_STATE', '101', '分机响铃', 0, -1, 'zh-CN', NULL, 101, 1, '2026-05-26 21:34:42', 1, '2026-05-26 21:34:42', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390832071000166, 'CALL_STATE', '102', '分机接听', 0, -1, 'zh-CN', NULL, 102, 1, '2026-05-26 21:34:52', 1, '2026-05-26 21:34:52', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390843629000179, 'CALL_STATE', '1000', '正常挂断', 0, -1, 'zh-CN', NULL, 1000, 1, '2026-05-26 21:35:03', 1, '2026-05-26 21:35:03', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390854981000152, 'CALL_STATE', '1001', '空号', 0, -1, 'zh-CN', NULL, 1001, 1, '2026-05-26 21:35:15', 1, '2026-05-26 21:35:15', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390868154000117, 'CALL_STATE', '1002', '拒接/关机/未接听', 0, -1, 'zh-CN', NULL, 1002, 1, '2026-05-26 21:35:28', 1, '2026-05-26 21:35:28', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390877155000148, 'CALL_STATE', '1017', '忙', 0, -1, 'zh-CN', NULL, 1017, 1, '2026-05-26 21:35:37', 1, '2026-05-26 21:35:37', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390886353000136, 'CALL_STATE', '1018', '未应答', 0, -1, 'zh-CN', NULL, 1018, 1, '2026-05-26 21:35:46', 1, '2026-05-26 21:35:46', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390895684000100, 'CALL_STATE', '1021', '拒接', 0, -1, 'zh-CN', NULL, 1021, 1, '2026-05-26 21:35:55', 1, '2026-05-26 21:35:55', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390905311000177, 'CALL_STATE', '9998', '坐席已满', 0, -1, 'zh-CN', NULL, 9998, 1, '2026-05-26 21:36:05', 1, '2026-05-26 21:36:05', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99390914723000121, 'CALL_STATE', '9999', '异常挂断', 0, -1, 'zh-CN', NULL, 9999, 1, '2026-05-26 21:36:14', 1, '2026-05-26 21:36:14', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714222563000167, 'ATTEND_STRATEGY', 'ringall', '同时振铃所有空闲坐席', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-30 15:24:42', 1, '2026-05-30 15:24:42', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714238894000143, 'ATTEND_STRATEGY', 'leastrecent', '振铃最近一次接起呼叫时间最早的坐席', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-30 15:24:58', 1, '2026-05-30 15:24:58', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714254611000159, 'ATTEND_STRATEGY', 'fewestcalls', '振铃接起呼叫总数最少的坐席', 0, -1, 'zh-CN', NULL, 2, 1, '2026-05-30 15:25:14', 1, '2026-05-30 15:25:57', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714269353000146, 'ATTEND_STRATEGY', 'random', '随机振铃一个空闲坐席', 0, -1, 'zh-CN', NULL, 4, 1, '2026-05-30 15:25:28', 1, '2026-05-30 15:25:28', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714290509000112, 'ATTEND_STRATEGY', 'rrmemory', '轮询', 0, -1, 'zh-CN', NULL, 4, 1, '2026-05-30 15:25:50', 1, '2026-05-30 15:25:50', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714312903000107, 'ATTEND_STRATEGY', 'linear', '线性排序', 0, -1, 'zh-CN', NULL, 6, 1, '2026-05-30 15:26:12', 1, '2026-05-30 15:26:12', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714329950000111, 'ATTEND_STRATEGY', 'wrandom', '加权随机', 0, -1, 'zh-CN', NULL, 7, 1, '2026-05-30 15:26:29', 1, '2026-05-30 15:26:29', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99714343096000181, 'ATTEND_STRATEGY', 'rrordered', '按坐席顺序轮询', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-30 15:26:42', 1, '2026-05-30 15:26:42', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99805627461000127, 'TASK_START_WAY', '1', '手动启动', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-31 16:48:07', 1, '2026-05-31 16:48:07', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99805663161000187, 'TASK_START_WAY', '2', '定时启动', 0, -1, 'zh-CN', NULL, 1, 1, '2026-05-31 16:48:43', 1, '2026-05-31 16:48:43', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99805707398000135, 'TASK_STATUS', '0', '未开启', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-31 16:49:27', 1, '2026-05-31 16:49:27', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99805715169000107, 'TASK_STATUS', '1', '开启', 0, -1, 'zh-CN', NULL, 1, 1, '2026-05-31 16:49:35', 1, '2026-05-31 16:49:35', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99805752839000160, 'TASK_STATUS', '2', '结束', 0, -1, 'zh-CN', NULL, 2, 1, '2026-05-31 16:50:12', 1, '2026-05-31 16:50:12', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99810309769000155, 'OUT_CALLS_STATUS', '0', '未拨打', 0, -1, 'zh-CN', NULL, 0, 1, '2026-05-31 18:06:09', 1, '2026-05-31 18:06:09', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99810316999000101, 'OUT_CALLS_STATUS', '1', '已拨打', 0, -1, 'zh-CN', NULL, 1, 1, '2026-05-31 18:06:17', 1, '2026-05-31 18:06:17', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99810324894000155, 'OUT_CALLS_STATUS', '2', '拨打中', 0, -1, 'zh-CN', NULL, 2, 1, '2026-05-31 18:06:25', 1, '2026-05-31 18:06:25', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99810426131000105, 'CALL_STATE', '9990', '线路不存在', 0, -1, 'zh-CN', NULL, 9990, 1, '2026-05-31 18:08:06', 1, '2026-05-31 18:08:06', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99810441155000117, 'CALL_STATE', '-1000', '空标识', 0, -1, 'zh-CN', NULL, -1000, 1, '2026-05-31 18:08:21', 1, '2026-05-31 18:08:21', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99905587920000118, 'CALL_ROUTE_PROCESS', '1', '呼入', 0, -1, 'zh-CN', NULL, 0, 1, '2026-06-01 20:34:08', 1, '2026-06-01 20:34:08', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99905597693000148, 'CALL_ROUTE_PROCESS', '2', '呼出', 0, -1, 'zh-CN', NULL, 2, 1, '2026-06-01 20:34:17', 1, '2026-06-01 20:34:17', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99905638679000125, 'CALL_ROUTE_TYPE', '1', '主流程', 0, -1, 'zh-CN', NULL, 1, 1, '2026-06-01 20:34:58', 1, '2026-06-01 20:34:58', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (99905647210000120, 'CALL_ROUTE_TYPE', '2', '子流程', 0, -1, 'zh-CN', NULL, 2, 1, '2026-06-01 20:35:07', 1, '2026-06-01 20:35:07', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (101337099494000165, 'ASR_TTS', 'ali', '阿里云服务', 0, -1, 'zh-CN', NULL, 0, 1, '2026-06-18 10:12:40', 1, '2026-06-18 10:28:42', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (101338082997000108, 'ASR_TTS', 'dianxin', '电信服务', 0, -1, 'zh-CN', NULL, 1, 1, '2026-06-18 10:29:03', 1, '2026-06-18 10:29:03', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (101708568210000130, 'ASR_TTS', 'dashscope', '百炼平台', 0, -1, 'zh-CN', NULL, 3, 1, '2026-06-22 17:23:48', 1, '2026-06-23 16:53:20', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (102240480974000158, 'SYSTEM_MODEL', 'deepseek', 'DeepSeek', 1, -1, 'zh-CN', NULL, 0, 1, '2026-06-28 21:09:02', 1, '2026-06-28 21:10:34', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (102240497394000100, 'SYSTEM_MODEL', 'dashscope', '通义千问', 0, -1, 'zh-CN', NULL, 1, 1, '2026-06-28 21:09:19', 1, '2026-06-28 21:09:19', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (102240512303000132, 'SYSTEM_MODEL', 'openai', 'OpenAI', 1, -1, 'zh-CN', NULL, 2, 1, '2026-06-28 21:09:33', 1, '2026-06-28 21:10:35', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (102240526835000138, 'SYSTEM_MODEL', 'azure-openai', 'Azure OpenAI', 1, -1, 'zh-CN', NULL, 4, 1, '2026-06-28 21:09:48', 1, '2026-06-28 21:10:36', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (102240540565000100, 'SYSTEM_MODEL', 'ollama', 'Ollama', 1, -1, 'zh-CN', NULL, 5, 1, '2026-06-28 21:10:02', 1, '2026-06-28 21:10:37', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (102240558457000144, 'SYSTEM_MODEL', 'zhipu', '智谱AI', 1, -1, 'zh-CN', NULL, 6, 1, '2026-06-28 21:10:20', 1, '2026-06-28 21:10:37', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (106972351313000193, 'MODEL_PROVIDER', 'dashscope', '阿里云百炼', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-22 15:33:31', 1, '2026-08-22 15:33:31', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107258236627000108, 'REQUEST_METHODE', 'GET', 'GET', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-25 22:58:16', 1, '2026-08-25 22:58:16', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107258243178000193, 'REQUEST_METHODE', 'POST', 'POST', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-25 22:58:23', 1, '2026-08-25 22:58:30', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107258259152000170, 'REQUEST_METHODE', 'PUT', 'PUT', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-25 22:58:39', 1, '2026-08-25 22:58:39', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107258266876000192, 'REQUEST_METHODE', 'DELETE', 'DELETE', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-25 22:58:46', 1, '2026-08-25 22:58:46', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107262195476000197, 'VARIABLE_TYPE', 'string', '文本', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-26 00:04:15', 1, '2026-08-26 00:04:15', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107262204376000141, 'VARIABLE_TYPE', 'number', '数字', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-26 00:04:24', 1, '2026-08-26 00:04:24', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107262214371000124, 'VARIABLE_TYPE', 'date', '日期', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-26 00:04:34', 1, '2026-08-26 00:04:34', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (107262229753000102, 'VARIABLE_TYPE', 'datetime', '日期时间', 0, -1, 'zh-CN', NULL, 0, 1, '2026-08-26 00:04:49', 1, '2026-08-26 00:04:49', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110091527081000144, 'DASHSCOPE_REALTIME', 'qwen3.8-omni-flash-realtime', 'qwen3.8-omni-flash-realtime', 0, -1, 'zh-CN', NULL, 0, 1, '2026-09-27 17:59:47', 1, '2026-09-27 17:59:47', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110091536831000187, 'DASHSCOPE_REALTIME', 'qwen-audio-3.1-realtime-plus', 'qwen-audio-3.1-realtime-plus', 0, -1, 'zh-CN', NULL, 1, 1, '2026-09-27 17:59:56', 1, '2026-09-27 17:59:56', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110091545201000126, 'DASHSCOPE_REALTIME', 'qwen3.5-omni-plus-realtime', 'qwen3.5-omni-plus-realtime', 0, -1, 'zh-CN', NULL, 2, 1, '2026-09-27 18:00:05', 1, '2026-09-27 18:00:05', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110091555161000117, 'DASHSCOPE_REALTIME', 'qwen3.5-omni-flash-realtime', 'qwen3.5-omni-flash-realtime', 0, -1, 'zh-CN', NULL, 3, 1, '2026-09-27 18:00:15', 1, '2026-09-27 18:00:15', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110091566361000108, 'DASHSCOPE_REALTIME', 'qwen-audio-3.0-realtime-plus', 'qwen-audio-3.0-realtime-plus', 0, -1, 'zh-CN', NULL, 4, 1, '2026-09-27 18:00:26', 1, '2026-09-27 18:00:26', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110091575767000172, 'DASHSCOPE_REALTIME', 'qwen-audio-3.0-realtime-flash', 'qwen-audio-3.0-realtime-flash', 0, -1, 'zh-CN', NULL, 5, 1, '2026-09-27 18:00:35', 1, '2026-09-27 18:00:35', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110717918468000148, 'MODEL_TYPE', '4', '多模态模型', 0, -1, 'zh-CN', NULL, 4, 1, '2026-10-04 23:59:38', 1, '2026-10-04 23:59:38', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110717942272000132, 'VOICE_CREATE_TYPE', '0', '模型内置', 0, -1, 'zh-CN', NULL, 0, 1, '2026-10-05 00:00:02', 1, '2026-10-05 00:00:02', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110717955889000131, 'VOICE_CREATE_TYPE', '1', '音色克隆', 0, -1, 'zh-CN', NULL, 1, 1, '2026-10-05 00:00:15', 1, '2026-10-05 00:00:15', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (110717964776000146, 'VOICE_CREATE_TYPE', '2', '音色设计', 0, -1, 'zh-CN', NULL, 2, 1, '2026-10-05 00:00:24', 1, '2026-10-05 00:00:24', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (1728752359534149632, 'DATA_SCOPE_TYPE', '1', '全部可见', 0, -1, 'zh-CN', '', 0, 1, '2021-03-03 22:33:23', 1, '2026-04-15 00:52:25', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752361606135808, 'BUSINESS_TYPE', 'REVIEW', '审核', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:37', 1, '2026-04-15 19:45:36', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752362671489024, 'BUSINESS_TYPE', 'CLEAN', '清空数据', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:37', 1, '2026-04-15 19:45:42', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752363954946048, 'OPERATE_STATUS', '0', '正常', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:37', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752365154516992, 'OPERATE_STATUS', '1', '异常', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:37', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752367213920256, 'PARAM_TYPE', 'header', 'header', 0, -1, 'zh-CN', '', 0, 1, '2021-04-27 17:15:36', 1, '2026-04-15 19:45:12', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752368367353856, 'BUSINESS_TYPE', 'OTHER', '其它', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:35', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752369399152640, 'BUSINESS_TYPE', 'INSERT', '新增', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:35', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752370430951424, 'BUSINESS_TYPE', 'GENCODE', '生成代码', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:37', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752371462750208, 'BUSINESS_TYPE', 'EXPORT', '导出', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:36', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752372268056576, 'BUSINESS_TYPE', 'UPDATE', '修改', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:36', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752373165637632, 'BUSINESS_TYPE', 'FORCE', '强退', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:36', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752374285516800, 'BUSINESS_TYPE', 'GRANT', '授权', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:36', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752375678025728, 'BUSINESS_TYPE', 'DELETE', '删除', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:36', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752376512692224, 'BUSINESS_TYPE', 'IMPORT', '导入', 0, -1, 'zh-CN', '', 0, 1, '2022-05-10 23:30:36', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752377347358720, 'FILE_STORAGE_TYPE', 'SERVER', '服务器', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-05 16:58:37', 1728753047802658816, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752378412711936, 'FILE_STORAGE_TYPE', 'DATABASE', '数据库', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-05 16:58:37', 1728753047802658816, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752379759083520, 'FILE_STORAGE_TYPE', 'FASTDFS', 'fastdfs', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-05 16:58:37', 1728753047802658816, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752381273227264, 'FUNCTION_TYPE', '0', '按钮', 0, -1, 'zh-CN', NULL, 0, 1, '2022-11-16 01:09:30', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752382518935552, 'DKFS', '_blank', '新窗口', 0, -1, 'zh-CN', '', 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752383928221696, 'FUNCTION_TYPE', '2', '接口', 0, -1, 'zh-CN', NULL, 0, 1, '2022-11-16 01:10:45', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752386109259776, 'PARAM_TYPE', 'path', 'path', 0, -1, 'zh-CN', '', 1, 1, '2021-04-27 17:15:46', 1, '2026-04-15 19:45:16', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752388613259264, 'CITY_TYPE', '1', '首都', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752390035128320, 'CITY_TYPE', '2', '直辖市', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752391054344192, 'CITY_TYPE', '3', '地级市', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752392375549952, 'CITY_TYPE', '4', '县级市', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752393524789248, 'CITY_TYPE', '9', '其他', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752394611113984, 'CITY_LEVEL', '1', '省份/直辖市', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752395642912768, 'CITY_LEVEL', '2', '地市', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752397605847040, 'CITY_LEVEL', '3', '区县', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752398818000896, 'CITY_LEVEL', '4', '乡镇/街道', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752400088875008, 'CITY_LEVEL', '5', '村委', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752401393303552, 'YYZL', 'zh-CN', '中文', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 00:53:36', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752402227970048, 'YYZL', 'en-US', '英文', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 00:54:21', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752403163299840, 'YN', 'Y', '是', 0, -1, 'zh-CN', NULL, 2, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752404169932800, 'YN', 'N', '否', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752405449195520, 'YN01', '1', '是', 0, -1, 'zh-CN', NULL, 2, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752406673932288, 'YN01', '0', '否', 0, -1, 'zh-CN', 'null', 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752408087412736, 'ID_TYPE', '1', '身份证', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752409748357120, 'ID_TYPE', '2', '中国护照', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752410780155904, 'ID_TYPE', '3', '台胞证', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752411921006592, 'ID_TYPE', '4', '外国护照', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752412873113600, 'ID_TYPE', '5', '外国人永居证', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752414110433280, 'USER_TYPE', '0', '系统用户', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752415213535232, 'USER_TYPE', '1', '普通用户', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752416358580224, 'USER_TYPE', '2', '单位用户', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752417642037248, 'USER_TYPE', '3', '会员', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752418686418944, 'USER_TYPE', '9', '匿名用户', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752419932127232, 'USER_TYPE', '4', '客服用户', 1, -1, 'zh-CN', NULL, 0, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752421093949440, 'XBIE', 'FEMALE', '女', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752422054445056, 'XBIE', 'MAN', '男', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752422054445057, 'XBIE', 'UNKNOWN', '未知', 0, -1, 'zh-CN', NULL, 1, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752423056883712, 'POST_TYPE', '1', '领导', 0, -1, 'zh-CN', NULL, 0, 1, '2022-09-17 15:37:34', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752424206123008, 'DKFS', '_self', '默认', 0, -1, 'zh-CN', '', 0, 1, '2021-03-03 22:33:23', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752425456025600, 'LOGIN_LIMIT', 'NONE', '不限制', 0, -1, 'zh-CN', NULL, 0, 1, '2022-11-11 19:06:03', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752427075026944, 'FUNCTION_TYPE', '1', '菜单', 0, -1, 'zh-CN', NULL, 0, 1, '2022-11-16 01:10:17', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752428148768768, 'LOGIN_LIMIT', 'ONE', '单模式', 0, -1, 'zh-CN', NULL, 0, 1, '2022-11-11 19:06:14', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752429260259328, 'LOGIN_LIMIT', 'SQUEEZE', '挤掉模式', 0, -1, 'zh-CN', NULL, 0, 1, '2022-11-11 19:06:44', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752431168667648, 'DATA_SCOPE_TYPE', '2', '本人可见', 0, -1, 'zh-CN', '', 0, 1, '2021-03-03 22:33:23', 1, '2026-04-15 00:52:29', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752432041082880, 'DATA_SCOPE_TYPE', '4', '所在机构及子级可见', 0, -1, 'zh-CN', '', 0, 1, '2021-03-03 22:33:23', 1, '2026-04-15 00:52:19', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752433186127872, 'DATA_SCOPE_TYPE', '5', '自定义', 0, -1, 'zh-CN', '', 0, 1, '2021-03-03 22:33:23', 1, '2026-04-15 00:54:32', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752434746408960, 'DATA_SCOPE_TYPE', '3', '所在机构可见', 0, -1, 'zh-CN', '', 0, 1, '2021-03-03 22:33:23', 1, '2026-04-15 00:54:36', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752435941785600, 'PARAM_TYPE', 'body', 'body', 0, -1, 'zh-CN', '', 3, 1, '2021-04-27 17:15:58', 1, '2026-04-15 19:45:21', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752436977778688, 'POST_TYPE', '2', '普工', 0, -1, 'zh-CN', NULL, 0, 1, '2022-09-17 15:37:49', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752438118629376, 'POST_TYPE', '3', '技工', 0, -1, 'zh-CN', NULL, 0, 1, '2022-09-17 15:38:00', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1728752439150428160, 'PARAM_TYPE', 'query', 'query', 0, -1, 'zh-CN', '', 4, 1, '2021-04-27 17:16:08', 1, '2026-04-15 19:45:26', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1730156093074857986, 'ORG_TYPE', '1', '公司', 0, -1, 'zh-CN', NULL, 0, 1, '2023-11-30 17:25:32', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (1730156115350806530, 'ORG_TYPE', '2', '部门', 0, -1, 'zh-CN', NULL, 0, 1, '2023-11-30 17:25:37', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (1730156145692401665, 'ORG_TYPE', '3', '小组', 0, -1, 'zh-CN', NULL, 0, 1, '2023-11-30 17:25:45', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', NULL);
INSERT INTO `tb_core_dict` VALUES (1764851365206581250, 'SMS_CATEGORY', 'ali', '阿里', 0, -1, 'zh-CN', NULL, 0, 1, '2024-03-05 11:12:09', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1782694643767443457, 'OSS_CATEGORY', 'ali', '阿里云', 0, -1, 'zh-CN', NULL, 0, 1, '2024-04-23 16:54:59', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);
INSERT INTO `tb_core_dict` VALUES (1782694777007898626, 'OSS_CATEGORY', 'qiniu', '七牛云', 0, -1, 'zh-CN', NULL, 1, 1, '2024-04-23 16:55:30', 1, '2026-04-15 19:47:18', 0, NULL, '-1', '000000', 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_dict_type
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_dict_type`;
CREATE TABLE `tb_core_dict_type`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `dict_type_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '字典类型代码',
  `dict_type_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '字典类型名称',
  `note` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '描述',
  `del_enabled` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否允许删除',
  `sort_num` int(0) NULL DEFAULT 0 COMMENT '排序',
  `parent_id` bigint(0) NULL DEFAULT -1 COMMENT '父字典类型ID',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `is_tree` tinyint(1) NULL DEFAULT NULL COMMENT '是否树形结构 字典YN01',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `core_dict_type`(`dict_type_code`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '字典类型表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_dict_type
-- ----------------------------
INSERT INTO `tb_core_dict_type` VALUES (99305829311000168, 'CALL', '呼叫中心', NULL, 1, 0, 1728752456913305600, 1, '2026-05-25 21:58:09', 1, '2026-05-25 21:58:09', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99305907790000180, 'CALL_TYPE', '呼叫类型', NULL, 1, 12, 99305829311000168, 1, '2026-05-25 21:59:27', 1, '2026-10-04 23:58:30', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99390745823000144, 'CALL_STATE', '呼叫状态', NULL, 1, 1, 99305829311000168, 1, '2026-05-26 21:33:25', 1, '2026-05-26 21:33:25', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99714199882000151, 'ATTEND_STRATEGY', '坐席分配策略', NULL, 1, 3, 99305829311000168, 1, '2026-05-30 15:24:19', 1, '2026-05-30 15:24:19', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99805608933000145, 'TASK_START_WAY', '启动方式', NULL, 1, 4, 99305829311000168, 1, '2026-05-31 16:47:49', 1, '2026-05-31 16:47:49', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99805693477000119, 'TASK_STATUS', '任务状态', NULL, 1, 5, 99305829311000168, 1, '2026-05-31 16:49:13', 1, '2026-05-31 16:49:13', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99810296749000135, 'OUT_CALLS_STATUS', '外呼拨打状态', NULL, 1, 6, 99305829311000168, 1, '2026-05-31 18:05:56', 1, '2026-05-31 18:05:56', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99905542043000123, 'CALL_ROUTE_PROCESS', '呼叫流程类型', NULL, 1, 7, 99305829311000168, 1, '2026-06-01 20:33:22', 1, '2026-06-01 20:33:22', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (99905577862000105, 'CALL_ROUTE_TYPE', '呼叫流程配置类型', NULL, 1, 8, 99305829311000168, 1, '2026-06-01 20:33:58', 1, '2026-06-01 20:33:58', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (101336973679000107, 'ASR_TTS', '语音模型', NULL, 1, 10, 99305829311000168, 1, '2026-06-18 10:10:34', 1, '2026-06-18 10:28:36', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (102240443808000164, 'SYSTEM_MODEL', '模型', NULL, 1, 10, 99305829311000168, 1, '2026-06-28 21:08:25', 1, '2026-06-28 21:08:25', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (106972317476000183, 'MODEL_PROVIDER', '模型厂商', NULL, 1, 11, 99305829311000168, 1, '2026-08-22 15:32:57', 1, '2026-08-22 15:32:57', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (107258139406000118, 'REQUEST_METHODE', '请求类型', NULL, 1, 0, 1728752456913305600, 1, '2026-08-25 22:56:39', 1, '2026-08-25 22:56:39', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (107262165557000136, 'VARIABLE_TYPE', '变量类型', NULL, 1, 2, 1728752456913305600, 1, '2026-08-26 00:03:45', 1, '2026-08-26 00:03:45', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (110091513787000141, 'DASHSCOPE_REALTIME', '千问双工模型', NULL, 1, 11, 99305829311000168, 1, '2026-09-27 17:59:33', 1, '2026-09-27 17:59:33', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (110717839414000110, 'MODEL_TYPE', '模型类型', NULL, 1, 12, 99305829311000168, 1, '2026-10-04 23:58:19', 1, '2026-10-04 23:58:19', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (110717874692000152, 'VOICE_CREATE_TYPE', '音色创建类型', NULL, 1, 13, 99305829311000168, 1, '2026-10-04 23:58:54', 1, '2026-10-04 23:58:54', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (1728752440236752896, 'BUSINESS_TYPE', '操作日志业务类型', NULL, 0, 2, 1728752454979731456, 1, '2022-05-10 23:30:28', 1, '2026-04-11 15:09:59', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752441574735872, 'CITY_LEVEL', '行政区级别', NULL, 0, 1, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752442744946688, 'CITY_TYPE', '城市类型', NULL, 0, 1, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752443864825856, 'DATA_SCOPE_TYPE', '数据权限类型', NULL, 0, 0, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752444816932864, 'DKFS', '页面打开方式', NULL, 0, 3, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752445886480384, 'FILE_STORAGE_TYPE', '文件存储类型', NULL, 0, 1, 1728752458242899968, 1, '2021-03-03 22:33:28', 1728753047802658816, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752447639699456, 'FUNCTION_TYPE', '功能类型', NULL, 0, 10, 1728752458242899968, 1, '2022-11-16 01:07:58', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752448738607104, 'ID_TYPE', '证件类型', NULL, 0, 4, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752450022064128, 'LOGIN_LIMIT', '登录限制', NULL, 0, 10, 1728752458242899968, 1, '2022-11-11 19:05:48', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752451401990144, 'OPERATE_STATUS', '操作结果状态', NULL, 0, 3, 1728752454979731456, 1, '2022-05-10 23:30:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752452387651584, 'PARAM_TYPE', '参数类型', '', 1, 1, 1728752454979731456, 1, '2021-04-27 17:15:15', 1, '2026-04-11 14:57:35', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752453624971264, 'POST_TYPE', '岗位类型', NULL, 1, 10, 1728752458242899968, 1, '2022-09-17 15:37:08', 1, '2026-04-11 14:57:35', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752454979731456, 'RESTFUL_MONITOR', '基础-日志监控字典', '', 1, 1, -1, 1, '2021-04-27 17:14:46', 1, '2026-04-11 14:57:35', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752456913305600, 'TOP_BUSINESS_ZDIAN', '业务-基础字典', '', 1, 2, -1, 1, '2021-03-06 00:58:23', 1, '2026-04-11 14:57:35', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752458242899968, 'TOP_SYSTEM_CORE_ZDIAN', '核心-基础字典', NULL, 0, 1, -1, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752460486852608, 'USER_TYPE', '用户类型', NULL, 0, 4, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752461275381760, 'XBIE', '性别', NULL, 0, 4, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752462391066624, 'YN', '是否', NULL, 0, 3, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752464215588864, 'YN01', '是否01', NULL, 0, 3, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1728752465650040832, 'YYZL', '语言种类', NULL, 0, 2, 1728752458242899968, 1, '2021-03-03 22:33:28', 1, '2026-04-11 14:57:47', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1730156050968240130, 'ORG_TYPE', '机构类型', NULL, 1, 0, 1728752458242899968, 1, '2023-11-30 17:25:22', 1, '2026-04-11 14:57:35', 0, 0, NULL);
INSERT INTO `tb_core_dict_type` VALUES (1764851320730181633, 'SMS_CATEGORY', '短信分类', NULL, 1, 0, 1728752458242899968, 1, '2024-03-05 11:11:59', 1, '2026-04-11 14:57:35', 0, 0, 1728752845331021824);
INSERT INTO `tb_core_dict_type` VALUES (1782694566495780866, 'OSS_CATEGORY', '对象存储类型', NULL, 1, 3, 1728752458242899968, 1, '2024-04-23 16:54:40', 1, '2026-04-11 14:57:35', 0, 0, 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_function
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_function`;
CREATE TABLE `tb_core_function`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `client_id` bigint(0) NOT NULL COMMENT '客户端ID',
  `function_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `alias` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '别名',
  `code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '功能编码',
  `parent_id` bigint(0) NULL DEFAULT -1 COMMENT '父级ID',
  `url` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '资源URL',
  `route` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '页面地址',
  `function_type` int(0) NOT NULL DEFAULT 0 COMMENT '功能类型 0：按钮 1：菜单 2：接口',
  `is_hide` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否隐藏',
  `icon` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '图标',
  `target` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '_self' COMMENT '打开方式',
  `sort` int(0) NULL DEFAULT 0 COMMENT '排序',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `moude_summary` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '模块概述',
  `operate_instruction` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '操作说明',
  `function_level` int(0) NULL DEFAULT NULL COMMENT '菜单级别',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `ancestor_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL,
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `code_index`(`code`) USING BTREE,
  INDEX `client_id_fk`(`client_id`) USING BTREE,
  CONSTRAINT `tb_core_function_ibfk_1` FOREIGN KEY (`client_id`) REFERENCES `tb_core_client` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '功能菜单表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_function
-- ----------------------------
INSERT INTO `tb_core_function` VALUES (95074256538000170, 1728752347702018048, '启用停用', '启用停用', 'POST_ENABLE', 1728752551624884224, '/core/post/enable/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-06 22:31:56', 1, '2026-04-06 22:31:56', 0, NULL, '-1,1728752544486178816,1728752551624884224');
INSERT INTO `tb_core_function` VALUES (95141176535000164, 1728752347702018048, '是否激活', '是否激活', 'SYSTEM_USER_ENABLE', 1728752767056920576, '/core/user/enable/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-07 17:07:17', 1, '2026-04-07 17:07:17', 0, NULL, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (95141176549000194, 1728752347702018048, 'CODE是否存在', 'CODE是否存在', 'SYSTEM_FUNCTION_CODE_EXISTS', 1728752684378800128, '/core/function/codeExists', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-07 17:07:17', 1, '2026-04-07 17:07:17', 0, NULL, '1728752599901323264,-1,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (95576582373000143, 1728752347702018048, '修改文件分组', '修改文件分组', 'FILE_GROUP_UPDATE', 1728752670466293760, '/resource/file/group/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-12 18:04:02', 1, '2026-04-12 18:04:02', 0, NULL, '1764842401228152834,-1,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (95576582376000169, 1728752347702018048, '删除文件分组', '删除文件分组', 'FILE_GROUP_DELETE', 1728752670466293760, '/resource/file/group/delete/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-12 18:04:02', 1, '2026-04-12 18:04:02', 0, NULL, '1764842401228152834,-1,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (95576582377000196, 1728752347702018048, '移动文件', '移动文件', 'FILE_MOVE', 1728752670466293760, '/resource/file/move', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-12 18:04:02', 1, '2026-04-12 18:04:02', 0, NULL, '1764842401228152834,-1,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (95576582379000165, 1728752347702018048, '文件分组列表', '文件分组列表', 'FILE_GROUP_LIST', 1728752670466293760, '/resource/file/group/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-12 18:04:02', 1, '2026-04-12 18:04:02', 0, NULL, '1764842401228152834,-1,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (95576582380000170, 1728752347702018048, '新增文件分组', '新增文件分组', 'FILE_GROUP_ADD', 1728752670466293760, '/resource/file/group/add', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-12 18:04:02', 1, '2026-04-12 18:04:02', 0, NULL, '1764842401228152834,-1,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (95576582384000130, 1728752347702018048, '客户端下拉(CODE)', '客户端下拉(CODE)', 'ERROR_LOG_CLIENT_SELECT', 1728752491759583232, '/core/client/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-12 18:04:02', 1, '2026-04-12 18:04:02', 0, NULL, '1728752512726908928,-1,1728752491759583232');
INSERT INTO `tb_core_function` VALUES (95576582385000181, 1728752347702018048, '客户端下拉(CODE)', '客户端下拉(CODE)', 'OPERATE_LOG_CLIENT_SELECT', 1728752539486568448, '/core/client/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-04-12 18:04:02', 1, '2026-04-12 18:04:02', 0, NULL, '1728752512726908928,-1,1728752539486568448');
INSERT INTO `tb_core_function` VALUES (99193919725000125, 1728752347702018048, 'menu.call.title', '呼叫中心', 'CALL_CENTER', -1, '/call', NULL, 1, 0, 'carbon:phone-ip', '_self', 6, NULL, NULL, NULL, NULL, 1, '2026-05-24 14:52:59', 1, '2026-05-24 14:52:59', 0, NULL, '-1');
INSERT INTO `tb_core_function` VALUES (99194083084000127, 1728752347702018048, 'menu.call.records', '通话记录', 'CALL_RECORDS', 99193919725000125, '/call/records', '/call/records/index', 1, 0, 'carbon:list-numbered', '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-24 14:55:43', 1, '2026-05-24 14:55:43', 0, NULL, '99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99194163485000178, 1728752347702018048, 'menu.call.router', '路由', 'CALL_ROUTER', 107530196640000133, '/call/router', '/call/router/index', 1, 0, 'carbon:ibm-dynamic-route-server', '_self', 10, NULL, NULL, NULL, NULL, 1, '2026-05-24 14:57:03', 1, '2026-08-29 02:32:44', 0, NULL, '107530196640000133,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99194205421000183, 1728752347702018048, 'menu.call.task', '外呼', 'CALL_TASK', 99193919725000125, '/call/task', '/call/task/index', 1, 0, 'carbon:source-control', '_self', 4, NULL, NULL, NULL, NULL, 1, '2026-05-24 14:57:45', 1, '2026-07-29 00:35:28', 0, NULL, '99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99194344083000135, 1728752347702018048, 'menu.call.line', '线路', 'CALL_LINE', 99193919725000125, '/call/line', '/call/line/index', 1, 0, 'carbon:phone-settings', '_self', 4, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:00:04', 1, '2026-05-24 15:15:48', 0, NULL, '99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99194460728000180, 1728752347702018048, 'menu.call.attend', '坐席', 'CALL_ATTEND', 99193919725000125, '/call/attend', '', 1, 0, 'carbon:user-service-desk', '_self', 5, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:02:00', 1, '2026-06-01 09:20:38', 0, NULL, '99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99194714069000130, 1728752347702018048, 'menu.call.robotName', '呼叫模型', 'CALL_RO', 99193919725000125, '/call/ro', NULL, 1, 0, 'carbon:operations-record', '_self', 6, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:06:14', 1, '2026-05-24 15:06:14', 0, NULL, '99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99194874238000192, 1728752347702018048, 'menu.call.seatCalls', '通话', 'CALL_ATTEND_RECORD', 99194460728000180, '/call/attend/records', '/call/attend/records/index', 1, 0, 'carbon:list-checked-mirror', '_self', 3, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:08:54', 1, '2026-05-26 17:39:44', 0, NULL, '99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99194973497000177, 1728752347702018048, 'menu.call.seatUnCalls', '呼损', 'CALL_ATTEND_MISS', 99194460728000180, '/call/attend/miss', '/call/attend/miss/index', 1, 0, 'carbon:phone-off-filled', '_self', 4, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:10:33', 1, '2026-05-26 21:12:30', 0, NULL, '99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99195082500000111, 1728752347702018048, 'menu.call.seats', '坐席组', 'CALL_ATTEND_GROUP', 99194460728000180, '/call/attend/group', '/call/attend/group/index', 1, 0, 'carbon:group-presentation', '_self', 1, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:12:22', 1, '2026-05-30 15:15:19', 0, NULL, '99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99195149738000161, 1728752347702018048, 'menu.call.seat', '坐席', 'CALL_ATTEND_SEAT', 99194460728000180, '/call/attend/seat', '/call/attend/seat/index', 1, 0, 'carbon:headset', '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:13:29', 1, '2026-06-01 09:20:06', 0, NULL, '99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99195272894000174, 1728752347702018048, 'menu.call.robot', '机器人', 'CALL_ROBOT', 99194714069000130, '/call/model/robot', '/call/model/robot', 1, 0, 'carbon:scis-transparent-supply', '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:15:32', 1, '2026-05-24 15:19:08', 0, NULL, '99194714069000130,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99195341977000175, 1728752347702018048, 'menu.call.knowledge', '知识库', 'CALL_KNOWLEDGE', 99194714069000130, '/call/model/knowledge', '/call/model/knowledge', 1, 0, 'carbon:ibm-knowledge-catalog', '_self', 1, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:16:42', 1, '2026-05-24 15:18:49', 0, NULL, '99194714069000130,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99195421405000157, 1728752347702018048, 'menu.call.tool', '工具', 'CALL_TRAN_TOOL', 99194714069000130, '/call/model/tool', '/call/model/tool', 1, 0, 'carbon:tools', '_self', 3, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:18:01', 1, '2026-10-04 23:37:47', 0, NULL, '99194714069000130,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99195535494000117, 1728752347702018048, 'menu.call.model', '模型', 'CALL_TRAN_MODEL', 99194714069000130, '/call/model/model', '/call/model/model', 1, 0, 'carbon:model-alt', '_self', 4, NULL, NULL, NULL, NULL, 1, '2026-05-24 15:19:55', 1, '2026-10-04 23:37:47', 0, NULL, '99194714069000130,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99313566773000135, 1728752347702018048, '记录列表', '记录列表', 'CALL_RECORDS_LIST', 99194083084000127, '/cdr/callInfo', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-26 00:07:06', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194083084000127');
INSERT INTO `tb_core_function` VALUES (99313566777000115, 1728752347702018048, '转接记录', '转接记录', 'CALL_RECORDS_TRANSFER', 99194083084000127, '/cdr/callInfo/transfer', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-26 00:07:06', 1, '2026-07-16 10:08:14', 0, NULL, '99194083084000127,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99313566778000132, 1728752347702018048, '坐席下拉', '坐席下拉', 'CALL_RECORDS_ATTEND_SELECT', 99194083084000127, '/attend/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-26 00:07:06', 1, '2026-07-16 10:08:14', 0, NULL, '99194083084000127,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99313836222000182, 1728752347702018048, '线路下拉', '线路下拉', 'CALL_RECORDS_LINE_SELECT', 99194083084000127, '/line/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-26 00:11:36', 1, '2026-07-16 10:08:14', 0, NULL, '99194083084000127,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99480857546000159, 1728752347702018048, '机器人监控', '机器人拨打数量', 'ROBOT_NUM', -1, '/cdr/callInfo/botNum', NULL, 0, 0, NULL, '_self', 48, NULL, NULL, NULL, NULL, 1, '2026-05-27 22:35:17', 1, '2026-05-29 15:50:56', 0, NULL, '-1');
INSERT INTO `tb_core_function` VALUES (99485022088000152, 1728752347702018048, '坐席下拉', '坐席下拉', 'ATTEND_MISS_ATTEND_SELECT', 99194973497000177, '/attend/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194973497000177');
INSERT INTO `tb_core_function` VALUES (99485022092000166, 1728752347702018048, '呼损列表', '呼损列表', 'CALL_ATTEND_MISS_LIST', 99194973497000177, '/cdr/callInfo/attend/loss', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194973497000177');
INSERT INTO `tb_core_function` VALUES (99485022093000174, 1728752347702018048, '坐席组下拉', '坐席组下拉', 'ATTEND_MISS_AG_SELECT', 99194973497000177, '/attend/group/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194973497000177');
INSERT INTO `tb_core_function` VALUES (99485022094000140, 1728752347702018048, '线路下拉', '线路下拉', 'ATTEND_MISS_LINE_SELECT', 99194973497000177, '/line/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194973497000177');
INSERT INTO `tb_core_function` VALUES (99485022095000132, 1728752347702018048, '坐席下拉', '坐席下拉', 'ATTEND_RECORDS_ATTEND_SELECT', 99194874238000192, '/attend/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194874238000192');
INSERT INTO `tb_core_function` VALUES (99485022096000146, 1728752347702018048, '记录列表', '记录列表', 'ATTEND_RECORDS_LIST', 99194874238000192, '/cdr/callInfo/attend', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194874238000192');
INSERT INTO `tb_core_function` VALUES (99485022096010147, 1728752347702018048, '坐席组下拉', '坐席组下拉', 'ATTEND_RECORDS_AG_SELECT', 99194874238000192, '/attend/group/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194874238000192');
INSERT INTO `tb_core_function` VALUES (99485022097000153, 1728752347702018048, '线路下拉', '线路下拉', 'ATTEND_RECORDS_LINE_SELECT', 99194874238000192, '/line/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99194874238000192');
INSERT INTO `tb_core_function` VALUES (99485022204000196, 1728752347702018048, '坐席组下拉', '坐席组下拉', 'CALL_RECORDS_AG_SELECT', 99313566777000115, '/attend/group/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:44:42', 1, '2026-07-16 10:08:14', 0, NULL, '99194083084000127,99193919725000125,-1,99313566777000115');
INSERT INTO `tb_core_function` VALUES (99485163700000118, 1728752347702018048, '坐席下拉', '坐席', 'AI_ATTEND_SELLECT', 99480857546000159, '/attend/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:47:03', 1, '2026-05-27 23:47:03', 0, NULL, '99480857546000159,-1');
INSERT INTO `tb_core_function` VALUES (99485241175000172, 1728752347702018048, '线路下拉', '线路', 'AI_LINE_SELECT', 99480857546000159, '/line/select', NULL, 2, 0, NULL, '_self', 1, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:48:21', 1, '2026-05-27 23:48:21', 0, NULL, '99480857546000159,-1');
INSERT INTO `tb_core_function` VALUES (99485327735000148, 1728752347702018048, '通话记录', '通话记录', 'AI_RECORD', 99480857546000159, '/cdr/callInfo/ai', NULL, 2, 0, NULL, '_self', -1, NULL, NULL, NULL, NULL, 1, '2026-05-27 23:49:47', 1, '2026-05-27 23:49:47', 0, NULL, '99480857546000159,-1');
INSERT INTO `tb_core_function` VALUES (99629757717000156, 1728752347702018048, '拨号盘', '拨号盘', 'DIAL', -1, '/call/{attendId}', NULL, 0, 0, NULL, '_self', 48, NULL, NULL, NULL, NULL, 1, '2026-05-29 15:56:57', 1, '2026-05-29 15:56:57', 0, NULL, '-1');
INSERT INTO `tb_core_function` VALUES (99629848439000155, 1728752347702018048, '挂断', '挂断', 'DIAL_HANG', 99629757717000156, '/call/hangup/{attendId}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-29 15:58:28', 1, '2026-05-29 15:58:28', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99629914956000132, 1728752347702018048, '登录坐席列表', '登录坐席列表', 'ATTEND_LOGIN_SELECT', 99629757717000156, '/attend/login/select', NULL, 2, 0, NULL, '_self', 10, NULL, NULL, NULL, NULL, 1, '2026-05-29 15:59:35', 1, '2026-05-29 15:59:35', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99629990606000151, 1728752347702018048, '坐席离线', '坐席离线', 'DIAL_PFFLINE', 99629757717000156, '/attend/offline/{memberName}', NULL, 2, 0, NULL, '_self', 1, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:00:50', 1, '2026-05-29 16:00:50', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99630045268000109, 1728752347702018048, '坐席上线', '坐席上线', 'DIAL_ONLINE', 99629757717000156, '/attend/online/{memberName}', NULL, 2, 0, NULL, '_self', 2, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:01:45', 1, '2026-05-29 16:01:45', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99630112580000186, 1728752347702018048, '坐席置忙', '坐席置忙', 'DIAL_PAUASED', 99629757717000156, '/attend/paused/{memberName}', NULL, 2, 0, NULL, '_self', 4, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:02:52', 1, '2026-05-29 16:02:52', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99630168728000150, 1728752347702018048, '恢复置忙', '恢复置忙', 'DIAL_RECOVERY', 99629757717000156, '/attend/recovery/{memberName}', NULL, 2, 0, NULL, '_self', 5, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:03:48', 1, '2026-05-29 16:03:48', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99630235099000176, 1728752347702018048, '坐席状态', '坐席状态', 'DIAL_STATUS', 99629757717000156, '/attend/status/{memberName}', NULL, 2, 0, NULL, '_self', 6, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:04:55', 1, '2026-05-29 16:04:55', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99630280722000128, 1728752347702018048, '通话列表', '通话列表', 'DIAL_CDR_LIST', 99629757717000156, '/cdr/callInfoByAttend', NULL, 2, 0, NULL, '_self', 7, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:05:40', 1, '2026-05-29 16:05:40', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99630337351000163, 1728752347702018048, '线路下拉', '线路下拉', 'DIAL_LINE', 99629757717000156, '/line/select', NULL, 2, 0, NULL, '_self', 8, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:06:37', 1, '2026-05-29 16:06:37', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99630460373000148, 1728752347702018048, '历史通话', '历史通话', 'DIAL_HISTORY_CALL', 99629757717000156, '/cdr/callInfo/{attendId}/{phone}', NULL, 2, 0, NULL, '_self', 9, NULL, NULL, NULL, NULL, 1, '2026-05-29 16:08:40', 1, '2026-05-29 16:08:40', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (99637996575000184, 1728752347702018048, '线路删除', '线路删除', 'CALL_LINE_DELETE', 99194344083000135, '/line/delete/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-29 18:14:16', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194344083000135');
INSERT INTO `tb_core_function` VALUES (99637996582000173, 1728752347702018048, '呼叫路由', '呼叫路由', 'CALL_LINE_ROUTE_SELECT', 99194344083000135, '/call-route/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-29 18:14:16', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194344083000135');
INSERT INTO `tb_core_function` VALUES (99637996584000106, 1728752347702018048, '线路更新', '线路更新', 'CALL_LINE_UPDATE', 99194344083000135, '/line/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-29 18:14:16', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194344083000135');
INSERT INTO `tb_core_function` VALUES (99637996585000120, 1728752347702018048, '线路列表', '线路列表', 'CALL_LINE_LIST', 99194344083000135, '/line/page', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-29 18:14:16', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194344083000135');
INSERT INTO `tb_core_function` VALUES (99637996587000179, 1728752347702018048, '线路新增', '线路新增', 'CALL_LINE_CREATE', 99194344083000135, '/line/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-29 18:14:16', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194344083000135');
INSERT INTO `tb_core_function` VALUES (99665901939000173, 1728752347702018048, '强制下线', '强制下线', 'CALL_ATTEND_SEAT_OFFLINE', 99195149738000161, '/attend/offline/{memberName}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-30 01:59:22', 1, '2026-05-30 02:27:00', 0, NULL, '99195149738000161,99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99667500674000109, 1728752347702018048, '坐席列表', '坐席列表', 'CALL_ATTEND_SEAT_LIST', 99195149738000161, '/attend/page', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-30 02:26:00', 1, '2026-10-11 14:41:44', 0, NULL, '99195149738000161,99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99667500676000149, 1728752347702018048, '坐席更新', '坐席更新', 'CALL_ATTEND_SEAT_UPDATE', 99195149738000161, '/attend/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-30 02:26:00', 1, '2026-10-11 14:41:45', 0, NULL, '99195149738000161,99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99667500677000110, 1728752347702018048, '坐席删除', '坐席删除', 'CALL_ATTEND_SEAT_DETELE', 99195149738000161, '/attend/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-30 02:26:00', 1, '2026-10-11 14:41:45', 0, NULL, '99195149738000161,99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99667500677010132, 1728752347702018048, '坐席新增', '坐席新增', 'CALL_ATTEND_SEAT_CREATE', 99195149738000161, '/attend/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-30 02:26:00', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195149738000161');
INSERT INTO `tb_core_function` VALUES (99746581294000116, 1728752347702018048, '坐席组删除', '坐席组删除', 'CALL_ATTEND_GROUP_DELETE', 99195082500000111, '/attend/group/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 00:24:01', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111');
INSERT INTO `tb_core_function` VALUES (99746581296000193, 1728752347702018048, '坐席组修改', '坐席组修改', 'CALL_ATTEND_GROUP_UPDATE', 99195082500000111, '/attend/group/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 00:24:01', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111');
INSERT INTO `tb_core_function` VALUES (99746581297000116, 1728752347702018048, '坐席组列表', '坐席组列表', 'CALL_ATTEND_GROUP_PAGE', 99195082500000111, '/attend/group/page', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 00:24:01', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111');
INSERT INTO `tb_core_function` VALUES (99746581297010170, 1728752347702018048, '坐席列表', '坐席列表', 'CALL_ATTEND_GROUP_ATTEND_LIST', 99195082500000111, '/attend/group/attend', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 00:24:01', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111');
INSERT INTO `tb_core_function` VALUES (99746581298000173, 1728752347702018048, '坐席组新增', '坐席组新增', 'CALL_ATTEND_GROUP_CREATE', 99195082500000111, '/attend/group/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 00:24:01', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111');
INSERT INTO `tb_core_function` VALUES (99752704098000165, 1728752347702018048, '坐席状态修改', '坐席状态修改', 'CALL_ATTEND_GROUP_ATTEND_STATUS', 99746581297010170, '/attend/group/attend', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 02:06:04', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111,99746581297010170');
INSERT INTO `tb_core_function` VALUES (99752704100000113, 1728752347702018048, '添加坐席', '添加坐席', 'CALL_ATTEND_GROUP_ATTEND_ADD', 99746581297010170, '/attend/group/addAttend', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 02:06:04', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111,99746581297010170');
INSERT INTO `tb_core_function` VALUES (99752704101000187, 1728752347702018048, '删除坐席', '删除坐席', 'CALL_ATTEND_GROUP_ATTEND_DEL', 99746581297010170, '/attend/group/delAttend', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 02:06:04', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111,99746581297010170');
INSERT INTO `tb_core_function` VALUES (99752704101010151, 1728752347702018048, '未添加坐席列表', '未添加坐席列表', 'CALL_ATTEND_GROUP_ATTEND_OTHER', 99746581297010170, '/attend/group/attend-other', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 02:06:04', 1, '2026-07-16 10:08:14', 0, NULL, '99194460728000180,99193919725000125,-1,99195082500000111,99746581297010170');
INSERT INTO `tb_core_function` VALUES (99808025415000197, 1728752347702018048, '线路下拉', '线路下拉', 'CALL_TASK_LINE_SELECT', 99194205421000183, '/line/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 17:28:05', 1, '2026-05-31 17:28:05', 0, NULL, '99194205421000183,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99814196724000130, 1728752347702018048, '导入号码', '导入', 'CALL_TASK_IMPORT_PHONE', 99194205421000183, '/out-task/importPhone/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99194205421000183,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99814196726000141, 1728752347702018048, '新增号码', '新增号码', 'CALL_TASK_CREATE_PHONE', 99194205421000183, '/out-task/createPhone/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (99814196726010154, 1728752347702018048, '呼叫路由', '呼叫路由', 'CALL_TASK_ROUTE_SELECT', 99194205421000183, '/call-route/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (99814196727000179, 1728752347702018048, '号码列表', '号码列表', 'CALL_TASK_PHONE_LIST', 99194205421000183, '/out-task/phones', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99194205421000183,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (99814196728000182, 1728752347702018048, '删除任务', '删除任务', 'CALL_TASK_DELETE', 99194205421000183, '/out-task/delete/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (99814196728010156, 1728752347702018048, '开关任务', '开关任务', 'CALL_TASK_SWITCH', 99194205421000183, '/out-task/switch/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (99814196730000118, 1728752347702018048, '任务列表', '任务列表', 'CALL_TASK_LIST', 99194205421000183, '/out-task/page', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (99814196731000187, 1728752347702018048, '更新任务', '更新任务', 'CALL_TASK_UPDATE', 99194205421000183, '/out-task/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (99814196732000136, 1728752347702018048, '创建任务', '创建任务', 'CALL_TASK_CREATE', 99194205421000183, '/out-task/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:56', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (99814196827000196, 1728752347702018048, '任务详情', '任务详情', 'CALL_TASK_DETAIL', 99814196731000187, '/out-task/query/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-05-31 19:10:57', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194205421000183,99814196731000187');
INSERT INTO `tb_core_function` VALUES (99870192550000116, 1728752347702018048, '删除号码', '删除号码', 'CALL_TASK_PHONE_DELETE', 99814196727000179, '/out-task/deletePhone', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 10:44:12', 1, '2026-07-16 10:08:14', 0, NULL, '99194205421000183,99193919725000125,-1,99814196727000179');
INSERT INTO `tb_core_function` VALUES (99870192564000157, 1728752347702018048, '下载导入模板', '下载导入模板', 'CALL_TASK_IMPORT_TEMPLATE', 99814196724000130, '/out-task/template', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 10:44:12', 1, '2026-07-16 10:08:14', 0, NULL, '99194205421000183,99193919725000125,-1,99814196724000130');
INSERT INTO `tb_core_function` VALUES (99912067572000137, 1728752347702018048, '修改路由', '修改路由', 'CALL_ROUTER_UPDATE', 99194163485000178, '/call-route/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 22:22:07', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194163485000178');
INSERT INTO `tb_core_function` VALUES (99912067576000189, 1728752347702018048, '删除路由', '删除路由', 'CALL_ROUTER_DELETE', 99194163485000178, '/call-route/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 22:22:07', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194163485000178');
INSERT INTO `tb_core_function` VALUES (99912067577000112, 1728752347702018048, '流程设置', '流程设置', 'CALL_ROUTER_CONFIG', 99194163485000178, '/call-route/flow/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 22:22:07', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194163485000178');
INSERT INTO `tb_core_function` VALUES (99912067578000100, 1728752347702018048, '路由列表', '路由列表', 'CALL_ROUTER_LIST', 99194163485000178, '/call-route/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 22:22:07', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194163485000178');
INSERT INTO `tb_core_function` VALUES (99912067579000150, 1728752347702018048, '路由开关', '路由开关', 'CALL_ROUTER_SWITCH', 99194163485000178, '/call-route/status', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 22:22:07', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194163485000178');
INSERT INTO `tb_core_function` VALUES (99912067581000164, 1728752347702018048, '新增路由', '新增路由', 'CALL_ROUTER_CREATE', 99194163485000178, '/call-route/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-06-01 22:22:07', 1, '2026-07-16 10:08:14', 0, NULL, '99193919725000125,-1,99194163485000178');
INSERT INTO `tb_core_function` VALUES (102589599341000148, 1728752347702018048, '复制路由', '复制路由', 'CALL_ROUTER_COPY', 99194163485000178, '/smart-aster/call-route/copy', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-02 22:07:39', 1, '2026-07-02 22:07:39', 0, NULL, '99193919725000125,-1,99194163485000178');
INSERT INTO `tb_core_function` VALUES (102589599442000100, 1728752347702018048, '坐席组下拉', '坐席组下拉', 'CALL_ROUTER_CONFIG_AG_SELECT', 99912067577000112, '/smart-aster/attend/group/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-02 22:07:39', 1, '2026-07-02 22:07:39', 0, NULL, '99193919725000125,-1,99194163485000178,99912067577000112');
INSERT INTO `tb_core_function` VALUES (102589599443000160, 1728752347702018048, '路由详情', '路由详情', 'CALL_ROUTER_CONFIG_DETAIL', 99912067577000112, '/smart-aster/call-route/detail/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-02 22:07:39', 1, '2026-07-02 22:07:39', 0, NULL, '99193919725000125,-1,99194163485000178,99912067577000112');
INSERT INTO `tb_core_function` VALUES (102589599444000135, 1728752347702018048, '子流程列表', '子流程列表', 'CALL_ROUTER_CONFIG_CHILD', 99912067577000112, '/smart-aster/call-route/childList', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-02 22:07:39', 1, '2026-07-02 22:07:39', 0, NULL, '99193919725000125,-1,99194163485000178,99912067577000112');
INSERT INTO `tb_core_function` VALUES (103378024683000175, 1728752347702018048, '对话信息', '对话信息', 'CALL_RECORDS_MSG', 99194083084000127, '/msg/list', NULL, 0, 0, NULL, '_self', 4, NULL, NULL, NULL, NULL, 1, '2026-07-12 01:08:04', 1, '2026-07-12 01:08:04', 0, NULL, '99194083084000127,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (103378024683000176, 1728752347702018048, '对话信息', '对话信息', 'ROBOT_NUM_MSG', 99480857546000159, '/msg/list', NULL, 0, 0, NULL, '_self', 4, NULL, NULL, NULL, NULL, 1, '2026-07-12 01:08:04', 1, '2026-07-12 01:08:04', 0, NULL, '99480857546000159,-1');
INSERT INTO `tb_core_function` VALUES (103755697995000106, 1728752347702018048, '对话记录', '对话记录', 'CALL_TASK_RECORDS_MSG', 99814196727000179, '/msg/list', NULL, 0, 0, NULL, '_self', 1, NULL, NULL, NULL, NULL, 1, '2026-07-16 10:02:38', 1, '2026-07-16 10:03:18', 0, NULL, '99814196727000179,99194205421000183,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (104149179104000192, 1728752347702018048, '默认', '默认', 'OSS_DEFAULT', 1782695353636618241, '/smart-resource/oss/default/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-20 23:20:39', 1, '2026-07-20 23:20:39', 0, NULL, '1764842401228152834,-1,1782695353636618241');
INSERT INTO `tb_core_function` VALUES (104844847936000137, 1728752347702018048, 'menu.call.interrupt', '打断过滤', 'NO_INTERRUPT', 107530196640000133, '/no-interrupt/list', '/call/interrupt/index', 1, 0, 'carbon:filter-remove', '_self', 9, NULL, NULL, NULL, NULL, 1, '2026-07-29 00:35:08', 1, '2026-08-29 02:33:01', 0, NULL, '107530196640000133,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (104922185286000197, 1728752347702018048, '修改', '修改', 'NO_INTERRUPT_UPDATE', 104844847936000137, '/no-interrupt/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-29 22:04:05', 1, '2026-07-29 22:04:05', 0, NULL, '99193919725000125,-1,104844847936000137');
INSERT INTO `tb_core_function` VALUES (104922185288000101, 1728752347702018048, '列表', '列表', 'NO_INTERRUPT_LIST', 104844847936000137, '/no-interrupt/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-29 22:04:05', 1, '2026-07-29 22:04:05', 0, NULL, '99193919725000125,-1,104844847936000137');
INSERT INTO `tb_core_function` VALUES (104922185289000154, 1728752347702018048, '新增', '新增', 'NO_INTERRUPT_CREATE', 104844847936000137, '/no-interrupt/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-29 22:04:05', 1, '2026-07-29 22:04:38', 0, NULL, '104844847936000137,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (104922185289010100, 1728752347702018048, '删除', '删除', 'NO_INTERRUPT_DELETE', 104844847936000137, '/no-interrupt/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-29 22:04:05', 1, '2026-07-29 22:04:05', 0, NULL, '99193919725000125,-1,104844847936000137');
INSERT INTO `tb_core_function` VALUES (104927770885000189, 1728752347702018048, '开关', '开关', 'NO_INTERRUPT_SWITCH', 104844847936000137, '/no-interrupt/switch/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-07-29 23:37:11', 1, '2026-07-29 23:37:11', 0, NULL, '99193919725000125,-1,104844847936000137');
INSERT INTO `tb_core_function` VALUES (105254063944000179, 1728752347702018048, '打断过滤下拉', '打断过滤下拉', 'ROUTE_CONFIG_NO_INTERRUPT_SELECT', 99912067577000112, '/no-interrupt/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-02 18:15:23', 1, '2026-08-02 18:15:23', 0, NULL, '99193919725000125,-1,99194163485000178,99912067577000112');
INSERT INTO `tb_core_function` VALUES (105254063945000118, 1728752347702018048, '打断过滤信息', '打断过滤信息', 'ROUTE_CONFIG_NO_INTERRUPT_DETAIL', 99912067577000112, '/no-interrupt/details', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-02 18:15:23', 1, '2026-08-02 18:15:23', 0, NULL, '99193919725000125,-1,99194163485000178,99912067577000112');
INSERT INTO `tb_core_function` VALUES (105254284281000170, 1728752347702018048, '城市列表', '城市列表', 'CALL_LINE_CITY_LIST', 99194344083000135, '/core/city/lazyTree', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-02 18:19:04', 1, '2026-08-02 18:19:04', 0, NULL, '99193919725000125,-1,99194344083000135');
INSERT INTO `tb_core_function` VALUES (106891116949000153, 1728752347702018048, 'menu.call.agent', '智能体', 'CALL_AGENT', 107530196640000133, '/call/agent', '/call/agent/index', 1, 0, 'carbon:ai-agent-invocation', '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-21 16:59:36', 1, '2026-08-29 02:32:30', 0, NULL, '107530196640000133,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (106971197266000158, 1728752347702018048, '修改智能体', '修改智能体', 'CALL_AGENT_UPDATE', 106891116949000153, '/dialogueAgent/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-22 15:14:17', 1, '2026-08-22 15:14:17', 0, NULL, '99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (106971197268000133, 1728752347702018048, '新增智能体', '新增智能体', 'CALL_AGENT_CREATE', 106891116949000153, '/dialogueAgent/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-22 15:14:17', 1, '2026-08-22 15:14:17', 0, NULL, '99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (106971197269000142, 1728752347702018048, '智能体开关', '智能体开关', 'CALL_AGENT_SWITCH', 106891116949000153, '/dialogueAgent/switch/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-22 15:14:17', 1, '2026-08-22 15:14:17', 0, NULL, '99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (106971197269010132, 1728752347702018048, '智能体详情', '智能体详情', 'CALL_AGENT_DETAIL', 106891116949000153, '/dialogueAgent/detail/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-22 15:14:17', 1, '2026-08-22 15:14:17', 0, NULL, '99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (106971197269020165, 1728752347702018048, '智能体列表', '智能体列表', 'CALL_AGENT_LIST', 106891116949000153, '/dialogueAgent/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-22 15:14:17', 1, '2026-08-22 15:14:17', 0, NULL, '99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (106971197270000113, 1728752347702018048, '删除智能体', '删除智能体', 'CALL_AGENT_DELETE', 106891116949000153, '/dialogueAgent/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-22 15:14:17', 1, '2026-08-22 15:14:17', 0, NULL, '99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (106971197278000106, 1728752347702018048, '短信下拉', '短信下拉', 'CALL_ROUTER_SMS_SELECT', 99912067577000112, '/sms/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-22 15:14:17', 1, '2026-08-22 15:14:17', 0, NULL, '99193919725000125,-1,99194163485000178,99912067577000112');
INSERT INTO `tb_core_function` VALUES (107128129362000169, 1728752347702018048, '下拉列表', '下拉列表', 'CALL_TASK_AGENT_SELECT', 99194205421000183, '/dialogueAgent/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-24 10:49:49', 1, '2026-08-24 10:49:49', 0, NULL, '99193919725000125,-1,99194205421000183');
INSERT INTO `tb_core_function` VALUES (107128129363000148, 1728752347702018048, '下拉列表', '下拉列表', 'CALL_LINE_AGENT_SELECT', 99194344083000135, '/agent/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-24 10:49:49', 1, '2026-10-11 14:41:44', 0, NULL, '99194344083000135,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (107257533078000179, 1728752347702018048, 'menu.call.variable', '变量管理', 'CALL_VARIABLE', 107530196640000133, '/call/variable', '/call/variable/index', 1, 0, 'carbon:value-variable-alt', '_self', -1, NULL, NULL, NULL, NULL, 1, '2026-08-25 22:46:33', 1, '2026-08-29 02:32:17', 0, NULL, '107530196640000133,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (107259516297000133, 1728752347702018048, '删除变量', '删除变量', 'CALL_VARIABLE_DELETE', 107257533078000179, '/variable/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (107259516299000132, 1728752347702018048, '变量开关', '变量开关', 'CALL_VARIABLE_SWITCH', 107257533078000179, '/variable/switch/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (107259516300000163, 1728752347702018048, '新增变量', '新增变量', 'CALL_VARIABLE_CREATE', 107257533078000179, '/variable/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (107259516300010196, 1728752347702018048, '变量列表', '变量列表', 'CALL_VARIABLE_LIST', 107257533078000179, '/variable/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (107259516300020178, 1728752347702018048, '变量详情', '变量详情', 'CALL_VARIABLE_DETAIL', 107257533078000179, '/variable/detail/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (107259516300030108, 1728752347702018048, '设置变量信息', '设置变量信息', 'CALL_VARIABLE_INFO', 107257533078000179, '/variable/info/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (107259516300040151, 1728752347702018048, '修改变量', '修改变量', 'CALL_VARIABLE_UPDATE', 107257533078000179, '/variable/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (107259516301000109, 1728752347702018048, '变量下拉列表', '变量下拉列表', 'CALL_AGENT_VARIABLE_SELECT', 106891116949000153, '/variable/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-08-25 23:19:36', 1, '2026-08-25 23:19:36', 0, NULL, '99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (107530196640000133, 1728752347702018048, 'menu.call.callModel', '呼叫模型', 'MODEL_AGENT', 99193919725000125, '/agent', NULL, 1, 0, 'carbon:bot', '_self', 1, NULL, NULL, NULL, NULL, 1, '2026-08-29 02:30:56', 1, '2026-10-05 00:01:17', 0, NULL, '99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (108874279053000110, 1728752347702018048, '角色树形', '角色树形', 'SYSTEM_ROLE_TREE', 1728752728398020608, '/core/role/tree', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '1728752468548304896,-1,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (108874279057000117, 1728752347702018048, '变量基础信息', '变量基础信息', 'CALL_VARIABLE_BASE', 107257533078000179, '/variable/base', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (108874279058000176, 1728752347702018048, '技能列表', '技能列表', 'CALL_AGENT_SKILL_LIST', 106891116949000153, '/agent/skill/list', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (108874279059000193, 1728752347702018048, '变量详情', '变量详情', 'CALL_AGENT_VARIABLE_DETAIL', 106891116949000153, '/variable/detail/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (108874279060000183, 1728752347702018048, '设置变量信息', '设置变量信息', 'CALL_AGENT_VARIABLE_INFO', 106891116949000153, '/variable/info/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (108874279061000170, 1728752347702018048, '工具列表', '工具列表', 'CALL_AGENT_SKILL_TOOL', 106891116949000153, '/agent/skill/tools', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (108874279163000190, 1728752347702018048, '技能删除', '技能删除', 'CALL_AGENT_SKILL_DELETE', 108874279058000176, '/agent/skill/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279164000114, 1728752347702018048, '技能删除', '技能删除', 'CALL_AGENT_TOOL_DELETE', 108874279061000170, '/agent/skill/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (108874279165000189, 1728752347702018048, '启用停用', '启用停用', 'CALL_AGENT_SKILL_STATUS', 108874279058000176, '/agent/skill/status/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279165010106, 1728752347702018048, '启用停用', '启用停用', 'CALL_AGENT_TOOL_STATUS', 108874279061000170, '/agent/skill/status/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (108874279166000191, 1728752347702018048, '短信下拉', '短信下拉', 'CALL_AGENT_SKILL_SMS', 108874279058000176, '/sms/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279167000146, 1728752347702018048, '短信下拉', '短信下拉', 'CALL_AGENT_TOOL_SMS', 108874279061000170, '/sms/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (108874279168000181, 1728752347702018048, '坐席组下拉', '坐席组下拉', 'CALL_AGENT_SKILL_SEAT', 108874279058000176, '/attend/group/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279169000108, 1728752347702018048, '坐席组下拉', '坐席组下拉', 'CALL_AGENT_TOOL_SEAT', 108874279061000170, '/attend/group/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (108874279170000138, 1728752347702018048, '技能变量', '技能变量', 'CALL_AGENT_SKILL_VARIABLE', 108874279058000176, '/agent/skill/variables', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279170010129, 1728752347702018048, '技能变量', '技能变量', 'CALL_AGENT_TOOL_VARIABLE', 108874279061000170, '/agent/skill/variables', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (108874279172000156, 1728752347702018048, '技能排序', '技能排序', 'CALL_AGENT_SKILL_SORT', 108874279058000176, '/agent/skill/sort', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279172010197, 1728752347702018048, '编辑技能', '编辑技能', 'CALL_AGENT_SKILL_UPDATE', 108874279058000176, '/agent/skill/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279173000109, 1728752347702018048, '编辑技能', '编辑技能', 'CALL_AGENT_TOOL_UPDATE', 108874279061000170, '/agent/skill/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (108874279173010175, 1728752347702018048, '新增技能', '新增技能', 'CALL_AGENT_SKILL_CREATE', 108874279058000176, '/agent/skill/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279058000176');
INSERT INTO `tb_core_function` VALUES (108874279173020181, 1728752347702018048, '新增技能', '新增技能', 'CALL_AGENT_TOOL_CREATE', 108874279061000170, '/agent/skill/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (108874279174000116, 1728752347702018048, '查询CODE是否存在', '查询CODE是否存在', 'CALL_AGENT_SKILL_CODE_EXIST', 108874279061000170, '/agent/skill/code/{agentId}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-13 15:52:19', 1, '2026-09-13 15:52:19', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153,108874279061000170');
INSERT INTO `tb_core_function` VALUES (110088427921000152, 1728752347702018048, '聊天记录', '聊天记录', 'CALL_RECORDS_MESSAGE', 103378024683000175, '/msg/messages/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:08:08', 1, '2026-09-27 17:08:08', 0, NULL, '103378024683000175,99194083084000127,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (110088427921000153, 1728752347702018048, '实时聊天记录', '实时聊天记录', 'CALL_RECORDS_MESSAGE_STREAM', 103378024683000175, '/msg/messages/{id}/stream', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:08:08', 1, '2026-09-27 17:08:08', 0, NULL, '103378024683000175,99194083084000127,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (110088427921000154, 1728752347702018048, '通话详情', '通话详情', 'CALL_RECORDS_DETAIL', 103378024683000175, '/cdr/callInfo/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:08:08', 1, '2026-09-27 17:08:08', 0, NULL, '103378024683000175,99194083084000127,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (110088427921000157, 1728752347702018048, '实时聊天记录', '实时聊天记录', 'ROBOT_NUM_MESSAGE_STREAM', 103378024683000176, '/msg/messages/{id}/stream', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:08:08', 1, '2026-09-27 17:08:08', 0, NULL, '103378024683000176,99480857546000159,-1');
INSERT INTO `tb_core_function` VALUES (110088427921000158, 1728752347702018048, '通话详情', '通话详情', 'ROBOT_NUM_DETAIL', 103378024683000176, '/cdr/callInfo/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:08:08', 1, '2026-09-27 17:08:08', 0, NULL, '103378024683000176,99480857546000159,-1');
INSERT INTO `tb_core_function` VALUES (110091335054000122, 1728752347702018048, '画像模版列表', '画像模版列表', 'AGENT_PROFILE', 107257533078000179, '/profile/list', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:56:35', 1, '2026-09-27 17:56:35', 0, NULL, '107530196640000133,99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (110091335056000183, 1728752347702018048, '下拉列表', '下拉列表', 'AGENT_PROFILE_SELECT', 106891116949000153, '/profile/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:56:35', 1, '2026-09-27 17:56:35', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (110091335060000138, 1728752347702018048, '删除画像模版', '删除画像模版', 'AGENT_PROFILE_DELETE', 110091335054000122, '/profile/delete', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:56:35', 1, '2026-09-27 17:56:35', 0, NULL, '107530196640000133,99193919725000125,-1,107257533078000179,110091335054000122');
INSERT INTO `tb_core_function` VALUES (110091335060010112, 1728752347702018048, '画像模版详情', '画像模版详情', 'AGENT_PROFILE_DETAIL', 110091335054000122, '/profile/detail/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:56:35', 1, '2026-09-27 17:56:35', 0, NULL, '107530196640000133,99193919725000125,-1,107257533078000179,110091335054000122');
INSERT INTO `tb_core_function` VALUES (110091335060020100, 1728752347702018048, '保存画像模版', '保存画像模版', 'AGENT_PROFILE_SAVE', 110091335054000122, '/profile/save', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 17:56:35', 1, '2026-09-27 17:56:35', 0, NULL, '107530196640000133,99193919725000125,-1,107257533078000179,110091335054000122');
INSERT INTO `tb_core_function` VALUES (110092142751000144, 1728752347702018048, '变量下拉列表', '变量下拉列表', 'CALL_VARIABLE_VARIABLE_SELECT', 110091335054000122, '/variable/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-09-27 18:10:02', 1, '2026-09-27 18:10:38', 0, NULL, '110091335054000122,107530196640000133,99193919725000125,-1,107257533078000179');
INSERT INTO `tb_core_function` VALUES (110717424326000103, 1728752347702018048, 'menu.call.model', '模型管理', 'MODEL', 99193919725000125, '/model', NULL, 1, 0, 'carbon:ai-label', '_self', 2, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:51:24', 1, '2026-10-04 23:53:28', 0, NULL, '99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (110717597053000171, 1728752347702018048, 'menu.call.modelSetting', '模型', 'CALL_MODEL', 110717424326000103, '/model/setting', '/call/model/index', 1, 0, 'carbon:ai', '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:54:17', 1, '2026-10-04 23:54:17', 0, NULL, '110717424326000103,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (110717701286000125, 1728752347702018048, 'menu.call.voice', '音色', 'MODEL_VOICE', 110717424326000103, '/model/voice', '/call/voice/index', 1, 0, 'carbon:voice-mode', '_self', 1, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:01', 1, '2026-10-04 23:56:01', 0, NULL, '110717424326000103,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (110717715942000187, 1728752347702018048, '下拉模型', '下拉模型', 'CALL_MODEL_DROPDOWN', 106891116949000153, '/model/dropdown', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (110717715943000124, 1728752347702018048, '音色列表', '音色列表', 'CALL_AGENT_VOICE_SELECT', 106891116949000153, '/voice/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '107530196640000133,99193919725000125,-1,106891116949000153');
INSERT INTO `tb_core_function` VALUES (110717715943010129, 1728752347702018048, '模型详情', '模型详情', 'CALL_MODEL_DETAIL', 110717597053000171, '/model/detail/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717597053000171');
INSERT INTO `tb_core_function` VALUES (110717715944000147, 1728752347702018048, '删除模型', '删除模型', 'CALL_MODEL_DELETE', 110717597053000171, '/model/delete/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717597053000171');
INSERT INTO `tb_core_function` VALUES (110717715944010162, 1728752347702018048, '模型列表', '模型列表', 'CALL_MODEL_LIST', 110717597053000171, '/model/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717597053000171');
INSERT INTO `tb_core_function` VALUES (110717715945000102, 1728752347702018048, '修改模型', '修改模型', 'CALL_MODEL_UPDATE', 110717597053000171, '/model/update', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717597053000171');
INSERT INTO `tb_core_function` VALUES (110717715945010187, 1728752347702018048, '新增模型', '新增模型', 'CALL_MODEL_CREATE', 110717597053000171, '/model/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717597053000171');
INSERT INTO `tb_core_function` VALUES (110717715945020110, 1728752347702018048, '支持的音色创建方式', '支持的音色创建方式', 'MODEL_VOICE_CREATE_TYPES', 110717701286000125, '/voice/create-types', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717701286000125');
INSERT INTO `tb_core_function` VALUES (110717715946000175, 1728752347702018048, '新增音色', '新增音色', 'MODEL_VOICE_CREATE', 110717701286000125, '/voice/create', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717701286000125');
INSERT INTO `tb_core_function` VALUES (110717715946010199, 1728752347702018048, '音色列表', '音色列表', 'MODEL_VOICE_LIST', 110717701286000125, '/voice/list', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717701286000125');
INSERT INTO `tb_core_function` VALUES (110717715947000130, 1728752347702018048, '删除音色', '删除音色', 'MODEL_VOICE_DELETE', 110717701286000125, '/voice/delete/{id}', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717701286000125');
INSERT INTO `tb_core_function` VALUES (110717715954000106, 1728752347702018048, '模型详情', '模型详情', 'MODEL_VOICE_MODEL_DETAIL', 110717715946000175, '/model/detail/{id}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-04 23:56:15', 1, '2026-10-04 23:56:15', 0, NULL, '110717424326000103,99193919725000125,-1,110717701286000125,110717715946000175');
INSERT INTO `tb_core_function` VALUES (110775286409000151, 1728752347702018048, '切换坐席绑定的线路', '切换线路', 'SWITCH_LINE', 99629757717000156, '/attend/line/{memberName}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-05 15:55:46', 1, '2026-10-05 15:55:46', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (110896185102000197, 1728752347702018048, '线路下拉', '线路下拉', 'CALL_ATTEND_SEAT_LINE_SELECT', 99195149738000161, '/line/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-11 14:41:45', 1, '2026-10-11 14:41:45', 0, NULL, '99195149738000161,99194460728000180,99193919725000125,-1');
INSERT INTO `tb_core_function` VALUES (110896358787000154, 1728752347702018048, '线路下拉', '线路下拉', 'CALL_GROUP_SEAT_LINE_SELECT', 99746581297010170, '/line/select', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-11 14:41:45', 1, '2026-10-11 14:41:45', 0, NULL, '99746581297010170,99194460728000180,99193919725000125,-1,99195082500000111');
INSERT INTO `tb_core_function` VALUES (110956550868000191, 1728752347702018048, '切换模式', '切换模式', 'SWITCH_MODE', 99629757717000156, '/attend/mode/{memberName}', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2026-10-11 14:41:46', 1, '2026-10-11 14:41:46', 0, NULL, '99629757717000156,-1');
INSERT INTO `tb_core_function` VALUES (111246992008000169, 1728752347702018048, '录音上传', '录音上传', 'RECORD_UPLOAD', -1, '/record/upload', NULL, 2, 0, NULL, '_self', 108, NULL, NULL, NULL, NULL, 1, '2026-10-11 02:57:32', 1, '2026-10-11 02:57:44', 0, NULL, '-1');
INSERT INTO `tb_core_function` VALUES (1728752466925109248, 1728752347702018048, 'menu.doc', '文档', '/kanyun', 1728752510478761984, 'https://www.kancloud.cn/guodingzhi/jpower/', NULL, 1, 0, 'iconfont iconicon_study', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:56:46', 1, '2026-04-13 16:38:31', 0, 1728752845331021824, '1728752510478761984,-1');
INSERT INTO `tb_core_function` VALUES (1728752468548304896, 1728752347702018048, 'menu.permission', '权限', 'AUTHORITY', -1, '/authority', NULL, 1, 0, 'carbon:ibm-security', '_self', 2, '', '', '', NULL, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:25:33', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752473178816512, 1728752347702018048, '菜单列表', '菜单列表', 'CHILD_FUNCTION', 1728752684378800128, '/core/function/listByParent', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752475166916608, 1728752347702018048, '列表', '列表', 'CITY_LIST', 1728752605429415936, '/core/city/lazyTree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752605429415936');
INSERT INTO `tb_core_function` VALUES (1728752477540892672, 1728752347702018048, '列表', '列表', 'CLIENT_LIST', 1728752614065487872, '/core/client/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752614065487872');
INSERT INTO `tb_core_function` VALUES (1728752479638044672, 1728752347702018048, '客户端功能树', '客户端功能树', 'CLIENT_MENU_TREE', 1728752752674652160, '/core/function/clientMenuTree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160');
INSERT INTO `tb_core_function` VALUES (1728752481009582080, 1728752347702018048, '客户端下拉', '客户端下拉', 'DATASCOPE_CLIENT_SELECT', 1728752623653666816, '/core/client/selectList', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752482834104320, 1728752347702018048, '顶级菜单选项', '顶级菜单选项', 'DATASCOPE_TOPMENU_SELECT', 1728752623653666816, '/core/menu/select', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752485220663296, 1728752347702018048, '字典查询', '字典查询', 'DICT_SELECT', -1, '/core/dict/getDictListByType', NULL, 2, 0, NULL, '_self', 100, NULL, NULL, NULL, NULL, 1, '2022-10-27 20:00:42', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752487330398208, 1728752347702018048, 'menu.apiDoc', '接口', 'DOC', 1728752510478761984, 'http://doc.jpower.top', NULL, 1, 0, 'iconfont iconicon_compile', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:54:13', 1, '2026-04-13 16:38:50', 0, 1728752845331021824, '1728752510478761984,-1');
INSERT INTO `tb_core_function` VALUES (1728752488563523584, 1728752347702018048, '文件下载', '下载', 'DOWNLOAD', -1, '/core/file/download/{base}', NULL, 2, 0, '', '_self', 105, '', '', '', 0, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752490606149632, 1728752347702018048, 'menu.elk', 'ELK', 'ELK', 1728752516157849600, 'http://elk.jpower.top', NULL, 1, 0, 'iconfont icon-biaodan', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:47:25', 1, '2026-04-13 16:32:24', 0, 1728752845331021824, '1728752516157849600,-1');
INSERT INTO `tb_core_function` VALUES (1728752491759583232, 1728752347702018048, 'menu.error', '错误日志', 'ERROR_LOG', 1728752512726908928, '/log/error', '/log/error/index', 1, 0, 'carbon:error', '_self', 5, '', '', '', NULL, 1, '2022-05-10 23:30:56', 1, '2026-04-13 16:28:55', 0, 1728752845331021824, '1728752512726908928,-1');
INSERT INTO `tb_core_function` VALUES (1728752494343274496, 1728752347702018048, '错误日志', '错误日志', 'ERROR_LOG_LIST', 1728752491759583232, '/log/error/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752512726908928,1728752491759583232');
INSERT INTO `tb_core_function` VALUES (1728752496788553728, 1728752347702018048, '客户端下拉', '客户端下拉', 'FUNCTION_CLIENT_SELECT', 1728752684378800128, '/core/client/selectList', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752498541772800, 1728752347702018048, '菜单下按钮列表', '按钮列表', 'FUNCTION_LISTBUT', -1, '/core/function/but/code', NULL, 2, 0, NULL, '_self', 102, NULL, NULL, NULL, 3, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752498541772801, 1728752347702018048, '登录用户信息', '用户信息', 'LOGIN_USERINFO', -1, '/core/user/loginInfo', NULL, 2, 0, NULL, '_self', 102, NULL, NULL, NULL, 3, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752501008023552, 1728752347702018048, '菜单列表', '菜单列表', 'FUNCTION_LISTMENUTREE', -1, '/core/function/listMenuTree', NULL, 2, 0, NULL, '_self', 101, NULL, NULL, NULL, 3, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752503692378112, 1728752347702018048, '顶级菜单选项', '顶级菜单选项', 'FUNCTION_TOPMENU_SELECT', 1728752684378800128, '/core/menu/select', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752506099908608, 1728752347702018048, 'menu.gateway', '网关', 'GATEWAY', -1, '/gateway', NULL, 1, 0, 'carbon:gateway-api', '_blank', 8, '', '', '', NULL, 1, '2021-03-04 00:34:30', 1, '2026-05-24 14:53:19', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752509442768896, 1728752347702018048, 'menu.source', '源码', 'GITEE', 1728752510478761984, 'https://gitee.com/gdzWork', NULL, 1, 0, 'iconfont icongitee2', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:58:14', 1, '2026-04-13 16:39:03', 0, 1728752845331021824, '1728752510478761984,-1');
INSERT INTO `tb_core_function` VALUES (1728752510478761984, 1728752347702018048, 'menu.jpower', 'JPower', 'JPOWER', -1, '/jpower', NULL, 1, 0, 'carbon:bookmark-filled', '_blank', 10, '', '', '', NULL, 1, '2021-03-04 00:33:04', 1, '2026-04-13 16:35:38', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752512726908928, 1728752347702018048, 'menu.log', '日志', 'LOG', -1, '/log', NULL, 1, 0, 'carbon:flow-logs-vpc', '_self', 5, '', '', '', NULL, 1, '2022-05-10 23:30:55', 1, '2026-04-13 16:28:42', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752516157849600, 1728752347702018048, 'menu.monitor', '监控', 'MONITOR', -1, '/monitor', NULL, 1, 0, 'carbon:cloud-monitoring', '_blank', 7, '', '', '', NULL, 1, '2021-03-04 00:31:33', 1, '2026-05-24 14:53:11', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752537448136704, 1728752347702018048, 'menu.nacos', 'NACOS', 'NACOS', 1728752506099908608, 'http://nacos.jpower.top', NULL, 1, 0, 'iconfont icon-iconset0265', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:45:29', 1, '2026-04-13 16:34:46', 0, 1728752845331021824, '1728752506099908608,-1');
INSERT INTO `tb_core_function` VALUES (1728752539486568448, 1728752347702018048, 'menu.operation', '操作日志', 'OPERATE_LOG', 1728752512726908928, '/log/operate', '/log/operate/index', 1, 0, 'carbon:kubernetes-operator', '_self', 5, '', '', '', NULL, 1, '2022-05-10 23:30:56', 1, '2026-04-13 16:29:08', 0, 1728752845331021824, '1728752512726908928,-1');
INSERT INTO `tb_core_function` VALUES (1728752542833623040, 1728752347702018048, '操作日志', '操作日志', 'OPERATE_LOG_LIST', 1728752539486568448, '/log/operate/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752512726908928,1728752539486568448');
INSERT INTO `tb_core_function` VALUES (1728752544486178816, 1728752347702018048, 'menu.organization', '组织', 'ORG', -1, '/org', NULL, 1, 0, 'carbon:user-multiple', '_self', 1, '', '', '', NULL, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:24:08', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752547980034048, 1728752347702018048, '新增', '新增', 'ORG_CHILD_ADD', 1728752697632800768, '/core/org/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752697632800768');
INSERT INTO `tb_core_function` VALUES (1728752549510955008, 1728752347702018048, '列表', '列表', 'PARAM_LIST', 1728752712317059072, '/core/param/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752712317059072');
INSERT INTO `tb_core_function` VALUES (1728752551624884224, 1728752347702018048, 'menu.post', '岗位', 'POST', 1728752544486178816, '/core/post', '/system/post/index', 1, 0, 'carbon:user-service', '_self', 3, NULL, NULL, NULL, NULL, 1, '2022-09-17 15:14:36', 1, '2026-04-13 16:25:14', 0, 1728752845331021824, '1728752544486178816,-1');
INSERT INTO `tb_core_function` VALUES (1728752553889808384, 1728752347702018048, '新增岗位', '新增岗位', 'POST_ADD', 1728752551624884224, '/core/post/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752551624884224');
INSERT INTO `tb_core_function` VALUES (1728752556381224960, 1728752347702018048, '删除岗位', '删除岗位', 'POST_DELETE', 1728752551624884224, '/core/post/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752551624884224');
INSERT INTO `tb_core_function` VALUES (1728752565197651968, 1728752347702018048, '岗位详情', '岗位详情', 'POST_DETAIL', 1728752551624884224, '/core/post/get', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752551624884224');
INSERT INTO `tb_core_function` VALUES (1728752572306997248, 1728752347702018048, '岗位列表', '岗位列表', 'POST_PAGE', 1728752551624884224, '/core/post/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752551624884224');
INSERT INTO `tb_core_function` VALUES (1728752577394688000, 1728752347702018048, '岗位下拉', '岗位下拉', 'POST_SELECT', 1728752767056920576, '/core/post/select', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752580817240064, 1728752347702018048, '编辑岗位', '编辑岗位', 'POST_UPDATE', 1728752551624884224, '/core/post/update', NULL, 0, 0, NULL, '_self', 100, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752551624884224');
INSERT INTO `tb_core_function` VALUES (1728752583459651584, 1728752347702018048, '客户端下拉', '客户端下拉', 'ROLE_CLIENT_SELECT', 1728752728398020608, '/core/client/selectList', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752585988816896, 1728752347702018048, '客户端顶部菜单树', '客户端顶部菜单树', 'ROLE_CLIENT_TOPMENU', 1728752728398020608, '/core/menu/listName', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752588639617024, 1728752347702018048, '菜单树形', '菜单树形', 'ROLE_MENU_TREE', 1728752728398020608, '/core/function/menuTree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752591604989952, 1728752347702018048, '顶级菜单选项', '顶级菜单选项', 'ROLE_TOPMENU', 1728752728398020608, '/core/menu/select', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752593567924224, 1728752347702018048, '顶部菜单ID', '顶部菜单ID', 'ROLE_TOPMENU_ID', 1728752728398020608, '/core/role/topMenuId', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752595866402816, 1728752347702018048, 'menu.sentinel', '限流', 'SENTINEL', 1728752506099908608, 'http://sentinel.jpower.top', NULL, 1, 0, 'iconfont iconicon_exchange', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:49:42', 1, '2026-04-13 16:35:08', 0, 1728752845331021824, '1728752506099908608,-1');
INSERT INTO `tb_core_function` VALUES (1728752597271494656, 1728752347702018048, 'menu.link', '链路', 'SKYWALKING', 1728752516157849600, 'http://skywalking.jpower.top', NULL, 1, 0, 'iconfont icon-iconset0216', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:38:42', 1, '2026-04-13 16:33:42', 0, 1728752845331021824, '1728752516157849600,-1');
INSERT INTO `tb_core_function` VALUES (1728752598496231424, 1728752347702018048, 'menu.app', '应用', 'SPRING-BOOT-ADMIN', 1728752516157849600, 'http://admin.jpower.top', NULL, 1, 0, 'iconfont iconicon_safety', '_blank', 0, '', '', '', NULL, 1, '2021-03-04 00:43:27', 1, '2026-04-13 16:34:05', 0, 1728752845331021824, '1728752516157849600,-1');
INSERT INTO `tb_core_function` VALUES (1728752599901323264, 1728752347702018048, 'menu.system', '系统', 'SYSTEM', -1, '/system', NULL, 1, 0, 'carbon:settings-services', '_self', 3, '', '', '', 1, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:26:20', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752605429415936, 1728752347702018048, 'menu.city', '行政区列表', 'SYSTEM_CITY', 1728752599901323264, '/core/city', '/system/city/index', 1, 0, 'carbon:ibm-cloud-subnets', '_self', 7, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:27:36', 0, 1728752845331021824, '1728752599901323264,-1');
INSERT INTO `tb_core_function` VALUES (1728752607845335040, 1728752347702018048, '删除', '删除', 'SYSTEM_CITY_DELETE', 1728752605429415936, '/core/city/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752605429415936');
INSERT INTO `tb_core_function` VALUES (1728752609959264256, 1728752347702018048, '详情', '详情', 'SYSTEM_CITY_DETAIL', 1728752605429415936, '/core/city/get', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752605429415936');
INSERT INTO `tb_core_function` VALUES (1728752611938975744, 1728752347702018048, '保存', '保存', 'SYSTEM_CITY_SAVE', 1728752605429415936, '/core/city/save', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752605429415936');
INSERT INTO `tb_core_function` VALUES (1728752614065487872, 1728752347702018048, 'menu.client', '客户端列表', 'SYSTEM_CLIENT', 1728752599901323264, '/core/client', '/system/client/index', 1, 0, 'carbon:ibm-cloud-vpc-client-vpn', '_self', 1, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:26:31', 0, 1728752845331021824, '1728752599901323264,-1');
INSERT INTO `tb_core_function` VALUES (1728752616913420288, 1728752347702018048, '保存', '保存', 'SYSTEM_CLIENT_ADD', 1728752614065487872, '/core/client/save', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752614065487872');
INSERT INTO `tb_core_function` VALUES (1728752618784079872, 1728752347702018048, '删除', '删除', 'SYSTEM_CLIENT_DELETE', 1728752614065487872, '/core/client/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752614065487872');
INSERT INTO `tb_core_function` VALUES (1728752620776374272, 1728752347702018048, '保存', '保存', 'SYSTEM_CLIENT_SAVE', 1728752614065487872, '/core/client/save', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752614065487872');
INSERT INTO `tb_core_function` VALUES (1728752623653666816, 1728752347702018048, 'menu.dataScope', '数据权限', 'SYSTEM_DATASCOPE', 1728752468548304896, '/core/dataScope', '/system/dataScope/index', 1, 0, 'carbon:data-set-encryption', '_self', 2, '', '', '', 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:25:47', 0, 1728752845331021824, '1728752468548304896,-1');
INSERT INTO `tb_core_function` VALUES (1728752628695220224, 1728752347702018048, '新增', '新增', 'SYSTEM_DATASCOPE_ADD', 1728752623653666816, '/core/dataScope/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752630628794368, 1728752347702018048, '删除', '删除', 'SYSTEM_DATASCOPE_DELETE', 1728752623653666816, '/core/dataScope/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752632491065344, 1728752347702018048, '详情', '详情', 'SYSTEM_DATASCOPE_DETAIL', 1728752623653666816, '/core/dataScope/queryById', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752634797932544, 1728752347702018048, '数据权限', '数据权限', 'SYSTEM_DATASCOPE_LIST', 1728752728398020608, '/core/dataScope/listByMenuId', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752636916056064, 1728752347702018048, '数据权限ID', '数据权限ID', 'SYSTEM_DATASCOPE_LISTID', 1728752728398020608, '/core/dataScope/listIdByRoleId', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752639038373888, 1728752347702018048, '列表', '列表', 'SYSTEM_DATASCOPE_LISTPAGE', 1728752623653666816, '/core/dataScope/listPage', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752640732872704, 1728752347702018048, '菜单列表', '菜单列表', 'SYSTEM_DATASCOPE_MENU', 1728752623653666816, '/core/dataScope/listDataByParent', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752642410594304, 1728752347702018048, '数据赋权', '数据赋权', 'SYSTEM_DATASCOPE_ROLE', 1728752728398020608, '/core/dataScope/roleDataScope', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752644541300736, 1728752347702018048, '修改', '修改', 'SYSTEM_DATASCOPE_UPDATE', 1728752623653666816, '/core/dataScope/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1728752646332268544, 1728752347702018048, 'menu.dict', '字典列表', 'SYSTEM_DICT', 1728752599901323264, '/core/dict', '/system/dict/index', 1, 0, 'carbon:data-dictionary', '_self', 8, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:27:48', 0, 1728752845331021824, '1728752599901323264,-1');
INSERT INTO `tb_core_function` VALUES (1728752649532522496, 1728752347702018048, '删除字典', '删除字典', 'SYSTEM_DICT_DELETE', 1728752646332268544, '/core/dict/deleteDict', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752651470290944, 1728752347702018048, '字典详情', '字典详情', 'SYSTEM_DICT_DETAIL', 1728752646332268544, '/core/dict/getDict', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752653533888512, 1728752347702018048, '字典列表', '字典列表', 'SYSTEM_DICT_LIST', 1728752646332268544, '/core/dict/listByType', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752655182249984, 1728752347702018048, '字典子级', '字典子级', 'SYSTEM_DICT_LIST_BY_PARENT', 1728752646332268544, '/core/dict/listDictChildList', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752657212293120, 1728752347702018048, '保存字典', '保存字典', 'SYSTEM_DICT_SAVE', 1728752646332268544, '/core/dict/saveDict', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752659615629312, 1728752347702018048, '停用字典', '停用字典', 'SYSTEM_DICT_STOP', 1728752646332268544, '/core/dict/stopDict', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752661452734464, 1728752347702018048, '字典类型树', '字典类型树', 'SYSTEM_DICT_TYPELIST', 1728752646332268544, '/core/dict/dictTypeTree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752663252090880, 1728752347702018048, '新增字典类型', '新增字典类型', 'SYSTEM_DICT_TYPE_ADD', 1728752646332268544, '/core/dict/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752665244385280, 1728752347702018048, '删除字典类型', '删除字典类型', 'SYSTEM_DICT_TYPE_DELETE', 1728752646332268544, '/core/dict/deleteDictType', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752666892746752, 1728752347702018048, '字典类型详情', '字典类型详情', 'SYSTEM_DICT_TYPE_DETAIL', 1728752646332268544, '/core/dict/getDictType', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752668935372800, 1728752347702018048, '修改字典类型', '修改字典类型', 'SYSTEM_DICT_TYPE_UPDATE', 1728752646332268544, '/core/dict/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752646332268544');
INSERT INTO `tb_core_function` VALUES (1728752670466293760, 1728752347702018048, 'menu.file', '文件列表', 'SYSTEM_FILE', 1764842401228152834, '/resource/file', '/resource/file/index', 1, 0, 'carbon:ibm-cloud-vpc-file-storage', '_self', 3, '', '', '', 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:28:29', 0, 1728752845331021824, '1764842401228152834,-1');
INSERT INTO `tb_core_function` VALUES (1728752674559934464, 1728752347702018048, '文件上传', '上传', 'FILE_ADD', -1, '/core/file/upload', NULL, 2, 0, '', '_self', 106, NULL, NULL, NULL, 3, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752676334125056, 1728752347702018048, '批量删除', '批量删除', 'SYSTEM_FILE_DELETE', 1728752670466293760, '/core/file/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (1728752678917816320, 1728752347702018048, '文件详情', '文件详情', 'SYSTEM_FILE_DETAIL', 1728752670466293760, '/core/file/get', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (1728752680771698688, 1728752347702018048, '文件列表', '文件列表', 'SYSTEM_FILE_LIST', 1728752670466293760, '/core/file/listPage', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (1728752682763993088, 1728752347702018048, '修改文件', '修改文件', 'SYSTEM_FILE_UPDATE', 1728752670466293760, '/core/file/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (1728752684378800128, 1728752347702018048, 'menu.function', '功能列表', 'SYSTEM_FUNCTION', 1728752599901323264, '/core/function', '/system/function/index', 1, 0, 'carbon:menu', '_self', 5, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:26:57', 0, 1728752845331021824, '1728752599901323264,-1');
INSERT INTO `tb_core_function` VALUES (1728752686949908480, 1728752347702018048, '新增', '新增', 'SYSTEM_FUNCTION_ADD', 1728752684378800128, '/core/function/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752688317251584, 1728752347702018048, '删除', '删除', 'SYSTEM_FUNCTION_DELETE', 1728752684378800128, '/core/function/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752690909331456, 1728752347702018048, '功能点同步', '同步', 'SYSTEM_FUNCTION_GENERATE', 1728752684378800128, '/core/function/generate', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752692343783424, 1728752347702018048, '菜单开关', '同步', 'SYSTEM_FUNCTION_HIDE', 1728752684378800128, '/core/function/hide', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752694231220224, 1728752347702018048, '菜单树形', '菜单树形', 'SYSTEM_FUNCTION_MENU', 1728752684378800128, '/core/function/menuTree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752695665672192, 1728752347702018048, '修改', '修改', 'SYSTEM_FUNCTION_UPDATE', 1728752684378800128, '/core/function/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1728752697632800768, 1728752347702018048, 'menu.department', '部门列表', 'SYSTEM_ORG', 1728752544486178816, '/core/org', '/system/org/index', 1, 0, 'carbon:logical-partition', '_self', 2, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:24:46', 0, 1728752845331021824, '1728752544486178816,-1');
INSERT INTO `tb_core_function` VALUES (1728752700317155328, 1728752347702018048, '下级部门', '下级部门', 'SYSTEM_ORGCHILDER_LIST', 1728752697632800768, '/core/org/listLazyByParent', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752697632800768');
INSERT INTO `tb_core_function` VALUES (1728752704528236544, 1728752347702018048, '删除', '删除', 'SYSTEM_ORG_DELETE', 1728752697632800768, '/core/org/deleteStatus', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752697632800768');
INSERT INTO `tb_core_function` VALUES (1728752706197569536, 1728752347702018048, '树形部门', '树形部门', 'SYSTEM_ORG_TREE', 1728752697632800768, '/core/org/tree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752697632800768');
INSERT INTO `tb_core_function` VALUES (1728752708013703168, 1728752347702018048, '树形列表', '树形列表', 'SYSTEM_ORG_TREELIST', 1728752697632800768, '/core/org/listLazy', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752697632800768');
INSERT INTO `tb_core_function` VALUES (1728752709712396288, 1728752347702018048, '编辑', '编辑', 'SYSTEM_ORG_UPDATE', 1728752697632800768, '/core/org/update', NULL, 0, 0, NULL, '_self', 40, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752697632800768');
INSERT INTO `tb_core_function` VALUES (1728752712317059072, 1728752347702018048, 'menu.params', '参数列表', 'SYSTEM_PARAMS', 1728752599901323264, '/core/param', '/system/param/index', 1, 0, 'carbon:parameter', '_self', 6, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:27:16', 0, 1728752845331021824, '1728752599901323264,-1');
INSERT INTO `tb_core_function` VALUES (1728752716112904192, 1728752347702018048, '新增', '新增', 'SYSTEM_PARAMS_ADD', 1728752712317059072, '/core/param/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752712317059072');
INSERT INTO `tb_core_function` VALUES (1728752721745854464, 1728752347702018048, '删除', '删除', 'SYSTEM_PARAMS_DELETE', 1728752712317059072, '/core/param/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752712317059072');
INSERT INTO `tb_core_function` VALUES (1728752723910115328, 1728752347702018048, '详情', '详情', 'SYSTEM_PARAMS_DETAIL', 1728752712317059072, '/core/param/queryById', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752712317059072');
INSERT INTO `tb_core_function` VALUES (1728752726028238848, 1728752347702018048, '编辑', '编辑', 'SYSTEM_PARAMS_UPDATE', 1728752712317059072, '/core/param/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752712317059072');
INSERT INTO `tb_core_function` VALUES (1728752728398020608, 1728752347702018048, 'menu.role', '角色列表', 'SYSTEM_ROLE', 1728752468548304896, '/core/role', '/system/role/index', 1, 0, 'carbon:user-role', '_self', 4, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:26:04', 0, 1728752845331021824, '1728752468548304896,-1');
INSERT INTO `tb_core_function` VALUES (1728752731355004928, 1728752347702018048, '新增', '新增', 'SYSTEM_ROLE_ADD', 1728752728398020608, '/core/role/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752733187915776, 1728752347702018048, '角色新增用户', '角色新增用户', 'SYSTEM_ROLE_ADDUSER', 1728752728398020608, '/core/user/addRoleUser', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752734903386112, 1728752347702018048, '菜单资源', '菜单资源', 'SYSTEM_ROLE_BUT', 1728752728398020608, '/core/function/listButByMenu', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752737277362176, 1728752347702018048, '删除', '删除', 'SYSTEM_ROLE_DELETE', 1728752728398020608, '/core/role/deleteStatus', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752738820866048, 1728752347702018048, '角色去除用户', '角色去除用户', 'SYSTEM_ROLE_DELUSER', 1728752728398020608, '/core/user/deleteRoleUser', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752741018681344, 1728752347702018048, '树形角色列表', '树形角色列表', 'SYSTEM_ROLE_LIST_TREE', 1728752728398020608, '/core/role/listTree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752742557990912, 1728752347702018048, '树形部门', '树形部门', 'SYSTEM_ROLE_ORG', 1728752728398020608, '/core/org/tree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752744407678976, 1728752347702018048, '角色权限', '角色权限', 'SYSTEM_ROLE_SELECT_URL', 1728752728398020608, '/core/function/queryUrlIdByRole', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752746290921472, 1728752347702018048, '修改', '修改', 'SYSTEM_ROLE_UPDATE', 1728752728398020608, '/core/role/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752748673286144, 1728752347702018048, '设置权限', '设置权限', 'SYSTEM_ROLE_UPDATEFUNCTION', 1728752728398020608, '/core/role/addFunction', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752750640414720, 1728752347702018048, '角色用户列表', '角色用户列表', 'SYSTEM_ROLE_USER', 1728752728398020608, '/core/user/listByRole', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1728752752674652160, 1728752347702018048, 'menu.tenantManagement', '租户管理', 'SYSTEM_TENANT', 1728752787206356992, '/core/tenant', '/system/tenant/index', 1, 0, 'carbon:word-cloud', '_self', 0, '', '', '', 1, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:23:52', 0, 1728752845331021824, '1728752787206356992,-1');
INSERT INTO `tb_core_function` VALUES (1728752754411094016, 1728752347702018048, '新增租户', '新增租户', 'SYSTEM_TENANT_ADD', 1728752752674652160, '/core/tenant/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160');
INSERT INTO `tb_core_function` VALUES (1728752755770048512, 1728752347702018048, '删除租户', '删除租户', 'SYSTEM_TENANT_DELETE', 1728752752674652160, '/core/tenant/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160');
INSERT INTO `tb_core_function` VALUES (1728752757401632768, 1728752347702018048, '域名查询租户', '域名查询租户', 'SYSTEM_TENANT_DOMAIN', -1, '/core/tenant/queryByDomain', NULL, 2, 0, '', '_self', 104, '', '', '', 1, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752760216010752, 1728752347702018048, '授权配置', '授权配置', 'SYSTEM_TENANT_SETTING', 1728752752674652160, '/core/tenant/setting', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160');
INSERT INTO `tb_core_function` VALUES (1728752761784680448, 1728752347702018048, '修改租户', '修改租户', 'SYSTEM_TENANT_UPDATE', 1728752752674652160, '/core/tenant/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160');
INSERT INTO `tb_core_function` VALUES (1728752767056920576, 1728752347702018048, 'menu.user', '用户列表', 'SYSTEM_USER', 1728752544486178816, '/core/user', '/system/user/index', 1, 0, 'carbon:user', '_self', 3, NULL, NULL, NULL, 2, 1, '2021-03-03 22:33:41', 1, '2026-04-13 16:25:01', 0, 1728752845331021824, '1728752544486178816,-1');
INSERT INTO `tb_core_function` VALUES (1728752769846132736, 1728752347702018048, '新增用户', '新增用户', 'SYSTEM_USER_ADD', 1728752767056920576, '/core/user/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752771544825856, 1728752347702018048, '删除用户', '删除用户', 'SYSTEM_USER_DELETE', 1728752767056920576, '/core/user/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752773285462016, 1728752347702018048, '模板下载', '模板下载', 'SYSTEM_USER_DOWNLOADTEMPLATE', 1728752767056920576, '/core/user/downloadTemplate', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752775151927296, 1728752347702018048, '导出用户', '导出用户', 'SYSTEM_USER_EXPORTUSER', 1728752767056920576, '/core/user/exportUser', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752777530097664, 1728752347702018048, '导入用户', '导入用户', 'SYSTEM_USER_IMPORTUSER', 1728752767056920576, '/core/user/importUser', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752779589500928, 1728752347702018048, '树形部门', '树形部门', 'SYSTEM_USER_ORG', 1728752767056920576, '/core/org/tree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752781363691520, 1728752347702018048, '重置密码', '重置密码', 'SYSTEM_USER_RESETPASSWORD', 1728752767056920576, '/core/user/resetPassword', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752782907195392, 1728752347702018048, '修改用户', '修改用户', 'SYSTEM_USER_UPDATE', 1728752767056920576, '/core/user/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752785151148032, 1728752347702018048, '设置角色', '设置角色', 'SYSTEM_USER_UPDATEROLE', 1728752767056920576, '/core/user/addRole', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752787206356992, 1728752347702018048, 'menu.tenant', '租户', 'TENANT', -1, '/tenant', NULL, 1, 0, 'carbon:cloud-services', '_self', 0, '', '', '', 1, 1, '2021-03-03 22:33:41', 1, '2026-04-13 15:01:43', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752789169291264, 1728752347702018048, '租户列表', '租户列表', 'TENANT_LIST', 1728752752674652160, '/core/tenant/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160');
INSERT INTO `tb_core_function` VALUES (1728752790679240704, 1728752347702018048, '租户下拉', '租户下拉', 'TENANT_SELECT', -1, '/core/tenant/selectors', NULL, 2, 0, NULL, '_self', 100, NULL, NULL, NULL, NULL, 1, '2022-10-27 19:59:56', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752807376764928, 1728752347702018048, '顶部菜单', '顶部菜单', 'TOP_MENU', -1, '/core/menu/roleMenu', NULL, 2, 0, NULL, '_self', 99, NULL, NULL, NULL, NULL, 1, '2022-10-27 19:14:51', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752809180315648, 1728752347702018048, '修改登录人信息', '修改登录人信息', 'UPDATE_LOGIN', -1, '/core/user/updateLogin', NULL, 0, 0, '', '_self', 50, '', '', '', NULL, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752811646566400, 1728752347702018048, '修改密码', '修改密码', 'UPDATE_PASSWORD', -1, '/core/user/updatePassword', NULL, 0, 0, NULL, '_self', 50, NULL, NULL, NULL, 1, 1, '2021-03-03 22:33:41', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1728752815874424832, 1728752347702018048, '用户列表', '用户列表', 'USER_LIST', 1728752767056920576, '/core/user/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752817375985664, 1728752347702018048, '踢下线', '踢下线', 'USER_OFFLINE', 1728752767056920576, '/core/user/offline', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752819838042112, 1728752347702018048, '用户在线信息', '用户在线信息', 'USER_ONLINE', 1728752767056920576, '/core/user/online', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1728752821935194112, 1728752347702018048, '角色树形', '角色树形', 'USER_ROLE_TREE', 1728752767056920576, '/core/role/tree', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2023-04-23 15:36:55', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752767056920576');
INSERT INTO `tb_core_function` VALUES (1764842401228152834, 1728752347702018048, 'menu.resource', '资源', 'RESOURCE', -1, '/resource', NULL, 1, 0, 'carbon:layers', '_self', 4, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:36:32', 1, '2026-04-13 16:28:01', 0, 1728752845331021824, '-1');
INSERT INTO `tb_core_function` VALUES (1764843053698277377, 1728752347702018048, 'menu.sms', 'SMS', 'SMS', 1764842401228152834, '/resource/sms', '/resource/sms/index', 1, 0, 'carbon:send', '_self', 1, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:39:08', 1, '2026-04-13 16:28:11', 0, 1728752845331021824, '1764842401228152834,-1');
INSERT INTO `tb_core_function` VALUES (1764846846288617473, 1728752347702018048, '菜单按钮树形', '菜单按钮树形', 'SYSTEM_FUNCTION_MENUBTN', 1728752684378800128, '/core/function/treeMenuTypeByClientId', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1764846846288617474, 1728752347702018048, '设置层级', '设置层级', 'SYSTEM_FUNCTION_HIERARCHY', 1728752684378800128, '/core/function/saveHierarchy', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752599901323264,1728752684378800128');
INSERT INTO `tb_core_function` VALUES (1764846846292811778, 1728752347702018048, '树形按钮', '树形按钮', 'SYSTEM_ROLE_BUT_TREE', 1728752728398020608, '/core/function/treeButByMenu', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608');
INSERT INTO `tb_core_function` VALUES (1764846846305394690, 1728752347702018048, '复制', '复制', 'SYSTEM_DATASCOPE_COPY', 1728752623653666816, '/core/dataScope/copy', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752623653666816');
INSERT INTO `tb_core_function` VALUES (1764846846305394691, 1728752347702018048, '删除', '删除', 'SMS_DEL', 1764843053698277377, '/sms/delete', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1764843053698277377');
INSERT INTO `tb_core_function` VALUES (1764846846313783297, 1728752347702018048, '新增', '新增', 'SMS_ADD', 1764843053698277377, '/sms/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1764843053698277377');
INSERT INTO `tb_core_function` VALUES (1764846846313783298, 1728752347702018048, '编辑', '编辑', 'SMS_UPDATE', 1764843053698277377, '/sms/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1764843053698277377');
INSERT INTO `tb_core_function` VALUES (1764846846313783299, 1728752347702018048, '列表', '列表', 'SMS_LIST', 1764843053698277377, '/sms/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 10:54:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1764843053698277377');
INSERT INTO `tb_core_function` VALUES (1764849364200611842, 1728752347702018048, '接口资源', '接口资源', 'ROLE_INTERFACE_LIST', 1728752748673286144, '/core/function/listInterface', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 11:04:12', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752468548304896,1728752728398020608,1728752748673286144');
INSERT INTO `tb_core_function` VALUES (1764952105904267265, 1728752347702018048, '调试', '调试', 'SMS_TEST', 1764843053698277377, '/sms/test', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-03-05 17:52:28', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1764843053698277377');
INSERT INTO `tb_core_function` VALUES (1782695353636618241, 1728752347702018048, 'menu.oss', 'OSS', 'OSS', 1764842401228152834, '/resource/oss', '/resource/oss/index', 1, 0, 'carbon:volume-file-storage', '_self', 2, NULL, NULL, NULL, NULL, 1, '2024-04-23 16:57:48', 1, '2026-04-13 16:28:20', 0, 1728752845331021824, '1764842401228152834,-1');
INSERT INTO `tb_core_function` VALUES (1782700222611193857, 1728752347702018048, '修改租户配置', '修改租户配置', 'TENANT_UPDATE_CONFIG', 1728752752674652160, '/core/tenant/updateConfig/{id}', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-04-23 17:17:09', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160');
INSERT INTO `tb_core_function` VALUES (1782700222611193858, 1728752347702018048, '新增', '新增', 'SYSTEM_ORG_ADD', 1728752697632800768, '/core/org/add', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-04-23 17:17:09', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752544486178816,1728752697632800768');
INSERT INTO `tb_core_function` VALUES (1782700222615388161, 1728752347702018048, '更新', '更新', 'OSS_UPDATE', 1782695353636618241, '/oss/update', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-04-23 17:17:09', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1782695353636618241');
INSERT INTO `tb_core_function` VALUES (1782700222615388162, 1728752347702018048, '删除', '删除', 'OSS_DELETE', 1782695353636618241, '/oss/delete/{ids}', NULL, 0, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-04-23 17:17:09', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1782695353636618241');
INSERT INTO `tb_core_function` VALUES (1782700222615388163, 1728752347702018048, '新增', '新增', 'OSS_ADD', 1782695353636618241, '/oss/add', NULL, 0, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2024-04-23 17:17:09', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1782695353636618241');
INSERT INTO `tb_core_function` VALUES (1782700222615388164, 1728752347702018048, '列表', '列表', 'OSS_LIST', 1782695353636618241, '/oss/list', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-04-23 17:17:09', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1782695353636618241');
INSERT INTO `tb_core_function` VALUES (1782700222804131841, 1728752347702018048, '查询租户配置', '查询租户配置', 'TENANT_CONFIG', 1782700222611193857, '/core/tenant/config', NULL, 2, 0, NULL, '_self', NULL, NULL, NULL, NULL, NULL, 1, '2024-04-23 17:17:09', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1728752787206356992,1728752752674652160,1782700222611193857');
INSERT INTO `tb_core_function` VALUES (1782942278277402626, 1728752347702018048, '上传类型', '上传类型', 'FILE_STORAGE_TYPE', 1782944188829011970, '/core/file/storageType', NULL, 2, 0, NULL, '_self', 0, NULL, NULL, NULL, NULL, 1, '2024-04-24 09:18:59', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1728752670466293760,1782944188829011970');
INSERT INTO `tb_core_function` VALUES (1782944188829011970, 1728752347702018048, '文件上传', '文件上传', 'SYSTEM_FILE_ADD', 1728752670466293760, '/core/file/upload', NULL, 0, 0, NULL, '_self', 1, NULL, NULL, NULL, NULL, 1, '2024-04-24 09:26:35', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1,1764842401228152834,1728752670466293760');
INSERT INTO `tb_core_function` VALUES (1782979167181602817, 1728752347702018048, '文件外链', '文件外链', 'FILE_URL', -1, '/core/file/url/{base}', NULL, 2, 0, NULL, '_self', 107, NULL, NULL, NULL, NULL, 1, '2024-04-24 11:45:34', 1, '2026-04-06 14:35:35', 0, 1728752845331021824, '-1');

-- ----------------------------
-- Table structure for tb_core_function_menu
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_function_menu`;
CREATE TABLE `tb_core_function_menu`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `function_id` bigint(0) NOT NULL COMMENT '功能ID',
  `menu_id` bigint(0) NOT NULL COMMENT '菜单ID',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `function_id_fk`(`function_id`) USING BTREE,
  INDEX `menu_id_fk`(`menu_id`) USING BTREE,
  CONSTRAINT `tb_core_function_menu_ibfk_1` FOREIGN KEY (`function_id`) REFERENCES `tb_core_function` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `tb_core_function_menu_ibfk_2` FOREIGN KEY (`menu_id`) REFERENCES `tb_core_top_menu` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '功能菜单顶级菜单关联表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_function_menu
-- ----------------------------
INSERT INTO `tb_core_function_menu` VALUES (1728752827031273472, 1728752544486178816, 1728753037014908928, 1, '2022-10-27 00:47:37', 1, '2023-11-26 12:30:17', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1728752829493329920, 1728752468548304896, 1728753037014908928, 1, '2022-10-27 00:47:37', 1, '2023-11-26 12:30:17', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1728752830302830592, 1728752506099908608, 1728753042182291456, 1, '2022-10-27 19:08:34', 1, '2023-11-26 12:30:18', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1728752833800880128, 1728752510478761984, 1728753042182291456, 1, '2022-10-27 19:08:34', 1, '2023-11-26 12:30:18', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1728752834979479552, 1728752512726908928, 1728753044619182080, 1, '2022-10-27 19:11:49', 1, '2023-11-26 12:30:19', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1728752838708215808, 1728752516157849600, 1728753044619182080, 1, '2022-10-27 19:11:49', 1, '2023-11-26 12:30:19', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445610643458, 1728752544486178816, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445610643459, 1728752468548304896, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445610643460, 1728752599901323264, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445610643461, 1764842401228152834, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445614837762, 1728752512726908928, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445614837763, 1728752516157849600, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445614837764, 1728752506099908608, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782691445619032065, 1728752510478761984, 1728753034091479040, 1, '2024-04-23 16:42:16', 1, '2024-04-23 16:42:16', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782694272441516034, 1728752599901323264, 1728753039409856512, 1, '2024-04-23 16:53:30', 1, '2024-04-23 16:53:30', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782694272441516035, 1764842401228152834, 1728753039409856512, 1, '2024-04-23 16:53:30', 1, '2024-04-23 16:53:30', 0, 1728752845331021824);
INSERT INTO `tb_core_function_menu` VALUES (1782694272441516036, 1728752512726908928, 1728753039409856512, 1, '2024-04-23 16:53:30', 1, '2024-04-23 16:53:30', 0, 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_org
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_org`;
CREATE TABLE `tb_core_org`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '组织机构编码',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '组织机构名称',
  `parent_id` bigint(0) NULL DEFAULT -1 COMMENT '父级ID',
  `ancestor_id` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '祖级ID',
  `icon` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '图标',
  `sort` int(0) NULL DEFAULT 0 COMMENT '排序',
  `head_name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '负责人姓名',
  `head_phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '负责人电话',
  `head_email` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '负责人邮箱',
  `contact_name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '联系人姓名',
  `contact_phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '联系人电话',
  `contact_email` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '联系人邮箱',
  `address` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '地址',
  `type` int(0) NULL DEFAULT 0 COMMENT '机构类型',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT '000000' COMMENT '租户编码',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `code_index`(`code`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '部门表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_org
-- ----------------------------
INSERT INTO `tb_core_org` VALUES (1728752845331021824, '000000', '牛逼科技', -1, '-1', NULL, 0, NULL, NULL, NULL, '公司老大', '15011071102', NULL, NULL, 1, NULL, 1, '2021-03-03 22:33:52', 1, '2026-04-06 21:05:01', 0, '000000', 1728752845331021824);
INSERT INTO `tb_core_org` VALUES (1728752862460559360, 'programmer', '程序员部门', 1728752845331021824, '1728752845331021824,-1', NULL, 0, '', '', '', '秃顶老大', '13912011200', '', '', 2, '', 1, '2021-03-03 22:33:52', 1, '2026-04-06 21:12:42', 0, '000000', 1728752845331021824);
INSERT INTO `tb_core_org` VALUES (1728752863471386624, 'TEST', '人事部门', 1728752845331021824, '1728752845331021824,-1', NULL, 0, '', '', '', '老大手下', '15011011001', '', '', 2, '', 1, '2021-03-03 22:33:52', 1, '2026-04-06 21:12:53', 0, '000000', 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_param
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_param`;
CREATE TABLE `tb_core_param`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参数code',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '参数名称',
  `value` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参数值',
  `note` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `create_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `code_index`(`code`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '系统参数表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_param
-- ----------------------------
INSERT INTO `tb_core_param` VALUES (95760868872000101, 'JPOWER_IS_FORGET_PASSWORD', '是否开启忘记密码', 'true', NULL, -1, '2026-04-14 21:15:29', -1, '2026-04-14 21:15:29', 0, NULL);
INSERT INTO `tb_core_param` VALUES (1728752864696123392, 'JPOWER_IS_ACTIVATION', '新增用户默认是否激活', '1', '注册用户默认是否激活：1代表是，0代表否', 1, '2021-03-03 22:33:47', 1, '2023-11-26 12:29:36', 0, 1728752845331021824);
INSERT INTO `tb_core_param` VALUES (1728752866197684224, 'JPOWER_IS_REGISTER', '是否开启注册', 'true', '是否开启注册', 1, '2022-06-08 16:05:14', 1, '2026-04-14 21:14:45', 0, NULL);
INSERT INTO `tb_core_param` VALUES (1728752867351117824, 'JPOWER_USER_DEFAULT_PASSWORD', '用户默认登录密码', '123456', '系统用户默认登录密码', 1, '2021-03-03 22:33:47', 1, '2023-11-26 12:29:36', 0, 1728752845331021824);
INSERT INTO `tb_core_param` VALUES (1728752868500357120, 'REGISTER_ROLE', '注册用户角色ID', '2', '注册用户角色ID', 1, '2022-06-08 16:10:18', 1, '2026-04-14 21:14:57', 0, NULL);

-- ----------------------------
-- Table structure for tb_core_post
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_post`;
CREATE TABLE `tb_core_post`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '岗位编码',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '岗位名称',
  `type` int(0) NULL DEFAULT NULL COMMENT '岗位类型 字典：POST_TYPE',
  `sort` int(0) NULL DEFAULT NULL COMMENT '排序',
  `describe` varchar(556) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '岗位描述',
  `condition` varchar(556) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '上岗条件',
  `create_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `status` tinyint(1) NULL DEFAULT 1 COMMENT '是否启用 字典：YN01',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT '000000' COMMENT '租户编码',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '岗位表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_post
-- ----------------------------
INSERT INTO `tb_core_post` VALUES (1728752869339217920, 'JAVA', 'JAVA', 3, 1, '会写JAVA得程序员', '会JAVA', 1, '2022-09-17 16:01:52', 1, '2026-02-22 22:26:18', 1, 0, 1728752845331021824, '000000');
INSERT INTO `tb_core_post` VALUES (1728752871381843968, 'CS', '测试', 3, 3, '测试程序是否正常', '会测试', 1, '2022-09-17 16:02:39', 1, '2026-04-06 22:34:28', 0, 0, 1728752845331021824, '000000');

-- ----------------------------
-- Table structure for tb_core_role
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_role`;
CREATE TABLE `tb_core_role`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `alias` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '角色别名',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '角色名称',
  `parent_id` bigint(0) NULL DEFAULT -1 COMMENT '上级ID',
  `icon_url` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '图标地址',
  `is_sys_role` int(0) NULL DEFAULT 1 COMMENT '是否系统角色 0:否 1:是',
  `ancestor_id` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '祖级ID',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `sort` int(0) NULL DEFAULT NULL COMMENT '排序',
  `create_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT -1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT '000000' COMMENT '租户编码',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '角色表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_role
-- ----------------------------
INSERT INTO `tb_core_role` VALUES (1, 'root', '超级管理员', -1, NULL, 1, '-1', '这是系统内置角色，不要删除，会影响功能', 1, 1, '2021-03-03 22:34:00', 1, '2023-11-26 12:29:33', 0, '000000', 1728752845331021824);
INSERT INTO `tb_core_role` VALUES (2, 'anonymous', '匿名用户', -1, NULL, 1, '-1', '这是系统内置角色，不要删除，会影响功能', 1, 1, '2021-03-03 22:34:00', 1, '2023-11-26 12:29:33', 0, '000000', 1728752845331021824);
INSERT INTO `tb_core_role` VALUES (1728752872212316160, 'ADMIN', '管理员', 1, NULL, 0, '-1,1', NULL, 0, 1, '2022-09-16 16:53:57', 1, '2023-11-26 12:29:38', 0, '000000', 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_role_data
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_role_data`;
CREATE TABLE `tb_core_role_data`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `role_id` bigint(0) NOT NULL COMMENT '角色ID',
  `data_id` bigint(0) NOT NULL COMMENT '数据权限ID',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `core_dict_type`(`role_id`, `data_id`) USING BTREE,
  INDEX `data_id_fk`(`data_id`) USING BTREE,
  CONSTRAINT `tb_core_role_data_ibfk_1` FOREIGN KEY (`data_id`) REFERENCES `tb_core_data_scope` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `tb_core_role_data_ibfk_2` FOREIGN KEY (`role_id`) REFERENCES `tb_core_role` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '角色数据权限关联表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_role_data
-- ----------------------------
INSERT INTO `tb_core_role_data` VALUES (95335400347000114, 1, 1728752351065849856, 1, '2026-04-09 23:04:20', 1, '2026-04-09 23:04:20', NULL, 0);
INSERT INTO `tb_core_role_data` VALUES (95335400348000177, 1, 1728752352655491072, 1, '2026-04-09 23:04:20', 1, '2026-04-09 23:04:20', NULL, 0);

-- ----------------------------
-- Table structure for tb_core_role_function
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_role_function`;
CREATE TABLE `tb_core_role_function`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `role_id` bigint(0) NOT NULL COMMENT '角色ID',
  `function_id` bigint(0) NOT NULL COMMENT '菜单ID',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `core_dict_type`(`role_id`, `function_id`) USING BTREE,
  INDEX `role_function_id_fk`(`function_id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '角色菜单表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_role_function
-- ----------------------------
INSERT INTO `tb_core_role_function` VALUES (95248970217000123, 95248970040000127, 1728752485220663296, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970220000140, 95248970040000127, 1728752488563523584, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970222000102, 95248970040000127, 1728752498541772800, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970223000134, 95248970040000127, 1728752498541772801, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970224000134, 95248970040000127, 1728752501008023552, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970225000166, 95248970040000127, 1728752674559934464, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970225010180, 95248970040000127, 1728752757401632768, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970226000163, 95248970040000127, 1728752790679240704, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970227000110, 95248970040000127, 1728752807376764928, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970227010104, 95248970040000127, 1728752809180315648, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970228000153, 95248970040000127, 1728752811646566400, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95248970228010112, 95248970040000127, 1782979167181602817, 1, '2026-04-08 23:03:50', 1, '2026-04-08 23:03:50', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082171000156, 95249082022000128, 1728752485220663296, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082171010137, 95249082022000128, 1728752488563523584, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082172000185, 95249082022000128, 1728752498541772800, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082172010193, 95249082022000128, 1728752498541772801, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082173000132, 95249082022000128, 1728752501008023552, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082174000101, 95249082022000128, 1728752674559934464, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082174010127, 95249082022000128, 1728752757401632768, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082174020158, 95249082022000128, 1728752790679240704, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082175000137, 95249082022000128, 1728752807376764928, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082175010190, 95249082022000128, 1728752809180315648, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082176000165, 95249082022000128, 1728752811646566400, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (95249082176010145, 95249082022000128, 1782979167181602817, 1, '2026-04-08 23:05:42', 1, '2026-04-08 23:05:42', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107584, 1728752872212316160, 1728752616913420288, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107585, 1728752872212316160, 1728752634797932544, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107586, 1728752872212316160, 1728752583459651584, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107587, 1728752872212316160, 1728752556381224960, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107590, 1728752872212316160, 1728752494343274496, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107591, 1728752872212316160, 1728752482834104320, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107592, 1728752872212316160, 1728752782907195392, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107593, 1728752872212316160, 1728752781363691520, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107594, 1728752872212316160, 1728752475166916608, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107595, 1728752872212316160, 1728752742557990912, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107596, 1728752872212316160, 1728752692343783424, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107597, 1728752872212316160, 1728752695665672192, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107598, 1728752872212316160, 1728752688317251584, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107599, 1728752872212316160, 1728752708013703168, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107600, 1728752872212316160, 1728752663252090880, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107601, 1728752872212316160, 1728752655182249984, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107602, 1728752872212316160, 1728752657212293120, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107603, 1728752872212316160, 1728752682763993088, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107604, 1728752872212316160, 1728752674559934464, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107605, 1728752872212316160, 1728752666892746752, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107606, 1728752872212316160, 1728752628695220224, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107607, 1728752872212316160, 1728752620776374272, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107608, 1728752872212316160, 1728752636916056064, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107609, 1728752872212316160, 1728752547980034048, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107610, 1728752872212316160, 1728752572306997248, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107613, 1728752872212316160, 1728752817375985664, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107614, 1728752872212316160, 1728752807376764928, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107615, 1728752872212316160, 1728752779589500928, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107616, 1728752872212316160, 1728752496788553728, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107617, 1728752872212316160, 1728752731355004928, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107618, 1728752872212316160, 1728752744407678976, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107619, 1728752872212316160, 1728752741018681344, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107620, 1728752872212316160, 1728752737277362176, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107621, 1728752872212316160, 1728752738820866048, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107622, 1728752872212316160, 1728752700317155328, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107623, 1728752872212316160, 1728752709712396288, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107624, 1728752872212316160, 1728752704528236544, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107625, 1728752872212316160, 1728752659615629312, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107626, 1728752872212316160, 1728752649532522496, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107627, 1728752872212316160, 1728752680771698688, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107628, 1728752872212316160, 1728752630628794368, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107629, 1728752872212316160, 1728752618784079872, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107630, 1728752872212316160, 1728752632491065344, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107631, 1728752872212316160, 1728752593567924224, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107632, 1728752872212316160, 1728752591604989952, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107633, 1728752872212316160, 1728752580817240064, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107634, 1728752872212316160, 1728752611938975744, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107635, 1728752872212316160, 1728752607845335040, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107636, 1728752872212316160, 1728752609959264256, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107637, 1728752872212316160, 1728752553889808384, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107638, 1728752872212316160, 1728752549510955008, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107639, 1728752872212316160, 1728752821935194112, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107640, 1728752872212316160, 1728752577394688000, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107641, 1728752872212316160, 1728752565197651968, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107644, 1728752872212316160, 1728752790679240704, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107645, 1728752872212316160, 1728752542833623040, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107646, 1728752872212316160, 1728752819838042112, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107648, 1728752872212316160, 1728752488563523584, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107649, 1728752872212316160, 1728752477540892672, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107650, 1728752872212316160, 1728752777530097664, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107651, 1728752872212316160, 1728752769846132736, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107652, 1728752872212316160, 1728752773285462016, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107653, 1728752872212316160, 1728752733187915776, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107654, 1728752872212316160, 1728752723910115328, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107655, 1728752872212316160, 1728752721745854464, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107656, 1728752872212316160, 1728752473178816512, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107657, 1728752872212316160, 1728752748673286144, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107658, 1728752872212316160, 1728752746290921472, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107659, 1728752872212316160, 1728752694231220224, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107660, 1728752872212316160, 1728752690909331456, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107661, 1728752872212316160, 1728752686949908480, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107662, 1728752872212316160, 1728752640732872704, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107663, 1728752872212316160, 1728752642410594304, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107664, 1728752872212316160, 1728752644541300736, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107665, 1728752872212316160, 1728752639038373888, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107666, 1728752872212316160, 1728752585988816896, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107667, 1728752872212316160, 1728752588639617024, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107670, 1728752872212316160, 1728752815874424832, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107671, 1728752872212316160, 1728752809180315648, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107672, 1728752872212316160, 1728752811646566400, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107673, 1728752872212316160, 1728752485220663296, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107674, 1728752872212316160, 1728752481009582080, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107675, 1728752872212316160, 1728752785151148032, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107676, 1728752872212316160, 1728752503692378112, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107677, 1728752872212316160, 1728752501008023552, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107678, 1728752872212316160, 1728752775151927296, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107679, 1728752872212316160, 1728752498541772800, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107680, 1728752872212316160, 1728752771544825856, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107681, 1728752872212316160, 1728752734903386112, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107682, 1728752872212316160, 1728752726028238848, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107683, 1728752872212316160, 1728752750640414720, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107684, 1728752872212316160, 1728752716112904192, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107685, 1728752872212316160, 1728752706197569536, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107686, 1728752872212316160, 1728752665244385280, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107687, 1728752872212316160, 1728752661452734464, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107688, 1728752872212316160, 1728752653533888512, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107689, 1728752872212316160, 1728752651470290944, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107690, 1728752872212316160, 1728752676334125056, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107691, 1728752872212316160, 1728752678917816320, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107692, 1728752872212316160, 1728752668935372800, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107693, 1728752872212316160, 1764846846292811778, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107694, 1728752872212316160, 1764846846288617473, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107695, 1728752872212316160, 95141176549000194, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107696, 1728752872212316160, 1728752544486178816, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107697, 1728752872212316160, 1728752697632800768, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107698, 1728752872212316160, 1728752767056920576, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107699, 1728752872212316160, 1728752551624884224, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107700, 1728752872212316160, 1728752468548304896, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107701, 1728752872212316160, 1728752623653666816, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107702, 1728752872212316160, 1728752728398020608, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107703, 1728752872212316160, 1728752599901323264, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107704, 1728752872212316160, 1728752614065487872, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107706, 1728752872212316160, 1728752684378800128, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107707, 1728752872212316160, 1728752712317059072, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107708, 1728752872212316160, 1728752605429415936, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107709, 1728752872212316160, 1728752646332268544, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107710, 1728752872212316160, 1728752670466293760, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107711, 1728752872212316160, 1728752512726908928, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107712, 1728752872212316160, 1728752539486568448, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107713, 1728752872212316160, 1728752491759583232, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042243651447107714, 1728752872212316160, 1764842401228152834, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855936, 95206319496000128, 95141176549000194, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855937, 95206319496000128, 1728752620776374272, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855938, 95206319496000128, 1728752616913420288, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855939, 95206319496000128, 1728752618784079872, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855940, 95206319496000128, 1728752549510955008, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855948, 95206319496000128, 1728752790679240704, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855949, 95206319496000128, 1728752809180315648, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855950, 95206319496000128, 1728752811646566400, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855952, 95206319496000128, 1728752807376764928, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855953, 95206319496000128, 1728752488563523584, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855954, 95206319496000128, 1728752485220663296, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855955, 95206319496000128, 1728752757401632768, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855956, 95206319496000128, 1728752477540892672, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855957, 95206319496000128, 1764846846288617474, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855959, 95206319496000128, 1728752503692378112, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855960, 95206319496000128, 1728752498541772801, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855961, 95206319496000128, 1728752501008023552, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855962, 95206319496000128, 1728752496788553728, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855963, 95206319496000128, 1728752498541772800, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855964, 95206319496000128, 1764846846288617473, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855965, 95206319496000128, 1728752723910115328, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855966, 95206319496000128, 1728752726028238848, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855967, 95206319496000128, 1728752721745854464, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855968, 95206319496000128, 1728752473178816512, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855969, 95206319496000128, 1782979167181602817, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855970, 95206319496000128, 1728752692343783424, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855971, 95206319496000128, 1728752694231220224, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855972, 95206319496000128, 1728752695665672192, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855973, 95206319496000128, 1728752688317251584, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855974, 95206319496000128, 1728752690909331456, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855975, 95206319496000128, 1728752686949908480, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855976, 95206319496000128, 1728752716112904192, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855977, 95206319496000128, 1728752674559934464, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855978, 95206319496000128, 1728752614065487872, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855980, 95206319496000128, 1728752684378800128, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855981, 95206319496000128, 1728752712317059072, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042910567794855982, 95206319496000128, 1728752599901323264, 1, '2026-04-11 18:20:10', 1, '2026-04-11 18:20:10', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124928, 1, 95141176549000194, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124929, 1, 1728752593567924224, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124930, 1, 1728752591604989952, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124931, 1, 1728752583459651584, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124932, 1, 1728752556381224960, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124933, 1, 1728752553889808384, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124934, 1, 1728752549510955008, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124935, 1, 1782700222611193857, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124936, 1, 1782700222804131841, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124939, 1, 1764849364200611842, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124940, 1, 1728752789169291264, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124941, 1, 1728752790679240704, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124942, 1, 1728752488563523584, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124943, 1, 1728752482834104320, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124944, 1, 1728752477540892672, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124945, 1, 1728752479638044672, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124946, 1, 1764846846288617473, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124947, 1, 1728752473178816512, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124948, 1, 1728752475166916608, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124949, 1, 1728752748673286144, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124950, 1, 1728752742557990912, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124951, 1, 1728752694231220224, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124952, 1, 1728752708013703168, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124953, 1, 1728752655182249984, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124954, 1, 1728752674559934464, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124955, 1, 1728752666892746752, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124956, 1, 1728752640732872704, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124957, 1, 1728752636916056064, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124958, 1, 1728752585988816896, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124959, 1, 1728752588639617024, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124960, 1, 1728752572306997248, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124962, 1, 1728752809180315648, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124963, 1, 1728752811646566400, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124964, 1, 1728752807376764928, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124965, 1, 1728752485220663296, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124966, 1, 1728752757401632768, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124967, 1, 1728752481009582080, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124968, 1, 1764846846292811778, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124969, 1, 1728752503692378112, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124970, 1, 1728752498541772801, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124971, 1, 1728752501008023552, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124972, 1, 1728752496788553728, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124973, 1, 1728752498541772800, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124974, 1, 1728752734903386112, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124975, 1, 1782979167181602817, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124976, 1, 1728752741018681344, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124977, 1, 1728752700317155328, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124978, 1, 1728752706197569536, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124979, 1, 1728752661452734464, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124980, 1, 1728752653533888512, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124981, 1, 1728752787206356992, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124982, 1, 1728752752674652160, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124983, 1, 1728752697632800768, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124984, 1, 1728752551624884224, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124985, 1, 1728752468548304896, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124986, 1, 1728752623653666816, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124987, 1, 1728752728398020608, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124988, 1, 1728752599901323264, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124989, 1, 1728752614065487872, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124991, 1, 1728752684378800128, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124992, 1, 1728752712317059072, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124993, 1, 1728752605429415936, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124994, 1, 1728752646332268544, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2042916780704124995, 1, 1728752544486178816, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998912, 95773086671000104, 1728752488563523584, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998913, 95773086671000104, 1728752485220663296, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998914, 95773086671000104, 1728752757401632768, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998915, 95773086671000104, 1728752498541772801, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998916, 95773086671000104, 1728752501008023552, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998917, 95773086671000104, 1728752498541772800, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998918, 95773086671000104, 1782979167181602817, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998919, 95773086671000104, 1728752790679240704, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998920, 95773086671000104, 1728752674559934464, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998921, 95773086671000104, 1728752809180315648, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998922, 95773086671000104, 1728752811646566400, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998923, 95773086671000104, 1728752807376764928, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998924, 95773086671000104, 1728752767056920576, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044099714504998925, 95773086671000104, 1728752544486178816, 1, '2026-04-15 01:05:24', 1, '2026-04-15 01:05:24', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044769096562450432, 2, 1728752757401632768, 1, '2026-04-16 21:25:17', 1, '2026-04-16 21:25:17', 0, NULL);
INSERT INTO `tb_core_role_function` VALUES (2044769096562450433, 2, 1728752790679240704, 1, '2026-04-16 21:25:17', 1, '2026-04-16 21:25:17', 0, NULL);

-- ----------------------------
-- Table structure for tb_core_role_menu
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_role_menu`;
CREATE TABLE `tb_core_role_menu`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `role_id` bigint(0) NOT NULL COMMENT '角色ID',
  `menu_id` bigint(0) NOT NULL COMMENT '菜单ID',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `menu_role_id_fk`(`role_id`) USING BTREE,
  INDEX `role_menu_menu_id_fk`(`menu_id`) USING BTREE,
  CONSTRAINT `tb_core_role_menu_ibfk_1` FOREIGN KEY (`role_id`) REFERENCES `tb_core_role` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `tb_core_role_menu_ibfk_2` FOREIGN KEY (`menu_id`) REFERENCES `tb_core_top_menu` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '角色顶级菜单关联表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_role_menu
-- ----------------------------
INSERT INTO `tb_core_role_menu` VALUES (95332144387000198, 1728752872212316160, 1728753044619182080, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95332144389000160, 1728752872212316160, 1728753039409856512, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95332144389010138, 1728752872212316160, 1728753034091479040, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95332144389020144, 1728752872212316160, 1728753037014908928, 1, '2026-04-09 22:10:04', 1, '2026-04-09 22:10:04', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95492630897000133, 1, 1728753039409856512, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95492630899000105, 1, 1728753039409856512, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95492630900000114, 1, 1728753034091479040, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95492630900010160, 1, 1728753042182291456, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95492630901000116, 1, 1728753044619182080, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95492630902000150, 1, 1728753037014908928, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);
INSERT INTO `tb_core_role_menu` VALUES (95492630902010181, 1, 1728753039409856512, 1, '2026-04-11 18:44:51', 1, '2026-04-11 18:44:51', 0, NULL);

-- ----------------------------
-- Table structure for tb_core_tenant
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_tenant`;
CREATE TABLE `tb_core_tenant`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '租户编码',
  `tenant_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '租户名称',
  `domain` varchar(40) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '域名',
  `config` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '租户配置信息',
  `contact_name` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '联系人',
  `contact_phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '联系人电话',
  `address` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '地址',
  `account_number` int(0) NULL DEFAULT -1 COMMENT '账号额度',
  `expire_time` datetime(0) NULL DEFAULT NULL COMMENT '过期时间',
  `license_key` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '授权码',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '租户表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_tenant
-- ----------------------------
INSERT INTO `tb_core_tenant` VALUES (1728753032510226432, '000000', '管理组', '', '{}', '老总', '15011071226', '', -1, NULL, 'e15fca1478f6e9b4', 1, '2021-03-03 22:34:15', 1, '2026-04-15 00:36:02', 0, 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_top_menu
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_top_menu`;
CREATE TABLE `tb_core_top_menu`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `client_id` bigint(0) NOT NULL COMMENT '客户端ID',
  `code` varchar(25) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '菜单编号',
  `name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '菜单名称',
  `icon` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '图标',
  `router` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '首页路由',
  `sort_num` int(0) NOT NULL DEFAULT 1 COMMENT '排序',
  `note` varchar(525) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注说明',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `status` tinyint(1) NOT NULL DEFAULT 1 COMMENT '状态 1启用 0停用',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `menu_client_id_fk`(`client_id`) USING BTREE,
  CONSTRAINT `tb_core_top_menu_ibfk_1` FOREIGN KEY (`client_id`) REFERENCES `tb_core_client` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '顶级菜单表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_top_menu
-- ----------------------------
INSERT INTO `tb_core_top_menu` VALUES (1728753034091479040, 1728752347702018048, 'ALL', '全部', 'iconfont iconicon_work', '', 0, NULL, 1, '2022-10-26 21:51:19', 1, '2024-04-23 16:40:31', 1, 0, 1728752845331021824);
INSERT INTO `tb_core_top_menu` VALUES (1728753037014908928, 1728752347702018048, 'QX', '权限管理', 'iconfont icon-yanzhengma', '', 0, NULL, 1, '2022-10-27 00:11:35', 1, '2024-04-23 16:40:34', 1, 0, 1728752845331021824);
INSERT INTO `tb_core_top_menu` VALUES (1728753039409856512, 1728752347702018048, 'SYSTEM', '系统设置', 'iconfont iconicon_setting', '', 3, NULL, 1, '2022-10-27 19:04:32', 1, '2024-04-23 16:40:38', 1, 0, 1728752845331021824);
INSERT INTO `tb_core_top_menu` VALUES (1728753042182291456, 1728752347702018048, 'JPOWER', 'Jpower介绍', 'iconfont iconicon_affiliations_li', '', 10, NULL, 1, '2022-10-27 19:08:13', 1, '2024-04-23 16:40:48', 1, 0, 1728752845331021824);
INSERT INTO `tb_core_top_menu` VALUES (1728753044619182080, 1728752347702018048, 'FUWU', '服务监控', 'iconfont icon-wxbgongju', '', 4, NULL, 1, '2022-10-27 19:09:21', 1, '2024-04-23 16:40:42', 1, 0, 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_user
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_user`;
CREATE TABLE `tb_core_user`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `org_id` bigint(0) NULL DEFAULT NULL COMMENT '组织机构主键',
  `post_id` bigint(0) NULL DEFAULT NULL COMMENT '岗位ID',
  `login_id` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '登录用户名',
  `password` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '登录密码',
  `avatar` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '头像',
  `user_name` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '真实姓名',
  `id_type` tinyint(1) NULL DEFAULT 1 COMMENT '证件类型 1:身份证 2:中国护照 3:台胞证 4:外国护照 5:外国人永居证',
  `id_no` varchar(40) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '证件编码',
  `user_type` tinyint(1) NULL DEFAULT 0 COMMENT '用户类型 0:系统用户 1：普通用户 2：单位用户 3:会员 9：匿名用户',
  `birthday` datetime(0) NULL DEFAULT NULL COMMENT '出生日期',
  `email` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '邮箱地址',
  `telephone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '联系电话',
  `sex` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '性别',
  `address` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '通讯地址',
  `post_code` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '邮编',
  `last_login_time` datetime(0) NULL DEFAULT NULL COMMENT '最后登录时间',
  `login_count` int(0) NULL DEFAULT 0 COMMENT '登录次数',
  `nick_name` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '昵称',
  `other_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '第三方平台标识',
  `activation_status` tinyint(1) NULL DEFAULT 1 COMMENT '激活状态 1：激活 0：未激活',
  `activation_code` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '激活码',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '最后更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `tenant_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '000000' COMMENT '租户编码',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '系统登录用户表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_user
-- ----------------------------
INSERT INTO `tb_core_user` VALUES (1, 1728752845331021824, 1728752869339217920, 'root', '$2a$05$3Cmv/vvh5zc9tPLs/ggPUupkBW2EFQ/HcrFNes2F5bsoDHwm8STqq', '/20260624/6a3befefe4b088e0ed493f31.png', '超级管理员', 1, '', 0, '2001-04-04 00:00:00', '953944877@qq.com', '15848484454', 'UNKNOWN', '内蒙古', '', '2026-08-29 03:10:32', 1873, '超级用户', '', 1, '', 1, '2021-03-03 22:34:20', 2, '2026-08-29 03:10:31', 0, '000000', 1728752845331021824);
INSERT INTO `tb_core_user` VALUES (2, 1728752845331021824, NULL, 'anonymous', '', NULL, '匿名用户', 1, NULL, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, '匿名用户', NULL, 1, NULL, 1, '2021-03-03 22:34:20', 1, '2023-11-26 12:29:33', 0, '000000', 1728752845331021824);
INSERT INTO `tb_core_user` VALUES (102696690511000161, 1728752845331021824, NULL, 'demo', '$2a$05$vorkf2oFembnuFbKUYMNiOmSvFoz107v1MUhrtEbrDQDVvRaN/QZ.', NULL, NULL, 1, NULL, 0, NULL, NULL, NULL, 'MAN', NULL, NULL, '2026-10-05 00:00:50', 6, '演示用户', NULL, 1, NULL, 1, '2026-07-04 03:52:30', 1, '2026-10-05 00:00:49', 0, '000000', NULL);
INSERT INTO `tb_core_user` VALUES (1728753047802658816, 1728752863471386624, 1728752869339217920, 'admin1', '$2a$05$PisB2ge1NAs/wTOBHECpZ.fSemmDZ2d.g8SRdsyfFGi3U8Kmfb4mK', NULL, NULL, 1, NULL, 0, NULL, NULL, NULL, NULL, NULL, NULL, '2023-04-23 15:45:16', 10, '管理员', NULL, 1, NULL, 1, '2022-09-16 16:57:32', 2, '2026-04-09 17:10:43', 0, '000000', 1728752845331021824);

-- ----------------------------
-- Table structure for tb_core_user_role
-- ----------------------------
DROP TABLE IF EXISTS `tb_core_user_role`;
CREATE TABLE `tb_core_user_role`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `role_id` bigint(0) NOT NULL COMMENT '角色ID',
  `user_id` bigint(0) NOT NULL COMMENT '用户ID',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `core_dict_type`(`role_id`, `user_id`) USING BTREE,
  INDEX `user_user_id_fk`(`user_id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '用户角色表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_core_user_role
-- ----------------------------
INSERT INTO `tb_core_user_role` VALUES (95206321294000146, 95206319496000128, 95206321151000133, 1, '2026-04-08 11:13:01', 1, '2026-04-08 11:13:01', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (102696701264000116, 1, 102696690511000161, 1, '2026-07-04 03:52:41', 1, '2026-07-04 03:52:41', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (104300724890000146, 2, 104300724694000111, 1, '2026-07-22 17:26:25', 1, '2026-07-22 17:26:25', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (104301387815000118, 2, 104301387287000164, 1, '2026-07-22 17:37:28', 1, '2026-07-22 17:37:28', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (104301585722000197, 2, 104301585331000125, 1, '2026-07-22 17:40:46', 1, '2026-07-22 17:40:46', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (104301730704000174, 2, 104301730324000176, 1, '2026-07-22 17:43:11', 1, '2026-07-22 17:43:11', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (104302007826000179, 2, 104302007319000139, 1, '2026-07-22 17:47:48', 1, '2026-07-22 17:47:48', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (104302288464000174, 2, 104302288193000189, 1, '2026-07-22 17:52:29', 1, '2026-07-22 17:52:29', 0, NULL);
INSERT INTO `tb_core_user_role` VALUES (1728753051489452032, 1, 1, 1, '2021-03-03 22:34:25', 1, '2023-11-26 12:30:20', 0, 1728752845331021824);
INSERT INTO `tb_core_user_role` VALUES (1728753052286369792, 1728752872212316160, 1728753047802658816, 1, '2022-09-17 16:30:25', 1, '2023-11-26 12:30:21', 0, 1728752845331021824);
INSERT INTO `tb_core_user_role` VALUES (1728753053506912256, 2, 2, 1, '2021-03-03 22:34:25', 1, '2023-11-26 12:30:21', 0, 1728752845331021824);

-- ----------------------------
-- Table structure for tb_log_error
-- ----------------------------
DROP TABLE IF EXISTS `tb_log_error`;
CREATE TABLE `tb_log_error`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `server_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '服务名称',
  `server_ip` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '服务器ip',
  `server_host` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '服务器名',
  `env` varchar(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '环境',
  `url` varchar(299) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '请求接口',
  `method` varchar(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作方式',
  `method_class` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '方法类',
  `method_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '方法名',
  `param` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL,
  `oper_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作IP地址',
  `oper_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作人员',
  `oper_user_type` tinyint(1) NULL DEFAULT NULL COMMENT '操作人员类型，是系统用户还是业务用户 0系统1业务2白名单',
  `client_code` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作客户端',
  `error` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '错误信息',
  `line_number` int(0) NULL DEFAULT NULL COMMENT '报错行号',
  `exception_name` varchar(258) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '异常名称',
  `message` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '异常信息',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '错误日志表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for tb_log_monitor_param
-- ----------------------------
DROP TABLE IF EXISTS `tb_log_monitor_param`;
CREATE TABLE `tb_log_monitor_param`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `server` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '服务名称',
  `path` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '监控地址',
  `method` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '请求方式',
  `type` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '参数类型 字典 PARAM_TYPE（header、path、body、query）',
  `name` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '参数名称',
  `value` varchar(258) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '参数值',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '接口监控参数表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for tb_log_monitor_result
-- ----------------------------
DROP TABLE IF EXISTS `tb_log_monitor_result`;
CREATE TABLE `tb_log_monitor_result`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `name` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '服务名称',
  `path` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '测试地址',
  `tags` varchar(258) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '分组',
  `url` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '请求接口',
  `method` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '请求方式',
  `error` varchar(289) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '请求错误',
  `respose` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '响应数据',
  `respose_code` int(0) NULL DEFAULT NULL COMMENT '响应编码',
  `restful_response` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '接口返回数据',
  `header` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT 'header参数',
  `body` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT 'body参数',
  `is_success` int(0) NULL DEFAULT NULL COMMENT '是否成功 0否 1是',
  `response_time` int(0) NULL DEFAULT NULL COMMENT '执行时长 单位毫秒',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '接口监控详情' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for tb_log_monitor_setting
-- ----------------------------
DROP TABLE IF EXISTS `tb_log_monitor_setting`;
CREATE TABLE `tb_log_monitor_setting`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `server` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '服务名称',
  `path` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '监控地址',
  `tag` varchar(258) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '分组',
  `method` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '请求方式',
  `is_monitor` int(0) NULL DEFAULT 3 COMMENT '是否监控 0:否 1:是 3:未设置',
  `code` varchar(258) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '200' COMMENT 'respose正确code,多个逗号分割',
  `exec_js` varchar(258) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'js代码',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '接口监控设置表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for tb_log_operate
-- ----------------------------
DROP TABLE IF EXISTS `tb_log_operate`;
CREATE TABLE `tb_log_operate`  (
  `id` bigint(0) NOT NULL COMMENT '主建',
  `server_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '服务名称',
  `server_ip` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '服务器ip',
  `server_host` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '服务器名',
  `env` varchar(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '环境',
  `url` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '请求接口',
  `method` varchar(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作方式',
  `method_class` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '方法类',
  `method_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '方法名',
  `param` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL,
  `oper_ip` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作IP地址',
  `oper_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作人员',
  `oper_user_type` tinyint(1) NULL DEFAULT NULL COMMENT '操作人员类型，是系统用户还是业务用户 0系统1业务2白名单',
  `client_code` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作客户端',
  `title` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '操作标题',
  `business_type` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务类型（OTHER=其它,INSERT=新增,UPDATE=修改,DELETE=删除,GRANT=授权,EXPORT=导出,IMPORT=导入,FORCE=强退,GENCODE=生成代码,CLEAN=清空数据,REVIEW=审核）',
  `return_content` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '记录内容',
  `content` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '返回内容',
  `error_msg` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '错误消息',
  `record_id` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '记录ID',
  `cost_ms` int NOT NULL DEFAULT 0 COMMENT '操作耗时毫秒',
  `create_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '创建人',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `status` tinyint(1) NULL DEFAULT 1 COMMENT '操作状态（0正常 1异常）',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '操作日志表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for tb_resource_file
-- ----------------------------
DROP TABLE IF EXISTS `tb_resource_file`;
CREATE TABLE `tb_resource_file`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `group_id` bigint(0) NULL DEFAULT NULL COMMENT '文件分组ID',
  `name` varchar(127) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '文件名称',
  `file_size` int(0) NULL DEFAULT NULL COMMENT '文件大小 单位：字节',
  `file_type` varchar(31) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '文件类型',
  `path` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '文件路径',
  `content` longblob NULL COMMENT '文件内容',
  `mark` varchar(156) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '文件标识',
  `storage_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT 'SERVER' COMMENT '存储类型 字典FILE_STORAGE_TYPE',
  `note` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `create_user` bigint(0) NULL DEFAULT 1,
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '最后更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '文件表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_resource_file
-- ----------------------------

-- ----------------------------
-- Table structure for tb_resource_file_group
-- ----------------------------
DROP TABLE IF EXISTS `tb_resource_file_group`;
CREATE TABLE `tb_resource_file_group`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `name` varchar(127) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '文件分组名称',
  `create_user` bigint(0) NULL DEFAULT 1,
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '最后更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '文件分组表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for tb_resource_oss
-- ----------------------------
DROP TABLE IF EXISTS `tb_resource_oss`;
CREATE TABLE `tb_resource_oss`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `category` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '分类 字典：OSS_CATEGORY',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '名称',
  `code` varchar(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '编号',
  `access_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'accessKey',
  `secret_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'secretKey',
  `internal_address` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '内网资源地址',
  `external_address` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '外链地址',
  `bucket_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '存储桶',
  `region` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL,
  `create_user` bigint(0) NULL DEFAULT 1 COMMENT '创建用户',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '最后更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  `is_system` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否内置数据',
  `is_default` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否默认配置',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = 'OSS配置表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_resource_oss
-- ----------------------------
INSERT INTO `tb_resource_oss` VALUES (1, '服务器', '服务器', 'SERVER', '', '', NULL, 'https://qidiangk.com/download-file', '/data/file', NULL, 1, '2026-07-10 00:05:23', 1, '2026-10-05 00:16:17', 0, NULL, 1, 1);
INSERT INTO `tb_resource_oss` VALUES (2, '数据库', '数据库', 'DATABASE', NULL, NULL, NULL, NULL, NULL, NULL, 1, '2026-07-10 00:05:23', 1, '2026-07-20 23:21:05', 0, NULL, 1, 0);
INSERT INTO `tb_resource_oss` VALUES (3, 'fastdfs', 'fastdfs', 'FASTDFS', NULL, NULL, NULL, NULL, NULL, NULL, 1, '2026-07-10 00:05:23', 1, '2026-07-10 00:18:47', 0, NULL, 1, 0);

-- ----------------------------
-- Table structure for tb_resource_sms
-- ----------------------------
DROP TABLE IF EXISTS `tb_resource_sms`;
CREATE TABLE `tb_resource_sms`  (
  `id` bigint(0) NOT NULL COMMENT '主键',
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `category` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '分类 字典：SMS_CATEGORY',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '编号',
  `template` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '模板ID',
  `access_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'accessKey',
  `secret_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'secretKey',
  `sign` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '短信签名',
  `parameters` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '发送参数',
  `region_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '区域ID',
  `create_user` bigint(0) NULL DEFAULT 1 COMMENT '创建用户',
  `create_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) COMMENT '创建时间',
  `update_user` bigint(0) NOT NULL DEFAULT 1 COMMENT '最后更新人',
  `update_time` datetime(0) NOT NULL DEFAULT CURRENT_TIMESTAMP(0) ON UPDATE CURRENT_TIMESTAMP(0) COMMENT '更新时间',
  `delete_time` bigint(0) NOT NULL DEFAULT 0 COMMENT '删除时间',
  `create_org` bigint(0) NULL DEFAULT NULL COMMENT '创建部门',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '短信配置表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Records of tb_resource_sms
-- ----------------------------
INSERT INTO `tb_resource_sms` VALUES (1765182328482582529, '测试', 'ali', 'validate', 'fewfew', 'dsfsdfes', 'fewr2332r', 'grfg', 'fgrefgre,ewe3', 'ergerg', 1, '2024-03-06 09:07:17', 1, '2024-04-23 16:44:27', 0, 1728752845331021824);

-- ----------------------------
-- Table structure for undo_log
-- ----------------------------
DROP TABLE IF EXISTS `undo_log`;
CREATE TABLE `undo_log`  (
  `id` bigint(0) NULL DEFAULT NULL,
  `branch_id` bigint(0) NULL DEFAULT NULL,
  `xid` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL,
  `context` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL,
  `rollback_info` longblob NULL,
  `log_status` int(0) NULL DEFAULT NULL,
  `log_created` datetime(0) NULL DEFAULT NULL,
  `log_modified` datetime(0) NULL DEFAULT NULL,
  INDEX `ix_log_created`(`log_created`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci ROW_FORMAT = Dynamic;

SET FOREIGN_KEY_CHECKS = 1;
