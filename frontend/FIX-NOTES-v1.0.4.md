# SmartCall 前端 v1.0.4：登录鉴权修复说明

## 问题现象

登录页提交后提示：

```text
IllegalArgumentException: 请求头中没有客户端信息
```

请求已经到达后端 `POST /smart-auth/auth/login`，但后端过滤器读取不到客户端凭据。

## 根因

后端使用了两个不同的请求头，前端此前都写错了：

| 用途 | 正确请求头 | 错误写法 |
| --- | --- | --- |
| 登录时的客户端认证 | `jpower-auth: Basic <base64(clientCode:clientSecret)>` | `Authorization: Basic ...` |
| 登录后的用户令牌 | `Authorization: jpower <accessToken>` | `jpower-auth: Bearer ...` |

后端 `ShieldUtil.getClientInfo()` 固定读取 `jpower-auth`，并要求值以 `Basic` 开头；`JwtUtil.getToken()` 固定读取 `Authorization`，并且只接受 `jpower` 前缀（不是 `Bearer`）。

## 修改文件

- `src/api/index.js`
  - 登录请求改为 `headers: { 'jpower-auth': \`Basic ${CLIENT_BASIC}\` }`
- `src/api/http.js`
  - 登录后请求改为 `Authorization: \`jpower ${token}\``
- `DEPLOYMENT.md`
  - 同步修正鉴权请求头说明

## 验证结果

在虚拟机 `192.168.59.128:4173` 上通过 Vite 代理实测：

```text
POST /api/smart-auth/auth/login      -> 200，返回 accessToken
GET  /api/smart-user/core/user/loginInfo -> 200，用户“演示用户”
GET  /api/smart-aster/call/overview  -> 200
```

登录演示账号：租户 `000000`，用户名 `demo`。

## 部署

1. 用本包的 `dist/` 覆盖服务器上的前端 `dist/`。
2. 强制刷新浏览器（`Ctrl+Shift+R`），避免继续使用旧 JS 缓存。
3. 如果使用 Nginx，确认 `/api/` 反代去前缀并透传 `Authorization`、`jpower-auth` 请求头。
