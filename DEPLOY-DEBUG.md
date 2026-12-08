# SmartCall 3.2.4 部署与调试文档

> 适用源码：本目录 `SmartCall-3.2.4`（后端 Maven 构件版本 `1.0.8`，前端版本 `1.0.4`）
> 更新日期：2026-12-08
> 关联文档：`backend/README.md`（项目说明）、`frontend/DEPLOYMENT.md`（前端部署细节）

本文覆盖环境准备、数据库初始化、后端构建、单体/微服务部署、Asterisk 与前端部署、配置参考、调试手段和常见问题排查。除特别说明外，命令均在本目录下执行，路径为相对路径。

---

## 1. 概览

### 1.1 两种部署形态

| 形态 | 入口 | 必需依赖 | 适用场景 |
| --- | --- | --- | --- |
| 单体模式 | `smart-boot`（HTTP 9999） | MySQL、Redis、Asterisk | 开发调试、中小规模生产 |
| 微服务模式 | Gateway + 各业务服务 | MySQL、Redis、Nacos、Asterisk | 大规模生产、弹性伸缩 |

单体模式已在配置中关闭 Nacos（`spring.cloud.nacos.config.enabled/discovery.enabled: false`），无需注册中心即可启动。

### 1.2 端口与组件

| 组件 | 端口 | 说明 |
| --- | --- | --- |
| smart-boot | 9999 | 单体模式 HTTP |
| smart-gateway | 9000 | API 网关（微服务模式） |
| smart-auth | 9001 | 认证中心 |
| smart-system | 9002 | 系统管理 |
| smart-user | 9003 | 用户管理 |
| smart-resource | 9004 | 资源（文件/OSS/短信） |
| smart-aster | 9010 | 呼叫核心（微服务模式） |
| smart-maxkb | 9011 | 智能体对接 |
| smart-log | 17000 | 日志与监控 |
| smart-doc | 18000 | 接口文档聚合 |
| smart-admin | 8868 | Spring Boot Admin |
| FastAGI | 4573 | Asterisk → Java（Java 监听） |
| 媒体流（AudioSocket） | 8091 | Asterisk → Java（Java 监听） |
| Asterisk AMI | 5038 | Java → Asterisk |
| Asterisk SIP | 5060/udp、5060/tcp | SIP 信令 |
| Asterisk RTP | 10000-20000/udp | 媒体端口 |
| MySQL | 3306 | 业务库 + Asterisk 库 |
| Redis | 6379 | 缓存/会话 |
| Nacos | 8848 | 微服务模式需要 |
| MaxKB | 8080 | 可选，知识库问答 |
| 前端 dev | 5173 | Vite 开发服务器 |
| 前端生产 | 80 / 8088 | Nginx / Docker |

### 1.3 关键目录索引

| 路径 | 用途 |
| --- | --- |
| `backend/smart-boot/src/main/resources/application.yml` | 单体模式主配置 |
| `backend/smart-*/src/main/resources/application.yml` | 各微服务端口与 Nacos 接入配置 |
| `backend/docs/config/nacos/` | Nacos 配置模板（smart.yml、smart-aster.yml 等） |
| `backend/sql/` | 建库脚本与增量升级脚本 |
| `backend/script/boot/docker-compose.yml` | 单体 Docker 编排 |
| `backend/script/app/docker-compose.yml` | Asterisk 编排（仓库预构建镜像） |
| `backend/script/app/asterisk/` | Asterisk 本地构建镜像与配置 |
| `backend/script/app/maxkb/docker-compose.yml` | MaxKB 编排 |
| `backend/script/elk/docker-compose.yml` | ELK 日志栈（可选） |
| `frontend/deploy/nginx/` | Nginx 站点配置与 Docker 模板 |
| `frontend/.env.example` | 前端环境变量示例 |

---

## 2. 环境要求

| 组件 | 版本要求 | 说明 |
| --- | --- | --- |
| JDK | 17+ | 后端编译与运行 |
| Maven | 3.6+ | 后端构建，pom 已配置阿里云/华为云镜像 |
| MySQL | 8.0+ | 两个库：`smartaster`、`smartaster_asterisk` |
| Redis | 6.0+ | 缓存、会话、分布式锁 |
| Asterisk | 22（PJSIP） | 通信引擎，镜像内含 G.729 转码模块 |
| Nacos | 3.x | 仅微服务模式需要 |
| MaxKB | v2.6.1+（可选） | AI 知识库问答 |
| Node.js | 20.19+，推荐 22 LTS | 仅前端构建需要，生产服务器无需 Node |
| Docker / Compose | 24+ / v2 | 容器化部署可选 |

> 源码包已排除 Asterisk 运行时镜像、SkyWalking agent jar、SQL 压缩包等大体积二进制；Asterisk 源码构建所需的 `asterisk-22.11.0.tar.gz` 未随包提供，需自行下载，或直接使用预构建镜像。

---

## 3. 数据库初始化

### 3.1 创建数据库

```sql
CREATE DATABASE smartaster DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE DATABASE smartaster_asterisk DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
```

### 3.2 导入基础脚本

