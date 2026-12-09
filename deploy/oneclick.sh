#!/usr/bin/env bash
# ============================================================================
# SmartCall 一键部署脚本（Linux + Docker）
#
# 用法：
#   sudo bash deploy/oneclick.sh              # 首次部署 / 复用已有容器
#   sudo bash deploy/oneclick.sh --build      # 强制重新构建后端/前端镜像
#   sudo bash deploy/oneclick.sh --with-maxkb # 启用 MaxKB（默认不安装）
#
# 功能：
#   1. 检测并安装缺失的 Docker / Docker Compose / curl / openssl（已安装跳过）
#   2. 自动生成 deploy/.env（数据库/Redis 密码、SIP 外网地址等）
#   3. 通过 apt 安装 MySQL、Redis、Maven 与 OpenJDK 17，首次运行自动导入 SQL
#   4. 宿主机 Maven 构建后端 JAR，Docker 运行 Asterisk/后端/前端；MaxKB 默认不安装
#
# 说明：
#   - MySQL、Redis、Maven、JDK 通过 apt 安装在宿主机；Asterisk/后端/前端 运行在 Docker。
#   - 后端 JAR 在宿主机构建，Docker 镜像只包含 JRE，不再拉取 Maven 基础镜像。
#   - Asterisk 使用 host 网络，直接占用 5060/5038/10000-20000 端口。
#   - 重复执行不会重复初始化数据库，也不会覆盖已有 deploy/.env。
# ============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DEPLOY_DIR="$SCRIPT_DIR"
ENV_FILE="$DEPLOY_DIR/.env"
ENV_EXAMPLE="$DEPLOY_DIR/.env.example"
COMPOSE_FILE="$DEPLOY_DIR/docker-compose.yml"
BACKEND_DIR="$PROJECT_ROOT/backend"
FRONTEND_DIR="$PROJECT_ROOT/frontend"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
die()  { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

# ---------- 参数 ----------
FORCE_BUILD=0
WITH_MAXKB=0
for arg in "$@"; do
  case "$arg" in
    -h|--help )
      echo "用法: sudo bash deploy/oneclick.sh [--build] [--with-maxkb]"
      echo "  --build       强制重新构建后端/前端镜像"
      echo "  --with-maxkb  启用 MaxKB（默认不安装）"
      exit 0
      ;;
    --build ) FORCE_BUILD=1 ;;
    --with-maxkb ) WITH_MAXKB=1 ;;
    * ) die "未知参数: $arg（使用 -h 查看帮助）" ;;
  esac
done

# ---------- root ----------
if [ "$(id -u)" -ne 0 ]; then
  if command -v sudo >/dev/null 2>&1; then
    exec sudo -E bash "$SCRIPT_DIR/oneclick.sh" ${FORCE_BUILD:+--build} ${WITH_MAXKB:+--with-maxkb}
  fi
  die "请使用 root 或 sudo 运行本脚本"
fi

# ---------- 操作系统 ----------
PKG=""
detect_os() {
  [ -f /etc/os-release ] || die "无法识别操作系统（缺少 /etc/os-release）"
  # shellcheck disable=SC1091
  . /etc/os-release
  local id
  id="$(echo "${ID:-}" | tr '[:upper:]' '[:lower:]')"
  case "$id" in
    ubuntu|debian|linuxmint|pop|deepin|uos) PKG="apt" ;;
    rocky|almalinux|centos|rhel|fedora|opencloudos|anolis|openeuler|kylin|amzn|ol) PKG="dnf" ;;
    *) die "不支持的操作系统：${ID:-unknown}，请手动安装 Docker 后重试" ;;
  esac
}
detect_os

