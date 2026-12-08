# SmartCall 前端部署指南

> 版本：v1.0.0  
> 更新日期：2026-12-04  
> 适用范围：`smartcall-frontend`（Vue 3 + Vite 6）  
> 部署目标：Linux + Nginx 裸机 / Docker / 任意静态站点服务

---

## 1. 文档说明

本文档面向负责 SmartCall 前端发布、运维与后端联调的工程人员，覆盖从本地开发、生产构建、Nginx 与 Docker 部署，到 HTTPS、后端接口对接、故障排查和上线验收的完整流程。

### 1.1 交付物

| 文件 | 用途 |
| --- | --- |
| `dist/` | 生产构建产物，部署到 Web 服务器的静态文件 |
| `deploy/nginx/smartcall.conf` | 裸机 Nginx 站点配置 |
| `deploy/nginx/default.conf.template` | Docker 镜像内 Nginx 模板 |
| `Dockerfile` | 多阶段构建镜像（Node 构建 + Nginx 运行） |
| `docker-compose.yml` | 单容器编排，映射 8088 → 80 |
| `.env.example` | 开发代理与基础路径配置示例 |
| `README.md` | 项目说明与快速开始 |

### 1.2 重要说明

当前版本已接入真实后端：登录走 `/smart-auth/auth/login`，分析页走 `/smart-aster/call/overview`，通话记录走 `/smart-aster/call/records`。坐席、模型、线路、IVR 等页面仍保留前端原型数据，后续按第 9 节继续接入。

---

## 2. 系统架构与请求链路

```text
浏览器
  │  HTTPS 443
  ▼
Nginx / 负载均衡
  ├─ /                 → dist/ 静态文件，Vue Router history 回退 index.html
  ├─ /assets/*         → 带哈希的 JS/CSS，长期缓存
  └─ /api/*            → smart-boot:9999（去掉 /api 前缀）
                              │
                              ├─ smart-auth     认证与令牌
                              ├─ smart-upms     租户、组织、权限
                              ├─ smart-aster    呼叫中心 / Asterisk
                              ├─ smart-maxkb    模型与知识库
                              └─ smart-ops      监控与运维
```

关键约束：

1. **SPA 回退**：`/workspace`、`/call/records` 等路由由前端接管，服务器必须回退到 `index.html`。
2. **前缀一致**：开发环境 Vite 代理会去掉 `/api`；生产 Nginx 也必须去掉 `/api` 前缀，`proxy_pass` 末尾必须带 `/`。
3. **实时链路**：坐席状态、通话事件如使用 SSE / WebSocket，需要关闭代理缓冲并放宽读超时。
4. **同源优先**：推荐前后端同域部署（`/api` 反代），避免 CORS 与 Cookie 跨域问题。

---

## 3. 环境要求

| 组件 | 最低版本 | 推荐版本 | 说明 |
| --- | --- | --- | --- |
| Node.js | 20.19 | 22 LTS | 仅构建需要，生产服务器无需 Node |
| npm | 10 | 10 或 11 | 使用 `package-lock.json` 锁定依赖 |
| Nginx | 1.24 | 1.27 | 支持 gzip、proxy、HTTP/2 |
| Docker | 24 | 27+ | 可选，使用 Compose v2 |
| 操作系统 | Linux x86_64 | Ubuntu 22.04/24.04、Rocky 9 | Windows Server 亦可使用 Nginx |
| 后端 | smart-boot 单体 | 与当前后端版本一致 | 默认 `127.0.0.1:9999` |

版本检查：

```bash
node -v
npm -v
nginx -v
docker version
docker compose version
```

> Vite 6 要求 Node 18+。生产环境建议直接使用 Node 20 LTS 或 22 LTS，避免 Node 24 与部分 npm 可选依赖的兼容问题。

---

## 4. 目录与文件说明