| 脚本 | 目标库 | 内容 |
| --- | --- | --- |
| `sql/mysql_create_core.sql` | `smartaster` | JPower 核心表（`tb_core_*`） |
| `sql/mysql_smartaster.sql` | `smartaster` | 呼叫业务表与初始化数据 |
| `sql/mysql_asterisk.sql` | `smartaster_asterisk` | Asterisk 配置表（`ps_endpoints`、`queue_members` 等） |

```bash
mysql -uroot -p smartaster < backend/sql/mysql_create_core.sql
mysql -uroot -p smartaster < backend/sql/mysql_smartaster.sql
mysql -uroot -p smartaster_asterisk < backend/sql/mysql_asterisk.sql
```

### 3.3 增量升级脚本

`backend/sql/update/` 按版本命名（`1.0.2.sql` ~ `1.0.8.sql`）：

- **全新安装**：导入 3.2 的三个基础脚本即可。
- **从旧版本升级**：按版本顺序执行尚未执行过的脚本，执行前核对语句是否已存在（重复执行可能报列已存在）。
- `1.0.8.sql` 包含 `call_info.file_path → file_id`、`ps_endpoints.mobile_phone` 等变更，升级数据库后需同步更新后端代码。

### 3.4 可选脚本

| 脚本 | 用途 |
| --- | --- |
| `sql/call_upstream.sql` | 外线（向上级 SIP 注册为客户端）配置表 |
| `sql/call_ticket.sql` | 工单表 |
| `sql/clean_test_data.sql` | 清理测试数据，生产环境慎用 |

### 3.5 默认账号

| 项 | 值 |
| --- | --- |
| 租户编码 | `000000` |
| 用户名 / 密码 | `demo` / `123456`（以 `mysql_smartaster.sql` 初始化数据为准） |
| 登录客户端 | `admin` / `SCewmm`，必须与 `tb_core_client` 中 `clientCode=admin` 的记录一致 |

---

## 4. 构建后端

### 4.1 单体包（推荐开发环境）

```bash
cd backend
mvn -DskipTests -pl smart-boot -am package
# 产物：smart-boot/target/smart-boot-exec.jar
```

`spring-boot-maven-plugin` 配置了 `classifier=exec`，可执行 jar 为 `*-exec.jar`；同名不带 `-exec` 的 jar 是普通依赖包，不能直接 `java -jar` 启动。

### 4.2 全量构建

```bash
cd backend
mvn clean package -DskipTests
```

各模块产物示例：

```text
smart-gateway/target/smart-gateway-exec.jar
smart-auth/target/smart-auth-exec.jar
smart-system/target/smart-system-exec.jar
smart-user/target/smart-user-exec.jar
smart-resource/target/smart-resource-exec.jar
smart-log/target/smart-log-exec.jar
smart-aster/target/smart-aster-exec.jar
smart-maxkb/target/smart-maxkb-exec.jar
smart-doc/target/smart-doc-exec.jar
smart-admin/target/smart-admin-exec.jar
```

### 4.3 构建常见问题

- JDK 必须为 17，先用 `java -version` 和 `mvn -v` 确认。
- 首次构建依赖较多；内网环境需自建 Maven 私服并调整 pom 中的仓库地址。
- `-pl smart-boot -am` 只构建单体及其依赖，不包含 `smart-gateway`（单体模式不需要网关）。
- 构建跳过测试（`-DskipTests`），测试代码不参与打包。

---

## 5. 单体模式部署（推荐）

### 5.1 裸机 JAR

1. 准备 MySQL、Redis、Asterisk，并完成数据库初始化。
2. 通过环境变量或修改 `smart-boot/src/main/resources/application.yml` 配置连接信息。默认值如下：

| 项 | 默认值 |
| --- | --- |
| 业务库 | `127.0.0.1:3306/smartaster`，`root` / `Mowen1998` |
| Asterisk 库 | `127.0.0.1:3306/smartaster_asterisk`，`root` / `12345678` |
| Redis | `127.0.0.1:6379`，密码 `123456`，db 0 |
| AMI | `127.0.0.1:5038`，`admin` / `a1b2c3` |
| FastAGI 端口 | `4573` |
| 媒体流地址 | `host.docker.internal:8091`（Docker 默认） |

3. 启动：

```bash
java -jar smart-boot/target/smart-boot-exec.jar
```

4. 验证：

```bash
curl http://127.0.0.1:9999/actuator/health
```

接口文档：`http://127.0.0.1:9999/doc.html`（Knife4j）。

> **非 Docker 部署注意**：媒体流地址默认 `host.docker.internal` 仅适用于容器内。裸机或跨机部署必须设置 `ASTERISK_MEDIA_STREAM_HOST` 为 Asterisk 可访问的本机 IP（详见 10.4 的端口变量说明）。

### 5.2 Docker Compose

`backend/script/boot/docker-compose.yml` 使用预构建镜像：

```bash
cd backend/script/boot
# 按实际环境修改 environment 中的密码与地址
docker-compose up -d
```

| 配置 | 默认值 | 说明 |
| --- | --- | --- |
| `image` | `docker.qidiangk.com/smartaster/smart-boot:1.0.8` | 预构建单体镜像 |
| `ports` | `9999`、`4573`、`8091` | HTTP、FastAGI、媒体流 |
| `REDIS_HOST` | `host.docker.internal` | 宿主机 Redis |
| `DB_MASTER_ADDRESS` | `host.docker.internal:3306` | 业务库地址 |
| `DB_ASTERISK_ADDRESS` | `host.docker.internal:3306` | Asterisk 库地址 |
| `ASTERISK_AMI_HOST` | `host.docker.internal` | Asterisk AMI 地址 |
| `JPOWER_FILE_SERVER_PATH` | `/data/file/` | 文件存储路径 |

