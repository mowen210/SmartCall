# syntax=docker/dockerfile:1

# ---------- 构建阶段 ----------
FROM node:22-alpine AS build
WORKDIR /app

# 先复制依赖清单，充分利用 Docker 层缓存
COPY package.json package-lock.json ./
RUN npm ci --include=optional --no-audit --no-fund

COPY . .

# 子目录部署时通过 --build-arg VITE_BASE=/smartcall/ 覆盖
ARG VITE_BASE=/
ENV VITE_BASE=${VITE_BASE}
RUN npm run build && test -f dist/index.html

# ---------- 运行阶段 ----------
FROM nginx:1.27-alpine

RUN rm -f /etc/nginx/conf.d/default.conf
COPY deploy/nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/dist /usr/share/nginx/html

# 后端网关地址。容器内访问宿主机服务时使用 host.docker.internal；
# 若网关也在同一 compose 网络中，可改为 http://smart-gateway:8080
ENV API_UPSTREAM=http://host.docker.internal:8080

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -qO- http://127.0.0.1/healthz || exit 1