# ---------- 包管理 ----------
install_pkgs() {
  local pkgs=("$@")
  [ ${#pkgs[@]} -eq 0 ] && return 0
  if [ "$PKG" = "apt" ]; then
    apt-get update -y
    DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
  else
    if command -v dnf >/dev/null 2>&1; then
      dnf install -y "${pkgs[@]}"
    else
      yum install -y "${pkgs[@]}"
    fi
  fi
}

# ---------- Docker / Compose ----------
ensure_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    log "未检测到 Docker，开始安装..."
    case "$PKG" in
      apt)
        install_pkgs ca-certificates curl gnupg
        if ! DEBIAN_FRONTEND=noninteractive apt-get install -y docker.io docker-compose-v2; then
          warn "发行版 Docker 包安装失败，改用官方脚本"
          curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
          sh /tmp/get-docker.sh
        fi
        ;;
      dnf)
        if ! dnf install -y docker docker-compose-plugin; then
          warn "发行版 Docker 包安装失败，改用官方脚本"
          curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
          sh /tmp/get-docker.sh
        fi
        ;;
    esac
  else
    log "Docker 已安装，跳过"
  fi

  command -v docker >/dev/null 2>&1 || die "Docker 安装失败"
  systemctl enable --now docker >/dev/null 2>&1 || service docker start >/dev/null 2>&1 || true
  local i
  for i in $(seq 1 30); do
    if docker info >/dev/null 2>&1; then
      break
    fi
    sleep 2
  done
  docker info >/dev/null 2>&1 || die "Docker 服务未就绪，请执行: systemctl status docker"

  if ! docker compose version >/dev/null 2>&1; then
    log "未检测到 Docker Compose v2，开始安装..."
    case "$PKG" in
      apt) install_pkgs docker-compose-v2 || true ;;
      dnf) install_pkgs docker-compose-plugin || true ;;
    esac
    if ! docker compose version >/dev/null 2>&1; then
      warn "安装独立 Docker Compose 二进制..."
      local arch
      arch="$(uname -m)"
      curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-${arch}" \
        -o /usr/local/bin/docker-compose
      chmod +x /usr/local/bin/docker-compose
    fi
  fi
  if ! docker compose version >/dev/null 2>&1 && ! command -v docker-compose >/dev/null 2>&1; then
    die "Docker Compose 安装失败"
  fi
  log "Docker 与 Docker Compose 已就绪"
}

compose() {
  if docker compose version >/dev/null 2>&1; then
    docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" "$@"
  else
    docker-compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" "$@"
  fi
}

# ---------- Docker Hub 访问 ----------
MIRROR_RETRY=0

ensure_docker_hub_access() {
  if curl -sS --connect-timeout 10 https://registry-1.docker.io/v2/ -o /dev/null 2>/dev/null; then
    log "Docker Hub 可达"
  else
    warn "Docker Hub 不可达，尝试配置镜像加速..."
  fi
  # 始终确保镜像加速已配置（幂等），避免 auth.docker.io 等令牌端点被墙
  configure_docker_mirror || true
}

configure_docker_mirror() {
  if [ -z "${DOCKER_REGISTRY_MIRRORS:-}" ]; then
    warn "未配置 DOCKER_REGISTRY_MIRRORS，跳过镜像加速配置"
    return 1
  fi
  if ! command -v jq >/dev/null 2>&1; then
    install_pkgs jq || true
  fi
  if ! command -v jq >/dev/null 2>&1; then
    warn "jq 不可用，无法自动配置镜像加速，请手动配置 /etc/docker/daemon.json"
    return 1
  fi

  local mirrors_json
  mirrors_json="$(printf '%s' "$DOCKER_REGISTRY_MIRRORS" | tr ',' '\n' | sed '/^[[:space:]]*$/d' | jq -R . | jq -s .)"
  if [ "$mirrors_json" = "[]" ]; then
    warn "DOCKER_REGISTRY_MIRRORS 为空，跳过镜像加速配置"
    return 1
  fi

  local current
  current="$(docker info --format '{{json .RegistryConfig.Mirrors}}' 2>/dev/null || echo '[]')"
  if printf '%s' "$current" | jq -e --argjson mirrors "$mirrors_json" \
    '((($mirrors - (. // [])) | length) == 0)' >/dev/null 2>&1; then
    log "Docker 镜像加速已配置，跳过"
    return 0
  fi

  log "配置 Docker 镜像加速: $DOCKER_REGISTRY_MIRRORS"
  mkdir -p /etc/docker
  local tmp
  tmp="$(mktemp)"
  if [ -f /etc/docker/daemon.json ] && jq empty /etc/docker/daemon.json >/dev/null 2>&1; then
    cp /etc/docker/daemon.json "/etc/docker/daemon.json.bak.$(date +%Y%m%d%H%M%S)"
    jq --argjson mirrors "$mirrors_json" \
      '. + {registry-mirrors: (((.registry-mirrors // []) + $mirrors) | unique)}' \
      /etc/docker/daemon.json > "$tmp"
  else
    if [ -f /etc/docker/daemon.json ]; then
      warn "现有 /etc/docker/daemon.json 不是合法 JSON，将备份后覆盖"
      cp /etc/docker/daemon.json "/etc/docker/daemon.json.bak.$(date +%Y%m%d%H%M%S)"
    fi
    jq -n --argjson mirrors "$mirrors_json" '{registry-mirrors: $mirrors}' > "$tmp"
  fi
  mv "$tmp" /etc/docker/daemon.json
  chmod 644 /etc/docker/daemon.json

  systemctl restart docker >/dev/null 2>&1 || service docker restart >/dev/null 2>&1 || true
  local i
  for i in $(seq 1 30); do
    if docker info >/dev/null 2>&1; then
      break
    fi
    sleep 2
  done
  docker info >/dev/null 2>&1 || die "配置镜像加速后 Docker 未就绪"
  log "Docker 镜像加速配置完成"
}

