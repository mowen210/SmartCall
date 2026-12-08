package com.qidiangk.smart.aster.service;

import com.mybatisflex.core.query.QueryWrapper;
import top.jpower.core.dbs.support.Wrappers;
import com.qidiangk.smart.aster.constants.EndpointsAuthTypeEnum;
import com.qidiangk.smart.aster.constants.EndpointsDtmfModeEnum;
import com.qidiangk.smart.aster.dbs.dao.asterisk.AorsDao;
import com.qidiangk.smart.aster.dbs.dao.asterisk.AuthsDao;
import com.qidiangk.smart.aster.dbs.dao.asterisk.ContactsDao;
import com.qidiangk.smart.aster.dbs.dao.asterisk.EndpointsDao;
import com.qidiangk.smart.aster.dbs.dao.asterisk.TransportsDao;
import com.qidiangk.smart.aster.dbs.dao.upstream.CallUpstreamDao;
import com.qidiangk.smart.aster.dbs.entity.asterisk.AorsDO;
import com.qidiangk.smart.aster.dbs.entity.asterisk.AuthsDO;
import com.qidiangk.smart.aster.dbs.entity.asterisk.ContactsDO;
import com.qidiangk.smart.aster.dbs.entity.asterisk.EndpointsDO;
import com.qidiangk.smart.aster.dbs.entity.asterisk.TransportsDO;
import com.qidiangk.smart.aster.dbs.entity.upstream.CallUpstreamDO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.asteriskjava.manager.ManagerConnection;
import org.asteriskjava.manager.action.CommandAction;
import org.asteriskjava.manager.action.UpdateConfigAction;
import org.asteriskjava.manager.response.CommandResponse;
import org.asteriskjava.manager.response.ManagerResponse;
import org.springframework.stereotype.Service;
import top.jpower.core.util.utils.Fc;

