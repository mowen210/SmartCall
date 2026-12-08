package com.qidiangk.smart.aster.service;

import com.qidiangk.smart.aster.constants.EndpointsAuthTypeEnum;
import com.qidiangk.smart.aster.constants.EndpointsTypeEnum;
import com.qidiangk.smart.aster.dbs.dao.asterisk.AorsDao;
import com.qidiangk.smart.aster.dbs.dao.asterisk.AuthsDao;
import com.qidiangk.smart.aster.dbs.dao.asterisk.EndpointsDao;
import com.qidiangk.smart.aster.dbs.entity.asterisk.AorsDO;
import com.qidiangk.smart.aster.dbs.entity.asterisk.AuthsDO;
import com.qidiangk.smart.aster.dbs.entity.asterisk.EndpointsDO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.Map;
import java.util.regex.Pattern;

/**
 * 坐席分机的 PJSIP 账号同步。
 *
 * <p>新增坐席时只写 {@code call_seat} 不会自动产生可注册的 SIP 账号；
 * 本服务按分机号创建/补全 {@code ps_endpoints}、{@code ps_auths}、{@code ps_aors}。
 * 默认注册密码为 {@code 123456}，页面新增/编辑时可通过 {@code sipPassword} 覆盖。</p>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class SeatSipAccountService {

    private static final String DEFAULT_PASSWORD = "123456";
    private static final String TRANSPORT_ID = "transport-udp";
    private static final String CONTEXT = "from-internal";
    private static final Pattern EXTENSION_PATTERN = Pattern.compile("^[A-Za-z0-9_.-]{1,32}$");

    private final EndpointsDao endpointsDao;
    private final AuthsDao authsDao;
    private final AorsDao aorsDao;

    /**
     * 为坐席分机补全 SIP 账号。{@code sipPassword} 为空时保留已有密码；
     * 账号不存在时使用默认密码创建。
     */
    public void sync(Map<String, Object> seat, Map<String, Object> payload) {
        String extension = text(seat.get("extension"));
        if (extension.isEmpty()) {
            throw new IllegalArgumentException("请先为坐席配置分机号");
        }
        if (!EXTENSION_PATTERN.matcher(extension).matches()) {
            throw new IllegalArgumentException("分机号格式不正确，只能包含字母、数字、下划线、点和短横线");
        }
        String password = text(payload.get("sipPassword"));
        if (!password.isEmpty() && (password.length() < 4 || password.length() > 64)) {
            throw new IllegalArgumentException("SIP 注册密码长度应为 4-64 位");
        }

        ensureEndpoint(extension, text(seat.get("tenant_code")));
        ensureAor(extension);
        ensureAuth(extension, password);
        log.info("[Seat] SIP 账号已同步, extension={}, passwordConfigured={}",
                extension, !password.isEmpty());
    }

    private void ensureEndpoint(String extension, String tenantCode) {
        EndpointsDO endpoint = endpointsDao.getById(extension);
        if (endpoint == null) {
            endpoint = new EndpointsDO();
            endpoint.setId(extension);
            endpoint.setBusinessType(EndpointsTypeEnum.ATTEND.getName());
            endpoint.setTransport(TRANSPORT_ID);
            endpoint.setAors(extension);
            endpoint.setAuth(extension);
            endpoint.setContext(CONTEXT);
            endpoint.setDisallow("all");
            endpoint.setAllow("ulaw,alaw");
            endpoint.setWaitAnswerSeconds(60);
            endpoint.setTenantid(tenantCode.isEmpty() ? "000000" : tenantCode);
            endpointsDao.save(endpoint);
            log.info("[Seat] 已创建 PJSIP endpoint, extension={}", extension);
            return;
        }

        boolean changed = false;
        if (endpoint.getAuth() == null || endpoint.getAuth().isBlank()) {
            endpoint.setAuth(extension);
            changed = true;
        }
        if (endpoint.getAors() == null || endpoint.getAors().isBlank()) {
            endpoint.setAors(extension);
            changed = true;
        }
        if (endpoint.getContext() == null || endpoint.getContext().isBlank()) {
            endpoint.setContext(CONTEXT);
            changed = true;
        }
        if (changed) {
            endpointsDao.updateById(endpoint);
        }
    }

    private void ensureAor(String extension) {
        AorsDO aor = aorsDao.getById(extension);
        if (aor != null) {
            return;
        }
        aor = new AorsDO();
        aor.setId(extension);
        aor.setMaxContacts(2);
        aorsDao.save(aor);
        log.info("[Seat] 已创建 PJSIP AOR, extension={}", extension);
    }

    private void ensureAuth(String extension, String password) {
        AuthsDO auth = authsDao.getById(extension);
        if (auth == null) {
            auth = new AuthsDO();
            auth.setId(extension);
            auth.setAuthType(EndpointsAuthTypeEnum.USERPASS);
            auth.setUsername(extension);
            auth.setPassword(password.isEmpty() ? DEFAULT_PASSWORD : password);
            authsDao.save(auth);
            log.info("[Seat] 已创建 PJSIP auth, extension={}", extension);
            return;
        }
        boolean changed = false;
        if (auth.getUsername() == null || auth.getUsername().isBlank()) {
            auth.setUsername(extension);
            changed = true;
        }
        if (!password.isEmpty() && !password.equals(auth.getPassword())) {
            auth.setPassword(password);
            changed = true;
        }
        if (changed) {
            authsDao.updateById(auth);
            log.info("[Seat] 已更新 PJSIP auth, extension={}", extension);
        }
    }

    private String text(Object value) {
        return value == null ? "" : String.valueOf(value).trim();
    }
}