# ---------- MySQL（宿主机安装） ----------
mysql_admin() {
  if [ -n "${MYSQL_ROOT_PASSWORD:-}" ] && mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1; then
    mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$@"
  elif mysql -uroot -e 'SELECT 1' >/dev/null 2>&1; then
    mysql -uroot "$@"
  else
    die "无法连接 MySQL，请检查 deploy/.env 中的 MYSQL_ROOT_PASSWORD，或确认 root 可通过 auth_socket 登录"
  fi
}

set_mysql_root_password() {
  if [ -z "${MYSQL_ROOT_PASSWORD:-}" ]; then
    die "MYSQL_ROOT_PASSWORD 为空，无法设置 MySQL root 密码"
  fi
  if mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1; then
    return
  fi
  if ! mysql -uroot -e 'SELECT 1' >/dev/null 2>&1; then
    die "无法以 auth_socket 连接 MySQL，无法设置 root 密码"
  fi
  mysql -uroot <<SQL
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '${MYSQL_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
SQL
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1 \
    || die "MySQL root 密码设置失败"
}

configure_mysql_bind() {
  local conf=""
  if [ -f /etc/mysql/mysql.conf.d/mysqld.cnf ]; then
    conf=/etc/mysql/mysql.conf.d/mysqld.cnf
  elif [ -f /etc/mysql/mariadb.conf.d/50-server.cnf ]; then
    conf=/etc/mysql/mariadb.conf.d/50-server.cnf
  elif [ -f /etc/my.cnf ]; then
    conf=/etc/my.cnf
  fi
  if [ -z "$conf" ]; then
    warn "未找到 MySQL 配置文件，跳过 bind-address 配置"
    return
  fi
  if grep -q '^bind-address = 0.0.0.0' "$conf"; then
    return
  fi
  if grep -q '^bind-address' "$conf"; then
    sed -i 's/^bind-address.*/bind-address = 0.0.0.0/' "$conf"
  else
    echo 'bind-address = 0.0.0.0' >> "$conf"
  fi
  systemctl restart mysql >/dev/null 2>&1 || systemctl restart mariadb >/dev/null 2>&1 \
    || systemctl restart mysqld >/dev/null 2>&1 || service mysql restart >/dev/null 2>&1 || true
  local i
  for i in $(seq 1 30); do
    if mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1; then
      break
    fi
    sleep 2
  done
  mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1 \
    || die "MySQL 重启后未就绪"
  log "MySQL bind-address 已配置为 0.0.0.0"
}

ensure_mysql() {
  if ! command -v mysqld >/dev/null 2>&1 && ! command -v mariadbd >/dev/null 2>&1; then
    log "未检测到 MySQL，开始安装 mysql-server..."
    install_pkgs mysql-server
  else
    log "MySQL 已安装，跳过"
  fi

  systemctl enable --now mysql >/dev/null 2>&1 \
    || systemctl enable --now mariadb >/dev/null 2>&1 \
    || systemctl enable --now mysqld >/dev/null 2>&1 \
    || service mysql start >/dev/null 2>&1 || true

  local i
  for i in $(seq 1 60); do
    if mysql -uroot -e 'SELECT 1' >/dev/null 2>&1 || mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1; then
      break
    fi
    sleep 2
  done
  if ! mysql -uroot -e 'SELECT 1' >/dev/null 2>&1 && ! mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -e 'SELECT 1' >/dev/null 2>&1; then
    die "MySQL 未就绪，请执行: systemctl status mysql"
  fi

  set_mysql_root_password
  configure_mysql_bind
}