`extra_hosts: host.docker.internal:host-gateway` 用于 Linux 下让容器访问宿主机服务；Docker Desktop 已内置该主机名。日志目录挂载为 `./logs/:/app/springboot/logs/`，实际路径以镜像内工作目录为准。

### 5.3 启动验证

- `/actuator/health` 返回 `UP`；
- `/doc.html` 可正常打开；
- 前端可登录并获取当前用户信息；
- 后端日志中 Asterisk AMI 连接成功、无 `Connection refused`；
- 呼入/外呼测试通话正常。

### 5.4 一键部署（Docker，推荐新服务器）

`deploy/oneclick.sh` 会在 Linux 服务器上自动检测并安装缺失的 Docker / Docker Compose / curl / openssl（已安装跳过），通过 `apt` 安装 MySQL 与 Redis，再用 Docker 启动 Asterisk、后端和前端；MaxKB 默认不安装，需要时用 `--with-maxkb` 启用。已存在的组件、镜像和已初始化的数据库会自动跳过。详细说明见 `deploy/README.md`。

```bash
# 首次部署（默认不安装 MaxKB）
sudo bash deploy/oneclick.sh

# 需要启用 MaxKB
sudo bash deploy/oneclick.sh --with-maxkb

# 代码更新后强制重建后端/前端镜像
sudo bash deploy/oneclick.sh --build
```

说明：

- 宿主机需要 Docker、MySQL 与 Redis：脚本通过 `apt` 安装 `mysql-server`、`redis-server`（已安装跳过），并配置 MySQL `bind-address=0.0.0.0`、root 密码、`smartaster`/`smartaster_asterisk` 两个库和业务账号，以及 Redis `bind=0.0.0.0`、`requirepass`。
- 如果宿主机已有 MySQL/Redis，请把 `deploy/.env` 的 `MYSQL_ROOT_PASSWORD` / `REDIS_PASSWORD` 改成现有密码。
- 配置文件为 `deploy/.env`，首次由 `deploy/.env.example` 生成；数据库/Redis 密码自动生成，重复执行不会覆盖。
- MaxKB 通过 Compose profile 控制：`--with-maxkb` 会把 `COMPOSE_PROFILES=maxkb` 写入 `deploy/.env`；关闭时清空该变量并重新执行脚本。
- Docker Hub 不可达时，脚本会按 `DOCKER_REGISTRY_MIRRORS` 自动配置 `/etc/docker/daemon.json` 并重启 Docker；可替换为自己的加速地址。
- Asterisk 使用 host 网络，占用 `5060`、`5038`、`10000-20000/udp`；端口冲突时请先停止占用程序或修改 `.env`。
- 预构建 Asterisk 镜像拉取失败时，脚本会下载 `asterisk-22.11.0.tar.gz` 并本地构建（编译较慢）；构建优先使用 `images/andrius-asterisk-22-amd64.tar` 离线基础镜像，也可用 `ASTERISK_BASE_IMAGE` 指定镜像加速地址。
- Docker Hub 不可达时，脚本会按 `DOCKER_REGISTRY_MIRRORS` 自动配置 `/etc/docker/daemon.json` 并重启 Docker；可替换为自己的加速地址。
- 部署完成后访问 `http://服务器IP:8088/`，默认租户 `000000`，账号 `demo` / `123456`。
- 部署后请修改默认密码，并在 `deploy/.env` 中配置 `DASHSCOPE_API_KEY` / `DEEPSEEK_API_KEY`。
- 让坐席在页面「下线 → 上线」一次，同步 Asterisk 队列成员。

---

## 6. 微服务模式部署

### 6.1 Nacos 准备

| 项 | 值 |
| --- | --- |
| 版本 | Nacos 3.x |
| 地址 | `127.0.0.1:8848`（各服务 `application.yml` 默认值） |
| 账号 | `nacos` / `nacos` |
| 命名空间 | `ab6f9a98-fcdf-400c-b3d6-3f1d3e110a1a` |

各服务通过 `spring.config.import: optional:nacos:...` 拉取配置，`import-check` 已关闭，配置缺失不会在导入阶段报错，但数据源等关键配置缺失会导致启动失败。

### 6.2 导入配置模板

`backend/docs/config/nacos/` 提供：

| 文件 | 用途 |
| --- | --- |
| `smart.yml` | 公共配置：数据源、Redis、Sentinel、日志、Swagger 等 |
| `smart-aster.yml` | 呼叫模块：Asterisk AMI/AGI、IVR、ASR/TTS |
| `smart-doc.yml` | 接口文档聚合配置 |
| `smart-maxkb.yml` | MaxKB 对接配置 |
| `gateway/smart-gateway-dev.json` | 网关路由示例（JSON） |

导入后务必把数据源、Redis、Asterisk、模型 API Key、MaxKB 地址改成实际值。

### 6.3 服务清单与启动顺序

