-- 清理 SmartCall 测试数据（保留表结构）
-- 用法：mysql -u 用户 -p < sql/clean_test_data.sql
-- 默认库名：smartaster、smartaster_asterisk；如不同请改 USE。
-- 会清空业务通话记录、机器人、IVR、测试分机/队列，请先备份。

SET FOREIGN_KEY_CHECKS = 0;

USE `smartaster`;

TRUNCATE TABLE `call_info_detail`;
TRUNCATE TABLE `call_info`;
TRUNCATE TABLE `call_transfer_info`;
TRUNCATE TABLE `ivr_out_task_call`;
TRUNCATE TABLE `ivr_out_task`;
TRUNCATE TABLE `ivr_call_route`;
TRUNCATE TABLE `call_agent_skill`;
TRUNCATE TABLE `call_agent`;
TRUNCATE TABLE `call_agent_profile`;
TRUNCATE TABLE `call_info_profile`;
TRUNCATE TABLE `call_variable`;
TRUNCATE TABLE `call_model_voice`;
TRUNCATE TABLE `call_model`;
TRUNCATE TABLE `ivr_answer_no_interrupt`;

-- 上传附件/录音等文件元数据（会删除现有头像、附件记录，按需保留）
TRUNCATE TABLE `tb_resource_file`;

USE `smartaster_asterisk`;

TRUNCATE TABLE `cdr`;
TRUNCATE TABLE `queue_members`;
TRUNCATE TABLE `queues`;
TRUNCATE TABLE `ps_endpoint_id_ips`;
TRUNCATE TABLE `ps_auths`;
TRUNCATE TABLE `ps_aors`;
TRUNCATE TABLE `ps_endpoints`;

SET FOREIGN_KEY_CHECKS = 1;
