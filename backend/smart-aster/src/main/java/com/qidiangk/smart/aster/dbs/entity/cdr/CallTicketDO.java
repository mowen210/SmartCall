package com.qidiangk.smart.aster.dbs.entity.cdr;

import com.mybatisflex.annotation.Id;
import com.mybatisflex.annotation.KeyType;
import com.mybatisflex.annotation.Table;
import com.mybatisflex.core.keygen.KeyGenerators;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.experimental.Accessors;
import top.jpower.core.dbs.tenant.entity.TenantEntity;

import java.time.LocalDateTime;

/**
 * 通话工单。
 */
@Data
@Table(value = "call_ticket")
@EqualsAndHashCode(callSuper = true)
@Accessors(chain = true)
public class CallTicketDO extends TenantEntity {

    @Id(keyType = KeyType.Generator, value = KeyGenerators.flexId)
    @Schema(description = "工单ID")
    private Long id;

    @Schema(description = "工单编号")
    private String ticketNo;

    @Schema(description = "关联通话ID")
    private Long callId;

    @Schema(description = "客户号码")
    private String phone;

    @Schema(description = "客户姓名")
    private String customerName;

    @Schema(description = "工单标题")
    private String title;

    @Schema(description = "工单类型")
    private String type;

    @Schema(description = "优先级")
    private String priority;

    @Schema(description = "处理状态")
    private String status;

    @Schema(description = "问题描述")
    private String description;

    @Schema(description = "处理人")
    private String assignee;

    @Schema(description = "处理人用户ID")
    private String assigneeId;

    @Schema(description = "完成时间")
    private LocalDateTime completedAt;

    @Schema(description = "处理备注")
    private String completionNote;

    @Schema(description = "附件信息（JSON数组）")
    private String attachmentsJson;

    @Schema(description = "来源")
    private String source;

    @Schema(description = "关联录音文件ID")
    private String recording;
}