| 顺序 | 服务 | 端口 | 启动类 |
| --- | --- | --- | --- |
| 1 | smart-gateway | 9000 | `GatewayApplication` |
| 2 | smart-auth | 9001 | `AuthStartApplication` |
| 3 | smart-system | 9002 | `SystemStartApplication` |
| 3 | smart-user | 9003 | `UserStartApplication` |
| 3 | smart-resource | 9004 | `ResourceStartApplication` |
| 3 | smart-aster | 9010 | `SmartAsterStartApplication` |
| 3 | smart-maxkb | 9011 | `MaxkbStartApplication` |
| 3 | smart-log | 17000 | `LogStartApplication` |
| 4 | smart-doc | 18000 | `DocStartApplication` |
| 4 | smart-admin | 8868 | `AdminStartApplication` |

前置条件：Nacos、MySQL、Redis 先启动；Asterisk 可稍后启动，但通话功能依赖它。

### 6.4 启动命令

```bash
java -jar smart-gateway/target/smart-gateway-exec.jar
java -jar smart-auth/target/smart-auth-exec.jar
java -jar smart-system/target/smart-system-exec.jar
java -jar smart-user/target/smart-user-exec.jar
java -jar smart-resource/target/smart-resource-exec.jar
java -jar smart-log/target/smart-log-exec.jar
java -jar smart-aster/target/smart-aster-exec.jar
java -jar smart-maxkb/target/smart-maxkb-exec.jar
java -jar smart-doc/target/smart-doc-exec.jar
java -jar smart-admin/target/smart-admin-exec.jar
```

### 6.5 Jib 构建镜像

```bash
cd backend
mvn clean compile jib:dockerBuild   # 构建到本地 Docker
# 或 mvn clean compile jib:build    # 推送到 docker.qidiangk.com（需仓库凭据）
```

注意：

- jib 默认注入 `--spring.profiles.active=test` 与 `SW_AGENT_COLLECTOR_BACKEND_SERVICES=127.0.0.1:11800`，生产环境需按实际情况调整。
- 基础镜像为 `registry.cn-hangzhou.aliyuncs.com/dockerhub_mirror/java:17-anolis`，内网环境需替换为可访问的镜像源。

### 6.6 deploy.sh 说明

`backend/script/app/deploy.sh` 支持 `base | core | stop | stopCore | pull | rm | rmiNoneTag`。但当前源码包内 `script/app/docker-compose.yml` 只定义了 Asterisk 服务，`base`/`core` 引用的 Nacos、Sentinel、Seata、SkyWalking 及各微服务并未包含在该编排中，直接执行会因服务未定义而失败。生产微服务编排需自行补齐，或采用 6.4 的逐服务启动方式。

---

## 7. Asterisk 部署

### 7.1 镜像来源

| 方式 | 镜像 | 说明 |
| --- | --- | --- |
| 预构建镜像 | `docker.qidiangk.com/smart/asterisk:22` | 开箱即用，推荐 |
| 源码构建 | `smart/asterisk:22` | 需自备 `asterisk-22.11.0.tar.gz` |

源码构建：

```bash
cd backend/script/app/asterisk/images
# 需要先放入 asterisk-22.11.0.tar.gz（源码包未包含）
docker build -t smart/asterisk:22 .
```

镜像基于 `andrius/asterisk:22`，额外编译 G.729 转码模块（`codec_g729`）。否则通话协商到 G.729 时 AudioSocket 会报：

```text
Unable to find a codec translation path: (slin) -> (g729)
```

`asterisk-codec-g729.tar.gz` 与 `bcg729.tar.gz` 已随源码提供。

### 7.2 Docker 启动

方式一：仓库预构建镜像（`backend/script/app/docker-compose.yml`）：

```bash
cd backend/script/app
docker-compose up -d asterisk
```

方式二：本地构建镜像（`backend/script/app/asterisk/docker-compose.yml`）：

```bash
cd backend/script/app/asterisk
docker-compose up -d
```

两者均使用 `network_mode: host`，RTP `10000-20000/udp` 直接使用宿主机端口。生产环境推荐 host 网络，避免 NAT 引起的单通问题。

### 7.3 关键配置

| 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `DB_HOST` / `DB_PORT` | `127.0.0.1` / `3306` | Asterisk ODBC 数据库地址 |
| `DB_USERNAME` / `DB_PASSWORD` | `root` / `Mowen1998` | ODBC 账号 |
| `DB_DATABASE` | `asterisk` | ODBC 库名 |
| `EXTERNAL_ADDRESS` | 无 | 公网/NAT 外部地址，写入 `pjsip.conf` 的 `external_media_address` / `external_signaling_address` |
| `AGI_HOST` | `smartaster` | FastAGI 地址，如 `192.168.1.4:4573` |

容器入口脚本 `entrypoint.sh` 启动时会自动：

1. 若 `/etc/odbc.ini` 缺失，按 `DB_*` 生成；
2. 替换 `res_odbc.conf` 中的账号密码占位符；
3. 按 `EXTERNAL_ADDRESS` 改写 `pjsip.conf`；
4. 替换 `extensions.conf` 中的 `{{AGI_HOST}}`。

> **库名必须统一**：`DB_DATABASE` 要与导入 `mysql_asterisk.sql` 的库一致。后端 README 建库为 `smartaster_asterisk`，而 compose 默认是 `asterisk`，二选一并在后端 `DB_ASTERISK_NAME` 与 Asterisk `DB_DATABASE` 两端保持一致。