```text
smartcall-frontend/
├─ deploy/nginx/
│  ├─ smartcall.conf              # 裸机 Nginx
│  └─ default.conf.template       # Docker Nginx 模板
├─ public/                        # favicon、logo、avatar
├─ src/
│  ├─ components/                 # AppShell、Icon、TrendChart、Donut
│  ├─ config/                     # 菜单树、图标
│  ├─ data/                       # 演示数据、通用页配置
│  ├─ views/
│  │  ├─ call/                    # 呼叫中心页面
│  │  ├─ system/ResourcePage.vue  # 配置驱动的通用管理页
│  │  ├─ Login.vue
│  │  ├─ Workspace.vue
│  │  ├─ Analytics.vue
│  │  └─ Screen.vue
│  ├─ router.js
│  ├─ store.js
│  ├─ styles.css
│  └─ main.js
├─ Dockerfile
├─ docker-compose.yml
├─ vite.config.js
└─ package.json
```

---

## 5. 本地开发

### 5.1 安装依赖

```bash
cd smartcall-frontend
npm ci
```

首次安装或需要更新依赖时使用 `npm ci`；仅调整依赖版本时使用 `npm install`。

### 5.2 配置开发代理

```bash
# Windows
copy .env.example .env.local

# Linux / macOS
cp .env.example .env.local
```

编辑 `.env.local`：

```dotenv
VITE_API_TARGET=http://127.0.0.1:9999
VITE_API_BASE_URL=/api
VITE_CLIENT_CODE=admin
VITE_CLIENT_SECRET=SCewmm
VITE_BASE=/
```

`VITE_API_TARGET` 只对 `npm run dev` 生效，默认指向单体后端 `9999`。`VITE_CLIENT_SECRET` 必须与 `tb_core_client` 中 `clientCode=admin` 的 `clientSecret` 一致。

### 5.3 启动与登录

```bash
npm run dev
```

访问 `http://localhost:5173`。

| 字段 | 值 |
| --- | --- |
| 租户编码 | `000000` |
| 用户名 | 后端已有账号（初始化数据通常为 `demo`） |
| 密码 | 对应账号密码（初始化数据通常为 `123456`） |

登录页的滑块安全验证目前仍是前端交互，不校验真实验证码；账号密码会真实提交到后端。登录态写入 `localStorage` 的 `smartcall-token` 与 `smartcall-user`，路由守卫会拦截未登录访问。

### 5.4 开发代理验证

```bash
curl -i http://localhost:5173/api/actuator/health
```

若后端未启动，Vite 代理会返回 500/504；分析页和通话记录页会显示接口错误，不再回退到假数据。

---

## 6. 生产构建

### 6.1 构建命令

```bash
npm ci
npm run build
```

构建结果输出到 `dist/`：

```text
dist/
├─ index.html
├─ favicon.svg
├─ logo.svg
├─ avatar.svg
└─ assets/
   ├─ index-xxxxxxxx.js
   ├─ index-xxxxxxxx.css
   ├─ Workspace-xxxxxxxx.js
   └─ ...
```

### 6.2 基础路径

默认部署在域名根目录（`https://smartcall.example.com/`），保持：

```dotenv
VITE_BASE=/
```

若部署在子目录（如 `https://example.com/smartcall/`）：

```bash
# Linux
VITE_BASE=/smartcall/ npm run build

# Windows PowerShell
$env:VITE_BASE="/smartcall/"; npm run build
```

同时 Nginx 的 `root` 与 `try_files` 需指向子目录，或使用 `alias`；不要只改前端而不改代理路径，否则会出现白屏或资源 404。

### 6.3 构建验收

```bash
test -f dist/index.html
du -sh dist
```

`dist` 必须通过 HTTP 访问，不能直接双击 `dist/index.html` 以 `file://` 打开，否则 ES Module 与路由会被浏览器安全策略拦截。

---

## 7. Nginx 裸机部署

### 7.1 安装 Nginx

```bash
# Ubuntu / Debian
sudo apt update
sudo apt install -y nginx

# Rocky / AlmaLinux
sudo dnf install -y nginx
sudo systemctl enable --now nginx
```

