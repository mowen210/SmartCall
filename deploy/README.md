# SmartCall 一键部署

`oneclick.sh` 面向 Linux 服务器，自动检测并安装缺失的 Docker / Docker Compose / curl / openssl（已安装跳过），并通过 `apt` 安装 MySQL 与 Redis；Asterisk/MaxKB/后端/前端 用 Docker 启动。

## 使用

```bash
# 首次部署（默认不安装 MaxKB）
sudo bash deploy/oneclick.sh

# 需要启用 MaxKB
sudo bash deploy/oneclick.sh --with-maxkb

# 代码更新后强制重建后端/前端镜像
sudo bash deploy/oneclick.sh --build
```

脚本会自动完成：

1. 安装 Docker / Docker Compose（已安装跳过）；
2. 生成 `deploy/.env`（数据库/Redis 密码、SIP 外网地址；已有文件不覆盖）；
3. 通过 `apt` 安装/启动 MySQL 与 Redis，配置 MySQL root 密码与 `bind-address=0.0.0.0`、Redis `requirepass` 与 `bind=0.0.0.0`；
4. 拉取/构建 Docker 镜像（MaxKB 可选）；
5. 首次运行导入 `backend/sql` 下的建表与初始数据；
6. 启动 Asterisk、后端、前端并等待健康检查；MaxKB 默认不安装，`--with-maxkb` 时一并启动；
7. 输出访问地址。

## 组件与端口

| 组件 | 部署方式 | 端口 |
| --- | --- | --- |
| MySQL | 宿主机 `apt` 安装 | 3306 |
| Redis | 宿主机 `apt` 安装 | 6379 |
| MaxKB（可选） | smartcall-maxkb 容器 | 8080（仅 `--with-maxkb` 启用） |
| Asterisk | smartcall-asterisk 容器（host 网络） | 5060/udp、5038、10000-20000/udp |
| 后端 | smartcall-backend 容器 | 9999、4573、8091 |
| 前端 | smartcall-frontend 容器 | 8088 |

## 常用命令

```bash
cd deploy
docker compose ps
docker compose logs -f --tail=200 backend
docker compose logs -f --tail=200 asterisk
docker compose restart backend
docker compose --profile maxkb up -d     # 手动启用 MaxKB
docker compose --profile maxkb down      # 停止 MaxKB
docker compose down            # 停止（保留数据卷）
docker compose down -v         # 停止并删除数据卷（慎用）
```

## 注意事项

- 建议在 Linux 服务器上运行；WSL2 / Docker Desktop 的 host 网络可能无法被局域网 SIP 话机访问。
- 宿主机需要 Docker、MySQL 与 Redis（脚本通过 `apt` 安装 `mysql-server`、`redis-server`，已安装跳过）；Asterisk/后端/前端 在容器中，MaxKB 可选（默认不安装）。
- MySQL 建议 8.0（Ubuntu 22.04/24.04 默认版本）；MySQL 8.4 默认禁用 `mysql_native_password`，Asterisk ODBC 可能不兼容。
- 脚本会把 MySQL `bind-address` 配置为 `0.0.0.0`（后端容器通过 `host.docker.internal` 连接），并创建 `smartaster`、`smartaster_asterisk` 两个库与业务账号。
- 脚本会把 Redis `bind` 配置为 `0.0.0.0` 并写入 `requirepass`（后端容器通过 `host.docker.internal:6379` 连接）。
- 如果宿主机已有 MySQL/Redis，脚本会复用：请把 `deploy/.env` 的 `MYSQL_ROOT_PASSWORD` / `REDIS_PASSWORD` 改成现有密码。
- MySQL/Redis 默认使用 3306/6379；如修改 `MYSQL_PORT`/`REDIS_PORT`，请同步修改对应服务配置并重启。
- Docker Hub 不可达时，脚本会按 `DOCKER_REGISTRY_MIRRORS` 自动配置 `/etc/docker/daemon.json` 并重启 Docker；可替换为自己的加速地址。
- MaxKB 镜像不在 Docker Hub，如拉取失败请把 `MAXKB_IMAGE` 改为可访问的镜像地址。
- MaxKB 通过 Compose profile 控制：`--with-maxkb` 会把 `COMPOSE_PROFILES=maxkb` 写入 `deploy/.env`；如需关闭，把该变量清空后重新执行脚本（会移除 MaxKB 容器，数据卷保留）。
- Asterisk 使用 host 网络，SIP/RTP 端口直接占用宿主机；如与现有 Asterisk 冲突，请先停止旧服务。
- `EXTERNAL_ADDRESS` 默认自动检测宿主机 IP；公网云服务器请改成公网 IP，并放行 5060/udp、10000-20000/udp。
- 预构建 Asterisk 镜像拉取失败时，脚本会下载 `asterisk-22.11.0.tar.gz` 本地构建，耗时较长。
- 本地构建优先使用 `backend/script/app/asterisk/images/andrius-asterisk-22-amd64.tar` 离线基础镜像（`docker load`）；如没有该文件，可用 `ASTERISK_BASE_IMAGE` 指定镜像加速地址。
- 默认账号：租户 `000000`，`demo` / `123456`；部署后请修改密码。
- MySQL/Redis 密码首次运行写入 `.env` 并应用到服务配置；后续修改 `.env` 后需同步修改 MySQL/Redis 配置并重启。
- 如启用了 ufw/firewalld，请放行 3306/6379（至少允许 Docker 网桥访问）以及 5060/udp、10000-20000/udp。
- MySQL/Redis 是宿主机服务，停止/重启用 `systemctl stop mysql` / `systemctl restart mysql`、`systemctl stop redis-server` / `systemctl restart redis-server`。
- 在 `deploy/.env` 中配置 `DASHSCOPE_API_KEY` / `DEEPSEEK_API_KEY` 后重启后端。
- 部署后让坐席在页面「下线 → 上线」一次，同步 Asterisk 队列成员。