### 7.4 通话链路自检

```bash
docker exec -it asterisk asterisk -rx "pjsip show endpoints"
docker exec -it asterisk asterisk -rx "pjsip show registrations"
docker exec -it asterisk asterisk -rx "core show channels"
docker exec -it asterisk asterisk -rx "odbc show"
```

内置测试号码（`extensions.conf`）：

| 号码 | 用途 |
| --- | --- |
| `8001` | 回音测试，验证软电话双向音频（不依赖后端/智能体） |
| `8000` | 内部测试呼入默认 AI 智能体 |
| `1XXX` | 坐席分机互拨 |
| 其他 | 进入 `outbound-dialer`，由 `callout.agi` 处理 |

呼入/呼出分别通过 `agi://{{AGI_HOST}}/call.agi?type=1`、`type=2` 回调 Java 服务，FastAGI 端口默认 `4573`。

---

## 8. 前端部署

前端完整说明见 `frontend/DEPLOYMENT.md`，以下为速查。

### 8.1 本地开发

```bash
cd frontend
npm ci
cp .env.example .env.local      # Windows: copy .env.example .env.local
npm run dev
```

访问 `http://localhost:5173`。`.env.local` 关键项：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `VITE_API_TARGET` | `http://127.0.0.1:9999` | Vite `/api` 代理目标，仅 dev 生效 |
| `VITE_API_BASE_URL` | `/api` | 前端请求前缀 |
| `VITE_CLIENT_CODE` | `admin` | 登录客户端编码 |
| `VITE_CLIENT_SECRET` | `SCewmm` | 登录客户端密钥，须与 `tb_core_client` 一致 |
| `VITE_BASE` | `/` | 部署基础路径 |

### 8.2 生产构建

```bash
npm ci
npm run build
# 产物 dist/
```

`dist/` 必须通过 HTTP 访问，不能以 `file://` 直接双击打开，否则 ES Module 与路由会被浏览器安全策略拦截。子目录部署需在构建时设置 `VITE_BASE`（如 `/smartcall/`）。

### 8.3 Nginx 裸机

配置文件：`frontend/deploy/nginx/smartcall.conf`，至少修改 `server_name`、`root`、`proxy_pass`：

```nginx
location /api/ {
    proxy_pass http://127.0.0.1:9999/;   # 末尾 / 用于去掉 /api 前缀
    proxy_read_timeout 3600s;
    proxy_buffering off;                 # SSE/实时通话事件
}

location / {
    try_files $uri $uri/ /index.html;    # Vue Router history 回退
}
```

```bash
sudo nginx -t && sudo systemctl reload nginx
```

`/assets/*` 设置一年 immutable 缓存，`/index.html` 设置 `no-cache`，保证发版后立即生效且支持回滚。

### 8.4 Docker

```bash
cd frontend
docker compose up -d --build
# 访问 http://服务器IP:8088
```

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `WEB_PORT` | `8088` | 宿主机端口 |
| `API_UPSTREAM` | `http://host.docker.internal:9999` | 后端地址，末尾不要加 `/` |
| `VITE_BASE` | `/` | 构建参数，子目录部署需重建镜像 |

健康检查：

```bash
curl -fsS http://127.0.0.1:8088/healthz
```

> `Dockerfile` 中 `ENV API_UPSTREAM` 默认为 `http://host.docker.internal:8080`，但 `docker-compose.yml` 会覆盖为 `9999`，实际运行以 compose 为准。

### 8.5 后端对接与鉴权

- 登录：`POST /api/smart-auth/auth/login`，请求头 `jpower-auth: Basic base64(clientCode:clientSecret)`。
- 后续请求：`Authorization: jpower <accessToken>`（注意不是 `Bearer`）。
- 收到 `401` 时前端清除登录态并跳转 `/login`。
- 生产推荐同域反代（`/api` → 9999 并去前缀），避免 CORS 与 Cookie 跨域。
- `VITE_CLIENT_SECRET` 必须与 `tb_core_client` 中 `clientCode=admin` 的 `clientSecret` 一致。

---

## 9. 配置参考