### 7.2 上传静态文件

推荐使用独立发布目录，便于回滚：

```bash
sudo mkdir -p /var/www/smartcall/releases/20261204
sudo rsync -av --delete dist/ /var/www/smartcall/releases/20261204/
sudo ln -sfn /var/www/smartcall/releases/20261204 /var/www/smartcall/current
```

若直接覆盖，也可将 `dist/` 内容放入 `/var/www/smartcall/`。确保 Nginx 运行用户可读：

```bash
sudo chown -R www-data:www-data /var/www/smartcall
sudo find /var/www/smartcall -type d -exec chmod 755 {} \;
sudo find /var/www/smartcall -type f -exec chmod 644 {} \;
```

SELinux 系统（Rocky / AlmaLinux）如出现 403：

```bash
sudo chcon -R -t httpd_sys_content_t /var/www/smartcall
```

### 7.3 配置站点

复制仓库内配置：

```bash
sudo cp deploy/nginx/smartcall.conf /etc/nginx/conf.d/smartcall.conf
sudo vi /etc/nginx/conf.d/smartcall.conf
```

至少修改以下三项：

```nginx
server_name smartcall.example.com;
root /var/www/smartcall/current;
proxy_pass http://127.0.0.1:9999/;  # 单体后端实际地址，末尾 / 用于去掉 /api
```

核心配置说明：

| 配置 | 作用 |
| --- | --- |
| `try_files $uri $uri/ /index.html;` | Vue Router history 回退，刷新子路由不 404 |
| `location /api/ { proxy_pass http://127.0.0.1:9999/; }` | 去掉 `/api` 前缀转发到单体后端 |
| `proxy_buffering off;` | SSE / 实时通话事件不被 Nginx 缓冲 |
| `proxy_read_timeout 3600s;` | 长连接不被 60 秒默认超时断开 |
| `location /assets/ { expires 1y; }` | 哈希静态资源长期缓存 |
| `location = /index.html { no-cache }` | 发版后立即拿到新入口 |

### 7.4 校验并生效

```bash
sudo nginx -t
sudo systemctl reload nginx
```

浏览器访问 `https://smartcall.example.com/`，检查：

```bash
curl -I https://smartcall.example.com/
curl -I https://smartcall.example.com/assets/   # 应命中缓存策略
curl -i  https://smartcall.example.com/api/actuator/health
```

### 7.5 HTTPS

使用 Certbot 申请证书：

```bash
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d smartcall.example.com
```

或手动配置：

```nginx
server {
    listen 80;
    server_name smartcall.example.com;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    http2 on;
    server_name smartcall.example.com;

    ssl_certificate     /etc/letsencrypt/live/smartcall.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/smartcall.example.com/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_session_cache shared:SSL:10m;

    # 其余 location 与 7.3 相同
}
```

证书续期：

```bash
sudo certbot renew --dry-run
systemctl list-timers | grep certbot
```

---

## 8. Docker 部署

### 8.1 构建与启动

```bash
cd smartcall-frontend
docker compose up -d --build
```

访问 `http://服务器IP:8088`。

默认编排：

| 项 | 默认值 | 覆盖方式 |
| --- | --- | --- |
| 宿主机端口 | `8088` | `WEB_PORT=80 docker compose up -d` |
| 后端地址 | `http://host.docker.internal:9999` | `API_UPSTREAM=http://smart-boot:9999` |
| 前端基础路径 | `/` | `VITE_BASE=/smartcall/`（构建参数） |

### 8.2 连接后端网关

如果网关运行在宿主机：

```bash
API_UPSTREAM=http://host.docker.internal:9999 docker compose up -d
```

Linux 下 `docker-compose.yml` 已通过 `extra_hosts: host.docker.internal:host-gateway` 支持该主机名。若网关在同一 Compose 网络中，使用服务名：

```yaml
environment:
  API_UPSTREAM: http://smart-boot:9999
networks:
  - smartcall
```