# ---------- Redis（宿主机安装） ----------
configure_redis() {
  local conf=""
  if [ -f /etc/redis/redis.conf ]; then
    conf=/etc/redis/redis.conf
  elif [ -f /etc/redis.conf ]; then
    conf=/etc/redis.conf
  fi
  if [ -z "$conf" ]; then
    warn "未找到 Redis 配置文件，跳过 bind/port/requirepass 配置"
    return
  fi

  if grep -q '^bind ' "$conf"; then
    sed -i 's/^bind .*/bind 0.0.0.0/' "$conf"
  else
    echo 'bind 0.0.0.0' >> "$conf"
  fi

  if grep -q '^port ' "$conf"; then
    sed -i "s/^port .*/port ${REDIS_PORT}/" "$conf"
  else
    echo "port ${REDIS_PORT}" >> "$conf"
  fi

  if grep -q '^requirepass ' "$conf"; then
    sed -i "s/^requirepass .*/requirepass ${REDIS_PASSWORD}/" "$conf"
  else
    echo "requirepass ${REDIS_PASSWORD}" >> "$conf"
  fi

  systemctl restart redis-server >/dev/null 2>&1 || systemctl restart redis >/dev/null 2>&1 \
    || service redis-server restart >/dev/null 2>&1 || true
  local i
  for i in $(seq 1 30); do
    if redis-cli -h 127.0.0.1 -p "$REDIS_PORT" -a "$REDIS_PASSWORD" ping >/dev/null 2>&1; then
      break
    fi
    sleep 2
  done
  redis-cli -h 127.0.0.1 -p "$REDIS_PORT" -a "$REDIS_PASSWORD" ping >/dev/null 2>&1 \
    || die "Redis 重启后未就绪，请检查 redis-server 日志"
  log "Redis bind/port/requirepass 已配置"
}

ensure_redis() {
  if ! command -v redis-server >/dev/null 2>&1; then
    log "未检测到 Redis，开始安装 redis-server..."
    install_pkgs redis-server
  else
    log "Redis 已安装，跳过"
  fi

  systemctl enable --now redis-server >/dev/null 2>&1 \
    || systemctl enable --now redis >/dev/null 2>&1 \
    || service redis-server start >/dev/null 2>&1 || true

  local i
  for i in $(seq 1 30); do
    if redis-cli -p "${REDIS_PORT:-6379}" ping >/dev/null 2>&1 \
      || redis-cli -p "${REDIS_PORT:-6379}" -a "$REDIS_PASSWORD" ping >/dev/null 2>&1; then
      break
    fi
    sleep 2
  done
  if ! redis-cli -p "${REDIS_PORT:-6379}" ping >/dev/null 2>&1 \
    && ! redis-cli -p "${REDIS_PORT:-6379}" -a "$REDIS_PASSWORD" ping >/dev/null 2>&1; then
    die "Redis 未就绪，请执行: systemctl status redis-server"
  fi

  configure_redis
}

# ---------- Maven（宿主机构建后端 JAR） ----------
ensure_maven() {
  if ! command -v mvn >/dev/null 2>&1; then
    log "未检测到 Maven，开始安装 maven..."
    install_pkgs maven
  else
    log "Maven 已安装，跳过"
  fi

  # Ubuntu 的 maven 包可能默认带 JDK 11，项目要求 Java 17
  local java_major=0
  if command -v java >/dev/null 2>&1; then
    java_major="$(java -version 2>&1 | awk -F'"' '/version/{print $2; exit}' | cut -d. -f1)"
  fi
  if [ "${java_major:-0}" -lt 17 ]; then
    log "安装 OpenJDK 17..."
    install_pkgs openjdk-17-jdk
  fi

  local jdk17
  jdk17="$(ls -d /usr/lib/jvm/java-17-openjdk-* 2>/dev/null | head -n1 || true)"
  if [ -n "$jdk17" ]; then
    export JAVA_HOME="$jdk17"
    export PATH="$JAVA_HOME/bin:$PATH"
  fi

  java_major="$(java -version 2>&1 | awk -F'"' '/version/{print $2; exit}' | cut -d. -f1)"
  if [ "${java_major:-0}" -lt 17 ]; then
    die "未找到 JDK 17，请先安装 openjdk-17-jdk（项目要求 Java 17）"
  fi
  log "Maven 与 JDK 17 已就绪"
  mvn -version 2>&1 | head -n1
}

