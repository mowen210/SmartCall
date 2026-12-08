package com.qidiangk.smart.aster.service.support;

import java.util.Map;
import java.util.regex.Pattern;

/**
 * 坐席组显示名与 Asterisk 队列名的映射。
 *
 * <p>Asterisk CLI 对非 ASCII 队列名的查询会把中文替换为问号，
 * 因此队列实时表的 {@code name} 必须是 ASCII；中文只写入 {@code show_name}。
 * AI 转人工仍可使用页面上的中文坐席组名，入队前由本类统一转换。</p>
 */
public final class QueueNameMapper {

    private static final Pattern ASCII_QUEUE = Pattern.compile("^[A-Za-z0-9_.-]{1,64}$");

    private static final Map<String, String> ALIASES = Map.of(
            "售后一组", "aftersales1",
            "售后二组", "aftersales2",
            "售前咨询", "presales",
            "技术支持", "support",
            "VIP 专线", "vip",
            "VIP专线", "vip"
    );

    private QueueNameMapper() {
    }

    /**
     * 将页面坐席组名转换为 Asterisk 可查询的 ASCII 队列名。
     * 已是 ASCII 的名称保持不变；其他中文/特殊字符组名使用稳定哈希后缀。
     */
    public static String toAsteriskName(String group) {
        String normalized = group == null ? "" : group.trim();
        String alias = ALIASES.get(normalized);
        if (alias != null) {
            return alias;
        }
        if (ASCII_QUEUE.matcher(normalized).matches()) {
            return normalized;
        }
        return "queue-" + Integer.toUnsignedString(normalized.hashCode(), 36);
    }
}