> `API_UPSTREAM` 只写主机和端口，**不要**自己加 `/`；模板会拼成 `proxy_pass ${API_UPSTREAM}/;`，从而剥离 `/api`。写成不带 `/` 的 `proxy_pass` 会保留 `/api`，导致后端 404。

### 8.3 运维命令

```bash
docker compose ps
docker compose logs -f --tail=200
docker compose restart
docker compose down
docker compose up -d --build
```

健康检查：

```bash
curl -fsS http://127.0.0.1:8088/healthz
docker inspect --format '{{json .State.Health}}' smartcall-web
```

### 8.4 离线环境

```bash
# 有网机器
docker build -t smartcall/web:1.0.0 .
docker save smartcall/web:1.0.0 -o smartcall-web-1.0.0.tar

# 内网机器
docker load -i smartcall-web-1.0.0.tar
docker run -d --name smartcall-web -p 8088:80 \
  -e API_UPSTREAM=http://host.docker.internal:9999 \
  --add-host host.docker.internal:host-gateway \
  --restart unless-stopped smartcall/web:1.0.0
```

---

## 9. 后端接口对接

### 9.1 网关与鉴权

前端所有业务请求统一使用相对路径 `/api/...`：

- 开发环境：Vite 代理到 `VITE_API_TARGET`（默认 `http://127.0.0.1:9999`）；
- 生产环境：Nginx 把 `/api` 转发到单体后端 `9999`，并去掉 `/api` 前缀；
- 不在前端硬编码后端域名，便于多环境发布。

当前登录流程：

1. 前端提交 `{ tenantCode, loginId, passWord, grantType: 'password' }` 到 `POST /api/smart-auth/auth/login`；
2. 请求头 `jpower-auth: Basic <base64(clientCode:clientSecret)>` 做客户端认证（`VITE_CLIENT_CODE` / `VITE_CLIENT_SECRET`）；
3. 从响应 `data.accessToken` 读取令牌，写入 `localStorage`；
4. 后续请求统一附加 `Authorization: jpower <token>`（注意不是 `Bearer`）；
5. 收到 `401` 清除登录态并跳转 `/login`。

### 9.2 已发现的后端控制器前缀

以下前缀来自后端仓库，最终以网关路由表为准：

| 前缀 | 业务 | 前端页面 |
| --- | --- | --- |
| `/api/smart-auth/auth/login` | 登录与令牌 | 登录页 |
| `/api/smart-user/core/user/loginInfo` | 当前用户信息 | 登录后用户信息 |
| `/api/smart-aster/call/overview` | 分析概览、KPI、趋势 | 分析页 |
| `/api/smart-aster/call/records` | 通话记录分页 | 通话记录页 |
| `/api/smart-aster/call/records/{id}` | 通话详情与对话 | 通话记录详情 |
| `/api/record` | Asterisk 录音/通话相关 | 待接入 |
| `/api/robot` | 智能体 / 机器人 | 待接入 |
| `/api/feign/chat` | AI 对话与意图 | 智能体调试、IVR |
| `/api/token` | 令牌相关 | 登录、刷新 |

模型、音色、变量、线路、坐席、监控等接口尚未在前端绑定，需根据 `smart-aster`、`smart-maxkb`、`smart-ops` 的控制器补充。

### 9.3 返回体与分页适配

JPower 体系常见统一返回体：

```json
{
  "code": 200,
  "msg": "success",
  "data": {
    "records": [],
    "total": 0,
    "current": 1,
    "size": 10
  }
}
```

前端演示数据直接是数组，接入时应在 `src/api/` 中做一层适配：

- 统一判断 `code === 200`（或后端实际成功码）；
- 列表页将 `data.records` 映射为表格行，`data.total` 用于分页；
- 日期、枚举、金额在后端或适配层统一格式化；
- 失败时抛出可读错误，由页面 toast 展示。

### 9.4 实时链路

坐席状态与通话事件如使用 SSE：

```js
const es = new EventSource('/api/call/events')
es.onmessage = (e) => handleEvent(JSON.parse(e.data))
```