import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * 外线（向上级 SIP 注册为客户端）配置与应用服务。
 *
 * <p>保存只写业务库；点击“应用”才会把端点、认证、AOR、注册写入
 * Asterisk 的 PJSIP realtime 表，并执行 pjsip reload / send register。</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class CallUpstreamService {

    public static final String ENDPOINT_ID = "smartcall-upstream";
    public static final String AUTH_ID = "smartcall-upstream";
    public static final String AOR_ID = "smartcall-upstream";
    public static final String REGISTRATION_ID = "smartcall-upstream";
    public static final String TRANSPORT_ID = "transport-udp";
    private static final long CONFIG_ID = 1L;
    private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    private final CallUpstreamDao upstreamDao;
    private final EndpointsDao endpointsDao;
    private final AuthsDao authsDao;
    private final AorsDao aorsDao;
    private final ContactsDao contactsDao;
    private final TransportsDao transportsDao;
    private final ManagerConnection managerConnection;

    public Map<String, Object> status() {
        CallUpstreamDO config = config(false);
        Map<String, Object> view = configView(config);

        List<ContactsDO> contacts = contactsDao.listStatusByEndpoint(ENDPOINT_ID);
        ContactsDO contact = contacts == null || contacts.isEmpty() ? null : contacts.get(0);

        long now = Instant.now().getEpochSecond();
        boolean registered = contact != null && contact.getExpirationTime() != null
                && contact.getExpirationTime() > now;
        String registrationOutput = command("pjsip show registrations");
        String registrationDetail = findLine(registrationOutput, REGISTRATION_ID);
        boolean loopRunning = Fc.isNotBlank(registrationDetail);

        String actualStatus;
        if (registered) {
            actualStatus = "已注册";
        } else if (loopRunning) {
            actualStatus = registrationDetail.toLowerCase(Locale.ROOT).contains("rejected")
                    || registrationDetail.toLowerCase(Locale.ROOT).contains("failed")
                    ? "注册失败" : "等待注册";
        } else {
            actualStatus = "未注册";
        }

        view.put("registrationLoop", loopRunning ? "运行中" : "已停止");
        view.put("actualStatus", actualStatus);
        view.put("registered", registered);
        view.put("nextRegistration", registered
                ? Math.max(0L, contact.getExpirationTime() - now) : null);
        view.put("registrationDetail", registrationDetail);
        view.put("registrationOutput", registrationOutput);
        view.put("contactUri", contact == null ? "" : Fc.toStr(contact.getUri()));
        view.put("expiresAt", contact == null || contact.getExpirationTime() == null ? ""
                : DATE_TIME.format(LocalDateTime.ofInstant(
                Instant.ofEpochSecond(contact.getExpirationTime()), ZoneId.systemDefault())));
        view.put("message", registered ? "SIP 注册成功，上级可向本机发起呼叫"
                : loopRunning ? (registrationDetail.toLowerCase(Locale.ROOT).contains("rejected")
                        || registrationDetail.toLowerCase(Locale.ROOT).contains("failed")
                        ? "上级拒绝注册，请检查账号、密码和 SIP 地址"
                        : "注册循环已启动，正在等待上级响应")
                : "尚未启动注册");
        return view;
    }

    public Map<String, Object> save(Map<String, Object> payload) {
        CallUpstreamDO config = config(true);
        Map<String, Object> body = payload == null ? Collections.emptyMap() : payload;

        if (body.containsKey("publicIp")) {
            config.setPublicIp(trim(body.get("publicIp")));
        }
        if (body.containsKey("enabled")) {
            config.setEnabled(toBoolean(body.get("enabled"), Boolean.TRUE.equals(config.getEnabled())));
        }
        if (body.containsKey("account")) {
            config.setAccount(trim(body.get("account")));
        }
        if (body.containsKey("password")) {
            String password = trim(body.get("password"));
            if (!password.isEmpty()) {
                config.setPassword(password);
            }
        }
        if (body.containsKey("sipHost")) {
            config.setSipHost(trim(body.get("sipHost")));
        }
        if (body.containsKey("sipPort")) {
            config.setSipPort(toInt(body.get("sipPort"), 5060));
        }
        if (body.containsKey("expiry")) {
            config.setExpiry(toInt(body.get("expiry"), 3600));
        }
        validate(config, false);
        config.setUpdateTime(LocalDateTime.now());
        upstreamDao.updateById(config);
        return status();
    }

    public Map<String, Object> saveNetwork(String publicIp) {
        String ip = trim(publicIp);
        if (ip.isEmpty()) {
            throw new IllegalArgumentException("请填写公网 IP");
        }
        CallUpstreamDO config = config(true);
        config.setPublicIp(ip);
        config.setUpdateTime(LocalDateTime.now());
        upstreamDao.updateById(config);
        applyPublicIp(ip);
        return status();
    }

    public Map<String, Object> apply(String action) {
        CallUpstreamDO config = config(true);
        boolean start = !"stop".equalsIgnoreCase(Fc.toStr(action, "start"));
        if (start) {
            validate(config, true);
            upsertPjsip(config);
            applyPublicIp(config.getPublicIp());
            command("pjsip reload");
            command("pjsip send register " + REGISTRATION_ID);
            config.setEnabled(true);
            config.setUpdateTime(LocalDateTime.now());
            upstreamDao.updateById(config);
            return status();
        }

        command("pjsip send unregister " + REGISTRATION_ID);
        deleteRegistrationConfig();
        contactsDao.removeReal(Wrappers.getQueryWrapper().eq(ContactsDO::getEndpoint, ENDPOINT_ID));
        command("pjsip reload");
        config.setEnabled(false);
        config.setUpdateTime(LocalDateTime.now());
        upstreamDao.updateById(config);
        return status();
    }

    private CallUpstreamDO config(boolean create) {
        CallUpstreamDO config = upstreamDao.getById(CONFIG_ID);
        if (config == null && create) {
            config = CallUpstreamDO.builder()
                    .id(CONFIG_ID)
                    .enabled(false)
                    .sipPort(5060)
                    .expiry(3600)
                    .build();
            config.setCreateTime(LocalDateTime.now());
            config.setUpdateTime(LocalDateTime.now());
            upstreamDao.save(config);
        }
        return config;
    }

    private Map<String, Object> configView(CallUpstreamDO config) {
        Map<String, Object> view = new LinkedHashMap<>();
        view.put("id", String.valueOf(CONFIG_ID));
        view.put("publicIp", config == null ? "" : Fc.toStr(config.getPublicIp()));
        view.put("enabled", config != null && Boolean.TRUE.equals(config.getEnabled()));
        view.put("account", config == null ? "" : Fc.toStr(config.getAccount()));
        view.put("passwordSet", config != null && Fc.isNotBlank(config.getPassword()));
        view.put("sipHost", config == null ? "" : Fc.toStr(config.getSipHost()));
        view.put("sipPort", config == null || config.getSipPort() == null ? 5060 : config.getSipPort());
        view.put("expiry", config == null || config.getExpiry() == null ? 3600 : config.getExpiry());
        String sipHost = config == null ? "" : Fc.toStr(config.getSipHost());
        int sipPort = config == null || config.getSipPort() == null ? 5060 : config.getSipPort();
        view.put("server", sipHost.isEmpty() ? "" : sipHost + ":" + sipPort);
        view.put("registrationId", REGISTRATION_ID);
        view.put("transport", TRANSPORT_ID);
        return view;
    }

    private void validate(CallUpstreamDO config, boolean requirePassword) {
        if (config == null) {
            throw new IllegalArgumentException("外线配置不存在");
        }
        if (Fc.isBlank(config.getAccount())) {
            throw new IllegalArgumentException("请填写分机账号/用户");
        }
        if (Fc.isBlank(config.getSipHost())) {
            throw new IllegalArgumentException("请填写上级 SIP 地址");
        }
        if (config.getSipPort() == null || config.getSipPort() < 1 || config.getSipPort() > 65535) {
            throw new IllegalArgumentException("上级 SIP 端口不正确");
        }
        if (config.getExpiry() == null || config.getExpiry() < 30) {
            throw new IllegalArgumentException("注册有效期不能小于 30 秒");
        }
        if (requirePassword && Fc.isBlank(config.getPassword())) {
            throw new IllegalArgumentException("请先填写并保存 SIP 密码");
        }
        if (Fc.isNotBlank(config.getPublicIp()) && config.getPublicIp().length() > 128) {
            throw new IllegalArgumentException("公网 IP 地址过长");
        }
    }

    private void upsertPjsip(CallUpstreamDO config) {
        String hostPort = config.getSipHost() + ":" + config.getSipPort();
        String contact = "sip:" + config.getAccount() + "@" + hostPort;

        EndpointsDO endpoint = endpointsDao.getById(ENDPOINT_ID);
        if (endpoint == null) {
            endpoint = new EndpointsDO();
            endpoint.setId(ENDPOINT_ID);
        }
        endpoint.setBusinessType("line");
        endpoint.setTransport(TRANSPORT_ID);
        endpoint.setAors(AOR_ID);
        endpoint.setAuth(AUTH_ID);
        endpoint.setOutboundAuth(AUTH_ID);
        endpoint.setContext("inbound-dialer");
        endpoint.setDisallow("all");
        endpoint.setAllow("alaw,ulaw");
        endpoint.setDirectMedia(false);
        endpoint.setDtmfMode(EndpointsDtmfModeEnum.RFC4733);
        endpoint.setIdentifyBy("auth_username");
        endpoint.setCallerid(config.getAccount());
        endpoint.setSendPai("yes");
        endpoint.setRewriteContact(true);
        endpoint.setRtpSymmetric(true);
        endpoint.setForceRport(true);
        endpoint.setTimers(true);
        endpoint.setTimersSessExpires(1800);
        endpoint.setTrustIdInbound(true);
        endpoint.setTrustIdOutbound(true);
        endpoint.setExternalMediaAddress(Fc.isBlank(config.getPublicIp()) ? null : config.getPublicIp());
        if (endpointsDao.getById(ENDPOINT_ID) == null) {
            endpointsDao.save(endpoint);
        } else {
            endpointsDao.updateById(endpoint);
        }

        AuthsDO auth = authsDao.getById(AUTH_ID);
        if (auth == null) {
            auth = new AuthsDO();
            auth.setId(AUTH_ID);
        }
        auth.setAuthType(EndpointsAuthTypeEnum.USERPASS);
        auth.setUsername(config.getAccount());
        auth.setPassword(config.getPassword());
        auth.setRealm("*");
        auth.setNonceLifetime(3600);
        if (authsDao.getById(AUTH_ID) == null) {
            authsDao.save(auth);
        } else {
            authsDao.updateById(auth);
        }

        AorsDO aor = aorsDao.getById(AOR_ID);
        if (aor == null) {
            aor = new AorsDO();
            aor.setId(AOR_ID);
        }
        aor.setContact(contact);
        aor.setMaxContacts(1);
        aor.setRemoveExisting(true);
        aor.setQualifyFrequency(30);
        aor.setDefaultExpiration(config.getExpiry());
        aor.setMaximumExpiration(config.getExpiry());
        aor.setMinimumExpiration(Math.min(60, config.getExpiry()));
        if (aorsDao.getById(AOR_ID) == null) {
            aorsDao.save(aor);
        } else {
            aorsDao.updateById(aor);
        }

        createRegistrationConfig(config);
    }

    private void createRegistrationConfig(CallUpstreamDO config) {
        deleteRegistrationConfig();

        String hostPort = config.getSipHost() + ":" + config.getSipPort();
        String contact = "sip:" + config.getAccount() + "@" + hostPort;
        UpdateConfigAction action = new UpdateConfigAction("pjsip.conf", "pjsip.conf", false);
        action.addCommand(UpdateConfigAction.ACTION_NEWCAT, REGISTRATION_ID, null, null, null);
        appendRegistration(action, "type", "registration");
        appendRegistration(action, "transport", TRANSPORT_ID);
        appendRegistration(action, "outbound_auth", AUTH_ID);
        appendRegistration(action, "server_uri", "sip:" + hostPort);
        appendRegistration(action, "client_uri", contact);
        appendRegistration(action, "contact_user", config.getAccount());
        appendRegistration(action, "expiration", config.getExpiry());
        appendRegistration(action, "retry_interval", 60);
        appendRegistration(action, "forbidden_retry_interval", 300);
        appendRegistration(action, "max_retries", 10);
        appendRegistration(action, "line", "no");

        try {
            ManagerResponse response = managerConnection.sendAction(action, 5000);
            if (response == null || !"Success".equalsIgnoreCase(Fc.toStr(response.getResponse()))) {
                throw new IllegalStateException("写入 Asterisk 注册配置失败："
                        + (response == null ? "无响应" : Fc.toStr(response.getResponse())));
            }
        } catch (IllegalStateException e) {
            throw e;
        } catch (Exception e) {
            throw new IllegalStateException("写入 Asterisk 注册配置失败：" + e.getMessage(), e);
        }
    }

    private void deleteRegistrationConfig() {
        if (managerConnection == null) {
            return;
        }
        try {
            UpdateConfigAction action = new UpdateConfigAction("pjsip.conf", "pjsip.conf", false);
            action.addCommand(UpdateConfigAction.ACTION_DELCAT, REGISTRATION_ID, null, null, null);
            managerConnection.sendAction(action, 5000);
        } catch (Exception e) {
            log.debug("删除 Asterisk 注册配置失败（可能尚不存在）：{}", e.getMessage());
        }
    }

    private void appendRegistration(UpdateConfigAction action, String key, Object value) {
        action.addCommand(UpdateConfigAction.ACTION_APPEND, REGISTRATION_ID, key,
                value == null ? "" : String.valueOf(value), null);
    }

    private void applyPublicIp(String publicIp) {
        String ip = trim(publicIp);
        if (ip.isEmpty()) {
            return;
        }
        TransportsDO transport = transportsDao.getById(TRANSPORT_ID);
        if (transport != null) {
            transport.setExternalMediaAddress(ip.isEmpty() ? null : ip);
            transport.setExternalSignalingAddress(ip.isEmpty() ? null : ip);
            transportsDao.updateById(transport);
        }
        try {
            UpdateConfigAction action = new UpdateConfigAction("pjsip.conf", "pjsip.conf", false);
            action.addCommand(UpdateConfigAction.ACTION_UPDATE, TRANSPORT_ID,
                    "external_media_address", ip, null);
            action.addCommand(UpdateConfigAction.ACTION_UPDATE, TRANSPORT_ID,
                    "external_signaling_address", ip, null);
            managerConnection.sendAction(action, 5000);
            command("pjsip reload");
        } catch (Exception e) {
            log.warn("更新 pjsip.conf 公网地址失败，已写入 ps_transports：{}", e.getMessage());
        }
    }

    private String command(String command) {
        if (managerConnection == null) {
            return "";
        }
        try {
            ManagerResponse response = managerConnection.sendAction(new CommandAction(command), 5000);
            if (response instanceof CommandResponse commandResponse) {
                List<String> result = commandResponse.getResult();
                return result == null ? "" : String.join("\n", result);
            }
            return response == null ? "" : Fc.toStr(response.getResponse());
        } catch (Exception e) {
            log.warn("Asterisk AMI 命令执行失败：command={}, error={}", command, e.getMessage());
            return "";
        }
    }

    private String findLine(String text, String keyword) {
        if (Fc.isBlank(text)) {
            return "";
        }
        for (String line : text.split("\\R")) {
            if (line.toLowerCase(Locale.ROOT).contains(keyword.toLowerCase(Locale.ROOT))) {
                return line.trim();
            }
        }
        return "";
    }

    private String trim(Object value) {
        return value == null ? "" : String.valueOf(value).trim();
    }

    private int toInt(Object value, int defaultValue) {
        try {
            return value == null || String.valueOf(value).isBlank()
                    ? defaultValue : Integer.parseInt(String.valueOf(value).trim());
        } catch (NumberFormatException e) {
            return defaultValue;
        }
    }

    private boolean toBoolean(Object value, boolean defaultValue) {
        if (value == null) {
            return defaultValue;
        }
        String text = String.valueOf(value).trim().toLowerCase(Locale.ROOT);
        return "true".equals(text) || "1".equals(text) || "yes".equals(text) || "on".equals(text);
    }
}