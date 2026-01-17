#!/bin/bash
# config.sh - Dokploy 部署脚本通用配置
#
# 这个文件定义所有部署脚本共享的配置项。
# 其它脚本通过 source 引入使用。
#
# 用法:
#   SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
#   source "$SCRIPT_DIR/config.sh"

# ==========================================
# Dokploy 服务器设置
# ==========================================

# ⚠️ 安全提醒：下面两个值不要写进文件！
# 运行脚本时通过参数传入。
#
# --ssh-connection=root@1.2.3.4
# --dokploy-server-url=http://1.2.3.4:3000
#
# 示例:
#   ./scripts/traefik-setting.sh --ssh-connection=root@1.2.3.4 --dokploy-server-url=http://1.2.3.4:3000

# 参数解析函数（供各脚本调用）
parse_server_params() {
  for arg in "$@"; do
    case $arg in
      --ssh-connection=*)
        ROOT_SSH_CONNECTION="${arg#*=}"
        ;;
      --dokploy-server-url=*)
        DOKPLOY_SERVER_URL="${arg#*=}"
        ;;
    esac
  done

  # Backward-compatible alias used by docs/scripts.
  # Prefer DOKPLOY_SERVER_URL.
  DOKPLOY_URL="${DOKPLOY_SERVER_URL:-}"

  # 必填参数校验
  if [ -z "$ROOT_SSH_CONNECTION" ]; then
    echo -e "${RED}错误：需要提供 --ssh-connection 参数${NC}"
    echo "用法：$0 --ssh-connection=root@IP [--dokploy-server-url=http://IP:3000]"
    exit 1
  fi
}


# Dokploy 应用 ID
# 可选：需要时可以改成从用户输入获取
DOKPLOY_APP_ID=""

# Dokploy API Key
# 可选：需要时可以改成从用户输入获取
# 例如：xxxxyyyzzzz...
DOKPLOY_API_KEY=""


# ==========================================
# 数据库设置
# ==========================================

# PostgreSQL 连接信息
# 可选：需要时可以改成从用户输入获取
# 可从 PostgreSQL 配置中获取
DB_URL="postgresql://${DB_USER}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}"

# ==========================================
# SSH 设置
# ==========================================


# ==========================================
# 站点设置
# ==========================================

# ==========================================
# 终端颜色
# ==========================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ==========================================
# 通用函数
# ==========================================

# 根据部署状态返回图标
get_status_emoji() {
  case "$1" in
    "running") echo "🔵" ;;
    "done") echo "✅" ;;
    "error") echo "❌" ;;
    "cancelled") echo "⚠️" ;;
    "queued") echo "⏳" ;;
    *) echo "⚪" ;;
  esac
}

# 根据部署状态返回颜色
get_status_color() {
  case "$1" in
    "running") echo "$BLUE" ;;
    "done") echo "$GREEN" ;;
    "error") echo "$RED" ;;
    "cancelled") echo "$YELLOW" ;;
    *) echo "$NC" ;;
  esac
}

# Dokploy API 调用
dokploy_api() {
  local endpoint="$1"
  if [ -z "${DOKPLOY_URL:-}" ]; then
    echo -e "${RED}错误：需要提供 --dokploy-server-url 参数${NC}" 1>&2
    exit 1
  fi
  if [ -z "${DOKPLOY_API_KEY:-}" ]; then
    echo -e "${RED}错误：需要提供 DOKPLOY_API_KEY${NC}" 1>&2
    exit 1
  fi
  curl -s "$DOKPLOY_URL$endpoint" -H "x-api-key: $DOKPLOY_API_KEY"
}

# 获取部署列表
get_deployments() {
  dokploy_api "/api/deployment.all?applicationId=$DOKPLOY_APP_ID"
}

# 获取最新部署信息
get_latest_deployment() {
  get_deployments | jq -r '.[0]'
}

# 获取最新部署状态
get_latest_status() {
  get_deployments | jq -r '.[0].status'
}