如使用 WebSocket：

```js
const ws = new WebSocket(`${location.protocol === 'https:' ? 'wss' : 'ws'}://${location.host}/api/ws`)
```

Nginx 已配置 `Upgrade` / `Connection` 头与 `proxy_buffering off`。若网关使用独立路径（如 `/ws`），需新增对应 `location` 并保持同样的超时与升级头。

### 9.5 CORS

推荐同域反代，浏览器只访问前端域名，不存在跨域。若必须前后端分域：

- 网关返回 `Access-Control-Allow-Origin` 必须为具体前端域名，不能与 `Allow-Credentials: true` 同时使用 `*`；
- 允许 `Authorization`、`Content-Type`、租户头；
- 预检 `OPTIONS` 直接返回 204；
- HTTPS 页面不能请求 HTTP 接口。

### 9.6 真实数据接入范围

已完成：

- `src/api/http.js`：统一请求、`jpower-auth: Basic` 客户端认证、`Authorization: jpower` Token、401 清理；
- `src/store.js`：真实登录与用户信息；
- `src/views/Login.vue`：账号密码登录；
- `src/views/Analytics.vue`：KPI、趋势、最近通话、坐席状态；
- `src/views/call/CallRecords.vue`：分页、筛选、详情、对话记录。

尚未接入：坐席、坐席组、模型、音色、变量、线路、IVR、外呼任务等页面仍使用原型数据；后端目前也没有对应的完整查询接口。后续应按模块补充控制器后再逐页替换，不能仅删除 mock 数据。

---

## 10. 配置项汇总

| 变量 | 阶段 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `VITE_API_TARGET` | 开发 | `http://127.0.0.1:9999` | Vite `/api` 代理目标 |
| `VITE_API_BASE_URL` | 构建 | `/api` | 前端请求前缀；Nginx 转发时去掉 |
| `VITE_CLIENT_CODE` | 构建 | `admin` | Basic 登录客户端编码 |
| `VITE_CLIENT_SECRET` | 构建 | 以数据库为准 | Basic 登录客户端密钥 |
| `VITE_BASE` | 构建 | `/` | 部署基础路径，子目录部署必须修改 |
| `API_UPSTREAM` | 容器运行 | `http://host.docker.internal:9999` | Nginx 反代后端地址 |
| `WEB_PORT` | Compose | `8088` | 宿主机映射端口 |

构建期变量（`VITE_*`）一旦构建完成即固化，修改后必须重新构建；容器运行时的 `API_UPSTREAM` 只需重启容器即可生效。

---

## 11. 运维与回滚

### 11.1 日志

```bash
# Nginx
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log

# Docker
docker compose logs -f --tail=200
```

建议配置 logrotate，按天切割并保留 14 天。

### 11.2 发布与回滚

采用 `releases/时间戳 + current 软链`：

```bash
# 发布新版本
sudo rsync -av --delete dist/ /var/www/smartcall/releases/20261205/
sudo ln -sfn /var/www/smartcall/releases/20261205 /var/www/smartcall/current
sudo nginx -t && sudo systemctl reload nginx

# 回滚
sudo ln -sfn /var/www/smartcall/releases/20261204 /var/www/smartcall/current
sudo systemctl reload nginx
```

`index.html` 必须 `no-cache`，`/assets/*` 使用一年 immutable 缓存；由于文件名带内容哈希，回滚后不会读到旧脚本。

### 11.3 监控建议

- `/healthz` 返回 200；
- 5xx 比例、`/api` 上游响应时间、连接数；
- 证书剩余有效期（< 14 天告警）；
- 前端 JS 错误上报（可在 `main.js` 注册 `app.config.errorHandler` 与 `window.onerror`）；
- 后端网关、Asterisk、模型服务的独立健康检查。

---

## 12. 故障排查

