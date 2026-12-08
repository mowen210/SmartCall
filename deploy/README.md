# SmartCall 一键部署

`oneclick.sh` 面向 Linux 服务器，自动检测并安装缺失的 Docker / Docker Compose / curl / openssl（已安装跳过），然后用 Docker 启动完整系统。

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
3. 拉取/构建镜像，启动 MySQL、Redis；
4. 首次运行导入 `backend/sql` 下的建表与初始数据；
5. 启动 Asterisk、后端、前端并等待健康检查；MaxKB 默认不安装，`--with-maxkb` 时一并启动；
6. 输出访问地址。

## 组件与端口

| 组件 | 容器 | 端口 |
| --- | --- | --- |
| MySQL | smartcall-mysql | 3306 |
| Redis | smartcall-redis | 6379 |
| MaxKB（可选） | smartcall-maxkb | 8080（仅 `--with-maxkb` 启用） |
| Asterisk | smartcall-asterisk | 5060/udp、5038、10000-20000/udp（host 网络） |
| 后端 | smartcall-backend | 9999、4573、8091 |
| 前端 | smartcall-frontend | 8088 |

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
- 宿主机只需要 Docker；MySQL/Redis/Asterisk 均运行在容器中，MaxKB 可选（默认不安装）。
- MaxKB 通过 Compose profile 控制：`--with-maxkb` 会把 `COMPOSE_PROFILES=maxkb` 写入 `deploy/.env`；如需关闭，把该变量清空后重新执行脚本（会移除 MaxKB 容器，数据卷保留）。
- 如果宿主机已有 MySQL/Redis 占用 3306/6379，请停止旧服务，或修改 `deploy/.env` 中的 `MYSQL_PORT`/`REDIS_PORT`（后端与 Asterisk 会自动跟随）。
- Asterisk 使用 host 网络，SIP/RTP 端口直接占用宿主机；如与现有 Asterisk 冲突，请先停止旧服务。
- `EXTERNAL_ADDRESS` 默认自动检测宿主机 IP；公网云服务器请改成公网 IP，并放行 5060/udp、10000-20000/udp。
- 预构建 Asterisk 镜像拉取失败时，脚本会下载 `asterisk-22.11.0.tar.gz` 本地构建，耗时较长。
- 默认账号：租户 `000000`，`demo` / `123456`；部署后请修改密码。
- MySQL/Redis 密码在首次启动时写入数据卷；如果数据库已初始化后再修改 `.env` 中的密码，需要同步修改数据库密码或重建数据卷。
- 在 `deploy/.env` 中配置 `DASHSCOPE_API_KEY` / `DEEPSEEK_API_KEY` 后重启后端。
- 部署后让坐席在页面「下线 → 上线」一次，同步 Asterisk 队列成员。