### 9.1 后端环境变量（smart-boot）

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `DB_MASTER_ADDRESS` | `127.0.0.1:3306` | 业务库地址（host:port） |
| `DB_MASTER_NAME` | `smartaster` | 业务库名 |
| `DB_MASTER_USERNAME` | `root` | 业务库用户 |
| `DB_MASTER_PASSWORD` | `Mowen1998` | 业务库密码 |
| `DB_ASTERISK_ADDRESS` | `127.0.0.1:3306` | Asterisk 库地址 |
| `DB_ASTERISK_NAME` | `smartaster_asterisk` | Asterisk 库名 |
| `DB_ASTERISK_USERNAME` | `root` | Asterisk 库用户 |
| `DB_ASTERISK_PASSWORD` | `12345678` | Asterisk 库密码 |
| `REDIS_HOST` / `REDIS_PORT` | `127.0.0.1` / `6379` | Redis 地址 |
| `REDIS_PASSWORD` / `REDIS_DATABASE` | `123456` / `0` | Redis 密码与库 |
| `ASTERISK_AMI_HOST` / `ASTERISK_AMI_PORT` | `127.0.0.1` / `5038` | AMI 地址 |
| `ASTERISK_AMI_USERNAME` / `ASTERISK_AMI_PASSWORD` | `admin` / `a1b2c3` | AMI 账号 |
| `ASTERISK_AGI_PORT` | `4573` | FastAGI 监听端口 |
| `ASTERISK_MEDIA_STREAM_HOST` | `host.docker.internal` | 媒体流地址，Asterisk 需可访问 |
| `ASTERISK_MEDIA_STREAM_PORT` | `8091` | 媒体流端口 |
| `DASHSCOPE_API_KEY` | 空 | 通义千问 API Key |
| `DASHSCOPE_MODEL` | `qwen3.8-flash` | 对话模型 |
| `DEEPSEEK_API_KEY` | 空 | DeepSeek API Key |
| `DEEPSEEK_MODEL` | `deepseek-v4-pro` | 对话模型 |
| `JPOWER_AI_PRIMARY` | `dashscope` | 主模型提供商 |
| `IVR_ALI_KEY_ID` / `IVR_ALI_KEY_SECRET` / `IVR_ALI_APP_KEY` | 空 | 阿里云 NLS |
| `IVR_DASHSCOPE_API_KEY` | 回退 `spring.ai.dashscope.api-key` | DashScope 语音 Key |
| `IVR_DIANXIN_APP_ID` / `IVR_DIANXIN_APP_KEY` | 空 | 电信 ASR/TTS |
| `MAXKB_USERNAME` / `MAXKB_PASSWORD` | `admin` / `MaxKB@123...` | MaxKB 账号 |
| `MAXKB_BASE_URL` | `http://127.0.0.1:8080/` | MaxKB 内网地址 |
| `MAXKB_EXTERNAL_BASE_URL` | 同 `baseUrl` | MaxKB 外网地址 |
| `JPOWER_FILE_SERVER_PATH` / `JPOWER_FILE_SERVER_DOMAIN` | 空 | 文件存储路径与访问域名 |
| `JPOWER_DEMO_ENABLE` | `false` | 演示模式 |
| `JPOWER_TENANT_ENABLE` | `true` | 多租户开关 |

### 9.2 语音与模型

- **大模型**：`spring.ai.dashscope`（默认 `qwen3.8-flash`）与 `spring.ai.deepseek`（默认 `deepseek-v4-pro`），由 `jpower.ai.primary` 选择主模型。
- **ASR/TTS**：默认 DashScope 引擎，模型 `qwen3-asr-flash-realtime` / `qwen3-tts-flash-realtime`，电话场景采样率 `8000`。`websocket-url` 留空使用官方地址，内网私有化可指向自建语音服务。
- **其他引擎**：阿里云 NLS（`ivr.ali`）、电信（`ivr.dianxin`）。
- **节点覆盖**：IVR 流程节点上的 ASR/TTS 动态配置优先于 `application.yml` 默认值。
- **端到端实时模型**：智能体 `provider=bailian`，通过 `RealtimeModelAdapter` 策略模式对接阿里云百炼 Omni/Audio 系列。

### 9.3 MaxKB

`maxkb.username/password/baseUrl/externalBaseUrl` 对应环境变量 `MAXKB_*`。容器编排 `backend/script/app/maxkb/docker-compose.yml` 使用 `registry.fit2cloud.com/maxkb/maxkb:v2.10.5-lts`，端口 `8080`，数据卷 `./data:/opt/maxkb`。

### 9.4 存储与文件

| 配置 | 说明 |
| --- | --- |
| `jpower.file.server.path` / `domain` | 文件上传存储路径与访问域名，环境变量 `JPOWER_FILE_SERVER_PATH/DOMAIN` |
| `asterisk.voice-root-dir` | 录音与语音文件根目录，默认 `/data/`，需存在且可写 |
| `spring.servlet.multipart.max-file-size` | 单文件上限 10MB |
| `spring.servlet.multipart.max-request-size` | 单次请求上限 20MB |

容器部署时将 `/data/` 挂载为持久卷（如 `smart_voice_data:/data/`），避免录音丢失。

---

## 10. 调试指南

### 10.1 后端本地调试

- **单体模式**：IDE 直接运行 `com.qidiangk.smart.boot.BootStartApplication`，在 Run Configuration 中配置环境变量（数据库、Redis、Asterisk、模型 Key）。
- **微服务模式**：先启动 Nacos，再运行各模块的 `*StartApplication`。若 Nacos 缺少 `smart.yml`，服务会因无数据源在启动后期失败，需先导入配置模板。
- 单体模式无需 Nacos，适合日常开发调试。

### 10.2 远程调试

```bash
java -agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=*:5005 \
  -jar smart-boot/target/smart-boot-exec.jar
```

IDE 中新建 Remote JVM Debug，连接 `5005` 端口。

### 10.3 前端联调

- 后端未启动时 Vite 代理返回 500/504，页面会提示接口错误（不会回退假数据）。
- 快速验证代理连通性：

```bash
curl -i http://localhost:5173/api/actuator/health
```

- 登录态保存在 `localStorage`：`smartcall-token`、`smartcall-user`。
- 修改 `VITE_*` 环境变量后需重启 dev server；生产变量在构建期固化，必须重新构建。

### 10.4 通话链路调试

按以下顺序排查：