build_backend_jar() {
  log "使用宿主机 Maven 构建后端 JAR（首次需下载依赖，耗时较长）..."
  (cd "$BACKEND_DIR" && mvn -B -Dmaven.test.skip=true -pl smart-boot -am package)
  cp "$BACKEND_DIR/smart-boot/target/smart-boot-exec.jar" "$BACKEND_DIR/smart-boot-exec.jar"
  log "后端 JAR 构建完成: $BACKEND_DIR/smart-boot-exec.jar"
}

# ---------- 基础工具 ----------
ensure_base_tools() {
  local missing=()
  command -v curl >/dev/null 2>&1 || missing+=(curl)
  command -v openssl >/dev/null 2>&1 || missing+=(openssl)
  if [ ${#missing[@]} -gt 0 ]; then
    log "安装基础工具: ${missing[*]}"
    install_pkgs "${missing[@]}"
  else
    log "基础工具已安装，跳过"
  fi
}

random_hex() {
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex 16
  else
    head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n'
  fi
}

detect_host_ip() {
  local ip=""
  if command -v hostname >/dev/null 2>&1; then
    ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
  fi
  if [ -z "$ip" ] && command -v ip >/dev/null 2>&1; then
    ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')"
  fi
  echo "${ip:-127.0.0.1}"
}

set_env_value() {
  local key=$1 value=$2
  if grep -q "^${key}=" "$ENV_FILE"; then
    sed -i "s|^${key}=.*|${key}=${value}|" "$ENV_FILE"
  else
    echo "${key}=${value}" >> "$ENV_FILE"
  fi
}

get_env_value() {
  grep "^$1=" "$ENV_FILE" | head -n1 | cut -d= -f2- | tr -d '\r'
}

prepare_env() {
  [ -f "$ENV_FILE" ] || cp "$ENV_EXAMPLE" "$ENV_FILE"
  # 兼容从 Windows 复制过来的 CRLF 配置，避免值中带 \r
  sed -i 's/\r$//' "$ENV_FILE"

  # 生成缺失的密码
  if [ -z "$(get_env_value MYSQL_ROOT_PASSWORD)" ]; then
    set_env_value MYSQL_ROOT_PASSWORD "$(random_hex)"
  fi
  if [ -z "$(get_env_value MYSQL_PASSWORD)" ]; then
    set_env_value MYSQL_PASSWORD "$(random_hex)"
  fi
  if [ -z "$(get_env_value REDIS_PASSWORD)" ]; then
    set_env_value REDIS_PASSWORD "$(random_hex)"
  fi
  if [ -z "$(get_env_value ASTERISK_AMI_PASSWORD)" ]; then
    set_env_value ASTERISK_AMI_PASSWORD "a1b2c3"
  fi

  # 自动检测 SIP 外网地址
  if [ -z "$(get_env_value EXTERNAL_ADDRESS)" ]; then
    set_env_value EXTERNAL_ADDRESS "$(detect_host_ip)"
  fi

  # MaxKB 外网地址
  if [ -z "$(get_env_value MAXKB_EXTERNAL_BASE_URL)" ]; then
    local ip
    ip="$(get_env_value EXTERNAL_ADDRESS)"
    local port
    port="$(get_env_value MAXKB_PORT)"
    set_env_value MAXKB_EXTERNAL_BASE_URL "http://${ip}:${port:-8080}/"
  fi

  # MaxKB 可选：--with-maxkb 写入 Compose profile，默认不安装
  if [ "$WITH_MAXKB" -eq 1 ]; then
    local profiles
    profiles="$(get_env_value COMPOSE_PROFILES)"
    case ",${profiles}," in
      *,maxkb,*) ;;
      *) set_env_value COMPOSE_PROFILES "${profiles:+${profiles},}maxkb" ;;
    esac
  fi

  # 旧版 .env 可能缺少以下配置，补默认值（已存在但留空表示用户主动关闭）
  if ! grep -q '^DOCKER_REGISTRY_MIRRORS=' "$ENV_FILE"; then
    set_env_value DOCKER_REGISTRY_MIRRORS "https://docker.m.daocloud.io,https://docker.1ms.run,https://hub.rat.dev"
  fi
  if ! grep -q '^ASTERISK_BASE_IMAGE=' "$ENV_FILE"; then
    set_env_value ASTERISK_BASE_IMAGE "andrius/asterisk:22"
  fi
  if ! grep -q '^BACKEND_RUNTIME_IMAGE=' "$ENV_FILE"; then
    set_env_value BACKEND_RUNTIME_IMAGE "eclipse-temurin:17-jre"
  fi
  if ! grep -q '^NODE_IMAGE=' "$ENV_FILE"; then
    set_env_value NODE_IMAGE "node:22-alpine"
  fi
  if ! grep -q '^NGINX_IMAGE=' "$ENV_FILE"; then
    set_env_value NGINX_IMAGE "nginx:1.27-alpine"
  fi

  # 加载最终配置
  set -a
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  set +a

  MYSQL_PORT="${MYSQL_PORT:-3306}"
  REDIS_PORT="${REDIS_PORT:-6379}"
  MAXKB_PORT="${MAXKB_PORT:-8080}"
  WEB_PORT="${WEB_PORT:-8088}"
  MYSQL_DATABASE="${MYSQL_DATABASE:-smartaster}"
  MYSQL_USER="${MYSQL_USER:-smartcall}"
  ASTERISK_IMAGE="${ASTERISK_IMAGE:-docker.qidiangk.com/smart/asterisk:22}"
  ASTERISK_BASE_IMAGE="${ASTERISK_BASE_IMAGE:-andrius/asterisk:22}"
  MAXKB_IMAGE="${MAXKB_IMAGE:-registry.fit2cloud.com/maxkb/maxkb:v2.10.5-lts}"
  BACKEND_RUNTIME_IMAGE="${BACKEND_RUNTIME_IMAGE:-eclipse-temurin:17-jre}"
  NODE_IMAGE="${NODE_IMAGE:-node:22-alpine}"
  NGINX_IMAGE="${NGINX_IMAGE:-nginx:1.27-alpine}"
}

