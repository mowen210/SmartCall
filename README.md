# SmartCall 3.2.4 
本目录保存 SmartCall 3.2.4 的可编译源码，分为后端和前端两部分。

## 目录

- `backend/`：Java / Spring Boot 多模块后端源码（`pom.xml`、`smart-*` 模块、`sql`、部署脚本与配置）。
- `frontend/`：Vue 3 + Vite 前端源码（`src`、`public`、`deploy`、构建配置）。
- `deploy/`：一键部署脚本与 Docker 编排（MySQL、Redis、Asterisk、MaxKB、后端、前端）。

## 构建后端

```bash
cd backend
mvn -DskipTests -pl smart-boot -am package
# 产物：smart-boot/target/smart-boot-exec.jar
```

## 构建前端

```bash
cd frontend
npm ci
npm run build
# 产物：dist/
```

## 说明

- 已排除 `.git`、`target`、`node_modules`、`dist` 等版本库和构建产物。
- 已排除 Asterisk 运行时镜像、SkyWalking agent jar、SQL 数据压缩包和前端 Python 缓存等大体积二进制文件；这些文件不参与源码编译。
- 3.2.4 的关键修复：模型编辑页不再用 `sk-****************` 掩码覆盖真实 API Key；后端也会忽略空值或掩码形式的 `api_key` 更新。

## 部署与调试

完整的部署与调试说明见 [DEPLOY-DEBUG.md](./DEPLOY-DEBUG.md)，涵盖环境准备、数据库初始化、后端构建、单体/微服务部署、Asterisk 与前端部署、配置参考、调试手段和常见问题排查。前端细节另见 [frontend/DEPLOYMENT.md](./frontend/DEPLOYMENT.md)。

## 一键部署

Linux 服务器可直接执行：

```bash
# 默认不安装 MaxKB
sudo bash deploy/oneclick.sh

# 需要启用 MaxKB
sudo bash deploy/oneclick.sh --with-maxkb
```

脚本会自动检测并安装缺失的 Docker / Docker Compose（已安装跳过），通过 `apt` 安装 MySQL 与 Redis，并用 Docker 部署 Asterisk、后端和前端；MaxKB 默认不安装，`--with-maxkb` 可选启用。已存在的组件、镜像和已初始化的数据库会自动跳过。详见 [deploy/README.md](./deploy/README.md)。
