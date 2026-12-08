package com.qidiangk.smart.common.ui;

import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.JdbcTemplate;

import javax.sql.DataSource;

/**
 * 页面数据服务使用的 JdbcTemplate。
 * <p>显式声明并在已有 Bean 时退让，避免不同 Starter 组合下缺少注入。</p>
 */
@Configuration(proxyBeanMethods = false)
public class UiJdbcConfiguration {

    @Bean
    @ConditionalOnMissingBean(JdbcTemplate.class)
    public JdbcTemplate uiJdbcTemplate(DataSource dataSource) {
        return new JdbcTemplate(dataSource);
    }
}