| 现象 | 常见原因 | 处理 |
| --- | --- | --- |
| 刷新 `/workspace` 返回 404 | 未配置 history 回退 | 增加 `try_files $uri $uri/ /index.html;` |
| 页面白屏、控制台 404 `/assets/...` | `VITE_BASE` 与部署路径不一致 | 重新以正确 `VITE_BASE` 构建，检查 Nginx root |
| 接口 404 | `proxy_pass` 末尾少了 `/`，`/api` 被保留 | 改为 `proxy_pass http://127.0.0.1:9999/;` |
| 登录提示“请求头中没有客户端信息” | 登录请求未发送 `jpower-auth: Basic ...` | 登录请求头改为 `jpower-auth`，不是 `Authorization` |
| 登录成功但后续接口 401 | Token 头前缀错误 | 使用 `Authorization: jpower <token>`，不是 `Bearer` |
| 接口 502 | 后端未启动、端口或地址错误 | `curl 127.0.0.1:9999/actuator/health`，检查 upstream |
| 接口 504 / 实时消息中断 | 代理读超时、缓冲开启 | `proxy_read_timeout 3600s; proxy_buffering off;` |
| 登录后立刻跳回登录页 | Token 未写入、401 拦截、时钟偏差 | 检查 localStorage、响应字段、服务器时间 |
| 跨域错误 | 前后端分域且网关未放行 | 改为同域反代，或配置精确 Origin 与预检 |
| CSS / JS MIME 类型错误 | 缺失资源被回退成 index.html | `location /assets/ { try_files $uri =404; }` |
| 子目录部署后图标 404 | public 资源路径未随 base 调整 | 使用 Vite 构建产物，检查 `VITE_BASE` |
| `npm ci` 报 esbuild `ENOENT` | npm 未安装平台可选依赖 | `npm ci --include=optional`；仍失败执行 `npm rebuild esbuild` |
| Docker 构建后接口仍指向旧地址 | 改了 `VITE_*` 但未重新构建 | `docker compose up -d --build` |
| 修改 `API_UPSTREAM` 不生效 | 容器未重建/重启 | `docker compose up -d --force-recreate` |

---

## 13. 上线验收清单

- [ ] `npm ci && npm run build` 成功，`dist/index.html` 存在
- [ ] 登录页可打开，真实后端账号可进入工作台
- [ ] 直接访问 `/workspace`、`/call/records`、`/call/ivr` 并刷新不 404
- [ ] 侧栏全部菜单可跳转，无白屏与控制台报错
- [ ] `/api/actuator/health` 经 Nginx 返回 200
- [ ] `/api/smart-auth/auth/login`、`/api/smart-aster/call/overview`、`/api/smart-aster/call/records` 经 Nginx 正常返回
- [ ] 401 能跳转登录，403 有无权限提示
- [ ] `/assets/*` 返回 `Cache-Control: public, immutable`
- [ ] `/index.html` 返回 `no-cache`
- [ ] HTTPS 证书有效，HTTP 自动跳转 HTTPS
- [ ] 移动端侧栏可收起/展开，表格无横向溢出
- [ ] 发布目录与回滚软链验证通过
- [ ] 日志、健康检查、证书续期已纳入监控

---

## 14. 附录：常用命令

```bash
# 构建
npm ci --include=optional
npm run build

# 本地预览
npm run preview

# Nginx
sudo nginx -t
sudo systemctl reload nginx
sudo tail -f /var/log/nginx/error.log

# Docker
docker compose up -d --build
docker compose ps
docker compose logs -f --tail=200
curl -fsS http://127.0.0.1:8088/healthz

# 证书
sudo certbot renew --dry-run
openssl x509 -enddate -noout -in /etc/letsencrypt/live/smartcall.example.com/fullchain.pem

# 发布
sudo rsync -av --delete dist/ /var/www/smartcall/releases/$(date +%Y%m%d%H%M)/
```

---

**文档结束**  
如后端网关端口、鉴权头或返回体与本文假设不一致，请以 `smart-gateway` 与各业务模块的实际配置为准，并同步更新第 9 节。
