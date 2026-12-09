package com.qidiangk.smart.aster.constants;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonValue;
import com.qidiangk.smart.aster.handler.nodes.granter.*;
import com.qidiangk.smart.common.enums.ArrayValuable;
import lombok.AllArgsConstructor;
import lombok.Getter;
import top.jpower.core.util.utils.Fc;

@JsonFormat(shape = JsonFormat.Shape.OBJECT)
@AllArgsConstructor
public enum CallMessageTypeEnum implements ArrayValuable<CallMessageTypeEnum> {
    USER(0, "用户消息"),
    KF(1, "客服消息"),
    TRANSFER(2, "转接客服"),
    /**
     * 人工通话段录音转写：转人工结束后对人工段录音做 ASR，按句写入对话流水。
     * <br/>
     * 与 {@link #TRANSFER}（转接事件留痕）区分，便于前端用“人工”气泡展示坐席对话内容。
     */
    TRANSFER_TALK(3, "人工通话转写");

    private final Integer code;
    @Getter
    private final String name;

    public static CallMessageTypeEnum of(Boolean isBot) {
        return isBot ? KF : USER;
    }

    // 使用标准方法名
    @JsonValue
    public Integer toValue() {
        return code;
    }

    // 添加大小写不敏感处理
    @JsonCreator
    public static CallMessageTypeEnum forCode(Integer code) {
        if (code == null) return null;
        for (CallMessageTypeEnum type : CallMessageTypeEnum.values()) {
            if (Fc.equalsValue(type.code, code)) {
                return type;
            }
        }
        throw new IllegalArgumentException("Unknown enum value: " + code);
    }

    @Override
    public CallMessageTypeEnum[] array() {
        return values();
    }

}