1. **SIP 注册**：`pjsip show registrations` 确认分机/中继已注册。
2. **拨号计划**：查看 Asterisk 日志中的 `AGI(agi://...)` 调用与上下文匹配。
3. **FastAGI**：Java 侧 `4573` 端口监听，`AGI_HOST` 从 Asterisk 容器可达。
4. **AMI**：Java 连接 Asterisk `5038`，`manager.conf` 的 secret 与 `ASTERISK_AMI_PASSWORD` 一致。
5. **媒体流**：Asterisk 可访问 `asterisk.media.stream.host:8091`。
6. **单向无声**：检查媒体流地址、RTP `10000-20000/udp`、`EXTERNAL_ADDRESS`、G.729 转码模块是否加载。

> **媒体端口变量注意**：`application.yml` 中 `asterisk.media.stream.port` 写作 `${ASTERISK_MEDIA_HOST:8091}`，与 host 共用同一个变量。跨机部署若把 `ASTERISK_MEDIA_HOST` 设为 IP，会导致端口解析异常。推荐直接设置 Spring 属性对应的环境变量 `ASTERISK_MEDIA_STREAM_HOST`（覆盖 host）和 `ASTERISK_MEDIA_STREAM_PORT=8091`（覆盖 port），或修正配置后重新打包。

### 10.5 ASR/TTS 调试

- 检查各引擎 API Key：DashScope、阿里云 NLS、电信的 Key/Secret/AppKey。
- 确认模型名与采样率：电话场景 `8000`；Qwen-TTS 默认 `24000`，电话使用需显式改为 `8000`。
- 私有化部署：`ivr.dashscope.websocket-url` 指向内网语音服务地址。
- 节点级配置优先：IVR 节点上的 ASR/TTS 配置会覆盖全局配置。
- 端到端实时模型：确认智能体 `provider`、`model`、`apiKey` 正确，采样率由适配器自动协商。

### 10.6 日志与监控

| 项 | 说明 |
| --- | --- |
| Undertow 访问日志 | `server.undertow.accesslog.dir=logs`，相对工作目录 |
| 业务日志 | `jpower.log.mode=file`，默认 Spring Boot 日志，可用 `logging.level.*` 或启动参数调整级别 |
| Actuator | `/actuator/health`、`/actuator/metrics` 等，`management.endpoints.web.exposure.include=*` 已全开 |
| Druid | 慢 SQL 阈值 `5000ms`（`druid.stat.slowSqlMillis`） |
| Knife4j | 单体 `/doc.html`；微服务各服务独立文档，smart-doc（18000）聚合 |
| SkyWalking | jib 注入 `SW_AGENT_COLLECTOR_BACKEND_SERVICES=127.0.0.1:11800`，配置见 `script/docker/skywalking` |
| ELK | `script/elk/docker-compose.yml`（ES 7.5.0、Kibana 90、Logstash 5044），`jpower.log.elk.destination` 指向 Logstash |

> **安全提醒**：生产环境不要对外暴露全部 Actuator 端点。当前 `shutdown` 端点为 `unrestricted`，建议通过防火墙/网关限制访问，或收紧 `management.endpoint.shutdown.access` 配置。

### 10.7 数据库调试

- 双数据源：`master`（`smartaster`）与 `asterisk`（`smartaster_asterisk`）。
- 连接串带 `serverTimezone=Asia/Shanghai`、`nullCatalogMeansCurrent=true`，时区不一致会导致时间字段偏差。
- Asterisk 通过 `res_odbc` + `odbc.ini` 访问 Asterisk 库，账号/库名需与后端一致。
- 常用检查：

```sql
SHOW TABLES FROM smartaster_asterisk;   -- 确认 ps_endpoints、queue_members 存在
SELECT COUNT(*) FROM smartaster.tb_core_client WHERE client_code = 'admin';
```

---

## 11. 常见问题排查

