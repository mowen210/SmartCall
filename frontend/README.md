# SmartCall 前端

SmartCall AI 智能客服呼叫中心管理前端，按 `https://smartcall.qidiangk.com/workspace` 的 Vben Admin 5 信息架构与视觉语言实现。项目覆盖工作台、分析页、数据大屏、系统管理、资源管理、系统日志、模型与音色、IVR、通话记录、线路、外呼任务、坐席与坐席组等完整业务页面。

## 技术栈

| 类别 | 选型 |
| --- | --- |
| 框架 | Vue 3.5（`<script setup>`） |
| 路由 | Vue Router 4（History 模式） |
| 构建 | Vite 6 |
| 样式 | 原生 CSS 设计变量 + 响应式布局 |
| 图标与图表 | 内联 SVG 组件，无第三方 UI / 图标 / 图表依赖 |
| 运行时 | Node.js 20 LTS+（仅构建需要） |

## 快速开始

```bash
# 1. 安装依赖
npm ci

# 2. 配置本地代理（可选，默认 http://127.0.0.1:9999）
copy .env.example .env.local

# 3. 启动开发服务器
npm run dev
```

访问 `http://localhost:5173`，使用演示账号登录：

- 租户编码：`000000`
- 用户名：`demo`
- 密码：`123456`

## 构建与预览

```bash
npm run build
npm run preview
```

构建产物位于 `dist/`，可部署到任意静态服务器。生产环境必须开启 SPA history 回退，并将 `/api/` 去掉前缀后反向代理到单体后端 `9999`，否则刷新子路由会 404、接口无法访问。

## 目录结构

```text
smartcall-frontend/
├─ deploy/nginx/              # 裸机与 Docker 的 Nginx 配置
├─ public/                    # 图标等静态资源
├─ src/
│  ├─ components/             # 应用外壳、图表、图标
│  ├─ config/                 # 菜单树、图标路径
│  ├─ data/                   # 演示数据与通用页面配置
│  ├─ views/
│  │  ├─ call/               # 呼叫中心业务页面
│  │  ├─ system/             # 配置驱动的通用管理页
│  │  ├─ Login.vue
│  │  ├─ Workspace.vue
│  │  ├─ Analytics.vue
│  │  └─ Screen.vue
│  ├─ router.js              # 路由与登录守卫
│  ├─ store.js               # 登录态、主题、标签页、通知
│  └─ styles.css             # 设计变量与全局组件样式
├─ Dockerfile
├─ docker-compose.yml
├─ nginx 配置说明见 DEPLOYMENT.md
└─ vite.config.js
```

## 数据说明

当前版本登录、分析页和通话记录已接入真实后端；坐席、模型、线路、IVR 等页面仍使用演示数据：

- `src/api/`：真实登录、用户信息、通话概览与通话记录接口；
- `src/data/mock.js`：尚未接后端的业务页面演示数据；
- `src/data/resources.js`：21 个系统 / 监控通用页面的字段、筛选器与统计配置。

登录态、主题、标签页保存在 `localStorage`。请求层统一使用 `jpower-auth: Basic ...` 做客户端认证，登录后使用 `Authorization: jpower <token>`；接口前缀、鉴权方式与返回体约定见 [DEPLOYMENT.md](./DEPLOYMENT.md) 第 9 节。

## 部署

完整的裸机 Nginx、HTTPS、Docker、环境变量、后端联调、故障排查与上线验收步骤，见 [DEPLOYMENT.md](./DEPLOYMENT.md)。

最快启动方式：

```bash
docker compose up -d --build
# 访问 http://localhost:8088
```

## 页面清单

- 概览：工作台、分析页、数据大屏（`/screen`）
- 租户设置：租户、部门、岗位、用户、数据权限、角色、客户端、功能、参数、行政区划、字典
- 资源管理：短信配置、对象存储、文件管理
- 系统日志：错误日志、操作日志
- 模型管理：模型设置、音色管理、变量管理、智能体
- 呼叫中心：通话记录、线路管理、外呼任务、IVR 路由、坐席配置、坐席组、坐席通话、坐席呼损
- 系统监控：链路监控、应用监控、ELK 监控
- 网关管理：注册中心、接口限流

## 兼容性

支持最新两个大版本的 Chrome、Edge、Firefox、Safari。推荐 1440×900 及以上分辨率；移动端自动收起侧栏，表格支持横向滚动。