maxkb_enabled() {
  case ",${COMPOSE_PROFILES:-}," in
    *,maxkb,*) return 0 ;;
    *) return 1 ;;
  esac
}

# ---------- 端口检查 ----------
port_in_use() {
  local port=$1
  if command -v ss >/dev/null 2>&1; then
    ss -ltn 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${port}$"
  elif command -v netstat >/dev/null 2>&1; then
    netstat -ltn 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${port}$"
  else
    return 1
  fi
}

preflight_ports() {
  if docker ps --format '{{.Names}}' | grep -q '^smartcall-'; then
    log "检测到已有 SmartCall 容器，跳过端口占用检查"
    return
  fi
  local conflicts=()
  local p
  local ports=("$WEB_PORT" 9999 4573 8091 5060 5038)
  if maxkb_enabled; then
    ports+=("$MAXKB_PORT")
  fi
  for p in "${ports[@]}"; do
    if port_in_use "$p"; then
      conflicts+=("$p")
    fi
  done
  if [ ${#conflicts[@]} -gt 0 ]; then
    warn "以下端口已被占用：${conflicts[*]}"
    warn "请修改 deploy/.env 中的端口，或停止占用程序后重试"
    die "端口冲突，部署中止"
  fi
  log "端口检查通过"
}

# ---------- Asterisk 镜像 ----------
build_asterisk_image() {
  local image_dir="$BACKEND_DIR/script/app/asterisk/images"
  local tarball="$image_dir/asterisk-22.11.0.tar.gz"
  if [ ! -f "$tarball" ]; then
    log "下载 Asterisk 源码包（用于编译 G.729 模块）..."
    curl -fL --retry 3 --connect-timeout 20 \
      "https://downloads.asterisk.org/pub/telephony/asterisk/asterisk-22.11.0.tar.gz" \
      -o "$tarball" || die "下载失败，请手动下载并放置到: $tarball"
  fi

  # 优先使用离线基础镜像，避免 Docker Hub 不可达导致构建失败
  local base_image="$ASTERISK_BASE_IMAGE"
  local base_tar="$image_dir/andrius-asterisk-22-amd64.tar"
  if [ -f "$base_tar" ]; then
    log "检测到离线基础镜像，导入: $base_tar"
    local loaded
    loaded="$(docker load -i "$base_tar" 2>/dev/null | sed -n 's/^Loaded image: //p' | head -n1)"
    if [ -n "$loaded" ]; then
      base_image="$loaded"
    elif docker image inspect andrius/asterisk:22 >/dev/null 2>&1; then
      base_image="andrius/asterisk:22"
    elif docker image inspect andrius/asterisk:latest >/dev/null 2>&1; then
      base_image="andrius/asterisk:latest"
    else
      warn "离线基础镜像导入失败，继续使用: $base_image"
    fi
  fi

  log "本地构建 Asterisk 镜像（基础镜像: ${base_image}，编译较慢，请耐心等待）..."
  docker build --build-arg ASTERISK_BASE_IMAGE="$base_image" -t "$ASTERISK_IMAGE" "$image_dir"
}

ensure_asterisk_image() {
  if docker image inspect "$ASTERISK_IMAGE" >/dev/null 2>&1; then
    log "Asterisk 镜像已存在，跳过: $ASTERISK_IMAGE"
    return
  fi
  log "拉取 Asterisk 镜像: $ASTERISK_IMAGE"
  if docker pull "$ASTERISK_IMAGE"; then
    return
  fi
  warn "预构建 Asterisk 镜像拉取失败，尝试本地构建..."
  build_asterisk_image
}

# ---------- 基础镜像 ----------
pull_base_images() {
  if ! maxkb_enabled; then
    log "无基础镜像需要拉取（MySQL/Redis 为宿主机安装）"
    return
  fi
  if docker image inspect "$MAXKB_IMAGE" >/dev/null 2>&1; then
    log "MaxKB 镜像已存在，跳过拉取"
    return
  fi
  log "拉取 MaxKB 镜像..."
  if ! compose pull maxkb; then
    if [ "$MIRROR_RETRY" -eq 0 ]; then
      MIRROR_RETRY=1
      warn "MaxKB 镜像拉取失败，尝试配置镜像加速后重试..."
      configure_docker_mirror || true
      compose pull maxkb || die "MaxKB 镜像拉取失败，请检查网络，或在 deploy/.env 中将 MAXKB_IMAGE 改为可访问的镜像地址"
    else
      die "MaxKB 镜像拉取失败，请检查网络，或在 deploy/.env 中将 MAXKB_IMAGE 改为可访问的镜像地址"
    fi
  fi
}

# ---------- 应用镜像 ----------
build_app_images() {
  local need=0
  if [ "$FORCE_BUILD" -eq 1 ]; then
    need=1
  fi
  if ! docker image inspect smartcall/backend:latest >/dev/null 2>&1; then
    need=1
  fi
  if ! docker image inspect smartcall/frontend:latest >/dev/null 2>&1; then
    need=1
  fi
  if [ "$need" -eq 0 ]; then
    log "后端/前端镜像已存在，跳过构建（代码更新请加 --build）"
    return
  fi
  # 预构建 JAR 优先：backend/smart-boot-exec.jar 已随源码树附带（3.2.18，含全部累计修复），
  # 免 Maven 构建，新服务器无需访问 Maven 仓库；需要从源码重构建时加 --build-backend
  if [ -f "$BACKEND_DIR/smart-boot-exec.jar" ]; then
    log "检测到预构建后端 JAR（backend/smart-boot-exec.jar），跳过 Maven 构建"
  else
    ensure_maven
    build_backend_jar
  fi
  log "构建后端运行时镜像..."
  compose build backend
  log "构建前端镜像..."
  compose build frontend
}

# ---------- 等待 ----------
wait_container_healthy() {
  local container=$1 timeout=${2:-180}
  local elapsed=0
  while [ "$elapsed" -lt "$timeout" ]; do
    local running status
    running="$(docker inspect -f '{{.State.Running}}' "$container" 2>/dev/null || echo false)"
    if [ "$running" != "true" ]; then
      docker logs --tail 80 "$container" 2>/dev/null || true
      die "$container 已退出，请查看上方日志"
    fi
    status="$(docker inspect -f '{{.State.Health.Status}}' "$container" 2>/dev/null || echo missing)"
    if [ "$status" = "healthy" ]; then
      log "$container 已健康"
      return 0
    fi
    if [ "$status" = "unhealthy" ]; then
      docker logs --tail 80 "$container" 2>/dev/null || true
      die "$container 健康检查失败"
    fi
    sleep 5
    elapsed=$((elapsed + 5))
  done
  docker logs --tail 80 "$container" 2>/dev/null || true
  die "$container 在 ${timeout}s 内未健康"
}

wait_http() {
  local url=$1 name=$2 timeout=${3:-120}
  local elapsed=0
  while [ "$elapsed" -lt "$timeout" ]; do
    if curl -fsS "$url" >/dev/null 2>&1; then
      log "$name 已就绪: $url"
      return 0
    fi
    sleep 3
    elapsed=$((elapsed + 3))
  done
  die "$name 在 ${timeout}s 内未就绪: $url"
}

# ---------- 数据库 ----------
init_database() {
  local marker
  marker="$(mysql_admin -N -e \
    "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='${MYSQL_DATABASE}' AND table_name='deploy_meta';" \
    2>/dev/null || echo 0)"
  if [ "${marker:-0}" -gt 0 ]; then
    log "数据库已初始化，跳过 SQL 导入"
    return
  fi

  log "初始化数据库..."
  mysql_admin <<SQL
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`
  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE DATABASE IF NOT EXISTS \`smartaster_asterisk\`
  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED WITH mysql_native_password BY '${MYSQL_PASSWORD}';
ALTER USER '${MYSQL_USER}'@'%' IDENTIFIED WITH mysql_native_password BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
GRANT ALL PRIVILEGES ON \`smartaster_asterisk\`.* TO '${MYSQL_USER}'@'%';
FLUSH PRIVILEGES;
SQL

  log "导入核心表..."
  mysql_admin "$MYSQL_DATABASE" < "$BACKEND_DIR/sql/mysql_create_core.sql"

  log "导入业务数据..."
  mysql_admin "$MYSQL_DATABASE" < "$BACKEND_DIR/sql/mysql_smartaster.sql"

  log "导入 Asterisk 配置表..."
  mysql_admin smartaster_asterisk < "$BACKEND_DIR/sql/mysql_asterisk.sql"

  mysql_admin "$MYSQL_DATABASE" <<SQL
CREATE TABLE IF NOT EXISTS \`deploy_meta\` (
  \`k\` varchar(50) NOT NULL,
  \`v\` varchar(100) DEFAULT NULL,
  PRIMARY KEY (\`k\`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
INSERT IGNORE INTO \`deploy_meta\` (\`k\`, \`v\`) VALUES ('initialized', '1');
SQL
  log "数据库初始化完成"
}

# ---------- 主流程 ----------
main() {
  log "SmartCall 一键部署开始"
  log "项目目录: $PROJECT_ROOT"

  ensure_base_tools
  ensure_docker
  prepare_env
  ensure_docker_hub_access
  compose config -q || die "docker-compose.yml 配置校验失败"
  preflight_ports

  ensure_mysql
  ensure_redis

  if ! maxkb_enabled; then
    if docker ps -a --format '{{.Names}}' | grep -q '^smartcall-maxkb$'; then
      log "MaxKB 未启用，移除已有 MaxKB 容器（数据卷保留）"
      docker rm -f smartcall-maxkb >/dev/null 2>&1 || true
    fi
  fi

  pull_base_images

  ensure_asterisk_image
  build_app_images

  init_database

  log "启动全部服务..."
  compose up -d
  wait_container_healthy smartcall-backend 300
  wait_http "http://127.0.0.1:${WEB_PORT}/healthz" "前端" 120

  print_summary
}

print_summary() {
  local host_ip
  host_ip="$(get_env_value EXTERNAL_ADDRESS)"
  echo
  echo "============================================================"
  log "SmartCall 一键部署完成"
  echo "------------------------------------------------------------"
  echo "  前端：      http://${host_ip}:${WEB_PORT}/"
  echo "  后端：      http://${host_ip}:9999/"
  echo "  接口文档：  http://${host_ip}:9999/doc.html"
  echo "  MySQL：     宿主机 127.0.0.1:${MYSQL_PORT}（apt 安装）"
  echo "  Redis：     宿主机 127.0.0.1:${REDIS_PORT}（apt 安装）"
  if maxkb_enabled; then
    echo "  MaxKB：     http://${host_ip}:${MAXKB_PORT}/"
  else
    echo "  MaxKB：     未启用（启用：sudo bash deploy/oneclick.sh --with-maxkb）"
  fi
  echo "  Asterisk：  SIP ${host_ip}:5060 / AMI 5038 / AGI 4573 / 媒体 8091"
  echo "------------------------------------------------------------"
  echo "  默认账号：  租户 000000，demo / 123456"
  echo "  配置文件：  $ENV_FILE"
  echo "  查看日志：  docker logs -f smartcall-backend"
  echo "             docker logs -f smartcall-asterisk"
  echo "============================================================"
  echo
  warn "请尽快修改默认密码，并在 $ENV_FILE 中配置 DASHSCOPE_API_KEY / DEEPSEEK_API_KEY"
  warn "首次使用请在坐席配置页让坐席「下线→上线」，同步 Asterisk 队列成员"
}

main "$@"