| 现象 | 常见原因 | 处理 |
| --- | --- | --- |
| `java -jar xxx.jar` 提示无主清单属性 | 用了普通 jar 而非可执行 jar | 使用 `*-exec.jar` 启动 |
| 启动报数据源未配置（微服务） | Nacos 未导入 `smart.yml` 或命名空间不对 | 导入配置模板，核对 namespace 与 `server-addr` |
| `Access denied for user 'root'` | 数据库账号密码与实际不一致 | 设置 `DB_MASTER_*` / `DB_ASTERISK_*` |
| Redis `NOAUTH` / `Connection refused` | Redis 密码、地址或端口错误 | 核对 `REDIS_*`，确认 Redis 已启动 |
| Nacos 连接失败 / 403 | 地址、账号或命名空间错误；单体模式不应启用 Nacos | 核对 `spring.cloud.nacos.*`，单体模式保持 `enabled: false` |
| AMI 连接被拒绝 | Asterisk 未启动、`5038` 未开放或账号密码不符 | 检查 Asterisk 状态、`manager.conf`、`ASTERISK_AMI_*` |
| AGI 超时 | Java `4573` 未监听、防火墙拦截、`AGI_HOST` 配置错误 | 检查端口监听与网络连通性 |
| 通话单向无声 | 媒体流地址不可达、RTP 端口未放行、NAT/G.729 转码缺失 | 检查 `ASTERISK_MEDIA_STREAM_HOST`、`10000-20000/udp`、`EXTERNAL_ADDRESS`、G.729 模块 |
| 登录提示“请求头中没有客户端信息” | 未发送 `jpower-auth: Basic ...` | 登录请求头使用 `jpower-auth`，不是 `Authorization` |
| 登录成功但接口 401 | Token 头前缀错误或 Token 过期 | 使用 `Authorization: jpower <token>`，重新登录 |
| 接口 404 | `/api` 前缀未剥离 | `proxy_pass http://127.0.0.1:9999/;` 末尾必须带 `/` |
| 刷新子路由 404 | 未配置 SPA 回退 | 增加 `try_files $uri $uri/ /index.html;` |
| 页面白屏、`/assets/*` 404 | `VITE_BASE` 与部署路径不一致 | 以正确 `VITE_BASE` 重新构建，检查 Nginx `root` |
| 跨域报错 | 前后端分域且网关未放行 | 改为同域反代，或配置精确 Origin 与预检 |
| ASR/TTS 无响应或鉴权失败 | API Key 无效、模型名错误、采样率不匹配 | 核对 Key、模型名与 `sample-rate`，查看节点级配置 |
| 转人工后在线坐席不振铃 | 流程节点配置的是中文坐席组名，而 Asterisk 队列是 ASCII 名；或坐席未真正加入队列、分机未注册 | 部署 `TransferGranter` 队列名映射修复；坐席下线再上线同步队列；用 `queue show <队列名>`、`pjsip show endpoint <分机>` 核对 |
| 接口 502 | 后端未启动或 upstream 地址错误 | `curl 127.0.0.1:9999/actuator/health`，检查 Nginx upstream |
| 端口冲突 | `9999`/`4573`/`8091`/`9010` 等被占用 | 调整端口或停止占用进程 |
| 文件上传失败 | 超过 10MB/20MB 限制或存储路径不可写 | 调整 multipart 限制，检查 `JPOWER_FILE_SERVER_PATH` |
| 多租户数据不可见 | 租户编码不匹配或租户过滤 | 核对登录租户与 `JPOWER_TENANT_ENABLE` |
| 时间显示偏差 | MySQL/容器时区不一致 | 统一 `Asia/Shanghai`，容器设置 `TZ=Asia/Shanghai` |

---

## 12. 上线验收清单

- [ ] MySQL 两个库创建并导入基础脚本，增量脚本按版本执行
- [ ] 后端 `/actuator/health` 返回 `UP`
- [ ] `/doc.html` 可访问（生产按需关闭或加鉴权）
- [ ] 前端 `npm ci && npm run build` 成功，`dist/index.html` 存在
- [ ] 登录、用户信息、通话概览、通话记录接口正常
- [ ] 刷新 `/workspace`、`/call/records` 等子路由不 404
- [ ] Nginx `/api` 反代去前缀，SSE/WebSocket 不被缓冲
- [ ] `/assets/*` 长缓存，`/index.html` 不缓存
- [ ] Asterisk 分机注册正常，`8001` 回音测试双向有声
- [ ] 呼入/外呼测试通话正常，录音可回传
- [ ] ASR/TTS 与大模型 Key 有效，IVR 节点播报正常
- [ ] MaxKB 对接正常（如启用知识库问答）
- [ ] `/data/` 录音目录、文件存储路径已持久化
- [ ] 生产环境 Actuator 未对外暴露，默认密码已修改
- [ ] 日志、监控、证书续期纳入运维

---

## 13. 附录：常用命令

```bash
# ---------- 后端 ----------
cd backend
mvn -DskipTests -pl smart-boot -am package     # 单体包
mvn clean package -DskipTests                  # 全量构建
java -jar smart-boot/target/smart-boot-exec.jar

# 远程调试
java -agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=*:5005 \
  -jar smart-boot/target/smart-boot-exec.jar

# ---------- 前端 ----------
cd frontend
npm ci
npm run dev
npm run build
npm run preview

# ---------- Docker ----------
cd backend/script/boot && docker-compose up -d          # 单体
cd backend/script/app && docker-compose up -d asterisk  # Asterisk
cd backend/script/app/maxkb && docker-compose up -d     # MaxKB
cd frontend && docker compose up -d --build             # 前端

# ---------- Asterisk ----------
docker exec -it asterisk asterisk -rx "pjsip show endpoints"
docker exec -it asterisk asterisk -rx "pjsip show registrations"
docker exec -it asterisk asterisk -rx "core show channels"
docker exec -it asterisk asterisk -rx "odbc show"

# ---------- 健康检查 ----------
curl http://127.0.0.1:9999/actuator/health
curl -i http://localhost:5173/api/actuator/health      # 前端 dev 代理
curl -fsS http://127.0.0.1:8088/healthz                # 前端容器

# ---------- Nginx ----------
sudo nginx -t
sudo systemctl reload nginx
sudo tail -f /var/log/nginx/error.log

# ---------- 数据库 ----------
mysql -uroot -p smartaster < sql/mysql_create_core.sql
mysql -uroot -p smartaster < sql/mysql_smartaster.sql
mysql -uroot -p smartaster_asterisk < sql/mysql_asterisk.sql
```

---

**文档结束**
如实际网关端口、鉴权头或返回体与本文不一致，以 `smart-gateway` 与各业务模块的配置为准，并同步更新对应章节。
