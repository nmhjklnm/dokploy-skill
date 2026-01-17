#!/bin/bash
# swagger.sh - Dokploy API（Swagger）检查脚本
#
# 这个脚本用于测试并检查 Dokploy 服务器的 API。
# Swagger UI 需要在浏览器登录后访问。
#
# 用法:
#   ./scripts/swagger.sh --server-url=http://IP:3000 --api-key=YOUR_API_KEY
#
# 示例:
#   ./scripts/swagger.sh --server-url=http://<server_ip>:3000 --api-key=<api_key>

# ==========================================
# 终端颜色
# ==========================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ==========================================
# 参数解析
# ==========================================
DOKPLOY_SERVER_URL=""
DOKPLOY_API_KEY=""

for arg in "$@"; do
  case $arg in
    --server-url=*)
      DOKPLOY_SERVER_URL="${arg#*=}"
      ;;
    --api-key=*)
      DOKPLOY_API_KEY="${arg#*=}"
      ;;
    --help|-h)
      echo "用法: $0 --server-url=URL --api-key=KEY"
      echo ""
      echo "选项:"
      echo "  --server-url=URL   Dokploy 服务器 URL（例如: http://IP:3000）"
      echo "  --api-key=KEY      Dokploy API Key"
      echo "  --help, -h         显示帮助"
      echo ""
      echo "示例:"
      echo "  $0 --server-url=http://<server_ip>:3000 --api-key=<api_key>"
      exit 0
      ;;
  esac
done

# ==========================================
# 必填参数校验
# ==========================================
if [ -z "$DOKPLOY_SERVER_URL" ]; then
  echo -e "${RED}错误：需要提供 --server-url 参数${NC}"
  echo "用法: $0 --server-url=URL --api-key=KEY"
  exit 1
fi

if [ -z "$DOKPLOY_API_KEY" ]; then
  echo -e "${RED}错误：需要提供 --api-key 参数${NC}"
  echo "用法: $0 --server-url=URL --api-key=KEY"
  exit 1
fi

# ==========================================
# API 调用函数
# ==========================================
call_api() {
  local endpoint="$1"
  local method="${2:-GET}"
  local data="$3"

  if [ "$method" == "GET" ]; then
    curl -s -X "$method" \
      "${DOKPLOY_SERVER_URL}/api${endpoint}" \
      -H 'accept: application/json' \
      -H "x-api-key: ${DOKPLOY_API_KEY}"
  else
    curl -s -X "$method" \
      "${DOKPLOY_SERVER_URL}/api${endpoint}" \
      -H 'Content-Type: application/json' \
      -H 'accept: application/json' \
      -H "x-api-key: ${DOKPLOY_API_KEY}" \
      -d "$data"
  fi
}

# ==========================================
# 主流程
# ==========================================
echo -e "${CYAN}======================================${NC}"
echo -e "${CYAN}  Dokploy API（Swagger）检查脚本${NC}"
echo -e "${CYAN}======================================${NC}"
echo ""
echo -e "${BLUE}服务器 URL:${NC} $DOKPLOY_SERVER_URL"
echo -e "${BLUE}Swagger UI:${NC} ${DOKPLOY_SERVER_URL}/swagger（需要在浏览器登录）"
echo ""

# API 连通性测试
echo -e "${YELLOW}[1/4] 正在测试 API 连通性...${NC}"
response=$(call_api "/project.all")
if echo "$response" | grep -q "projectId\|^\[\]"; then
  echo -e "${GREEN}✅ API 连接成功${NC}"
else
  echo -e "${RED}❌ API 连接失败${NC}"
  echo "响应: $response"
  exit 1
fi
echo ""

# 查询项目列表
echo -e "${YELLOW}[2/4] 正在查询项目列表...${NC}"
projects=$(call_api "/project.all" | jq -r '.[] | "\(.name) (ID: \(.projectId))"' 2>/dev/null)
if [ -n "$projects" ]; then
  echo -e "${GREEN}项目列表:${NC}"
  echo "$projects" | while read -r line; do
    echo "  - $line"
  done
else
  echo -e "${YELLOW}没有项目。${NC}"
fi
echo ""

# 主要 API 端点
echo -e "${YELLOW}[3/4] 可用的主要 API 端点:${NC}"
echo ""
echo -e "${CYAN}📁 项目 (Project)${NC}"
echo "  GET  /api/project.all          - 查询所有项目"
echo "  POST /api/project.create       - 创建项目"
echo "  POST /api/project.remove       - 删除项目"
echo ""
echo -e "${CYAN}📦 应用 (Application)${NC}"
echo "  POST /api/application.create   - 创建应用"
echo "  POST /api/application.start    - 启动应用"
echo "  POST /api/application.stop     - 停止应用"
echo "  POST /api/application.redeploy - 重新部署应用"
echo "  POST /api/application.saveEnvironment - 保存环境变量"
echo ""
echo -e "${CYAN}🗄️ 数据库 (Database)${NC}"
echo "  POST /api/postgres.create      - 创建 PostgreSQL"
echo "  POST /api/mysql.create         - 创建 MySQL"
echo "  POST /api/mongo.create         - 创建 MongoDB"
echo "  POST /api/redis.create         - 创建 Redis"
echo ""
echo -e "${CYAN}🌐 域名 (Domain)${NC}"
echo "  POST /api/domain.create        - 创建域名"
echo ""
echo -e "${CYAN}🚀 部署 (Deployment)${NC}"
echo "  GET  /api/deployment.all       - 查询部署列表"
echo ""

# 输出详细信息（可选）
echo -e "${YELLOW}[4/4] 全部项目数据（JSON）:${NC}"
echo ""
call_api "/project.all" | jq '.' 2>/dev/null || call_api "/project.all"
echo ""

echo -e "${CYAN}======================================${NC}"
echo -e "${GREEN}✅ Swagger 检查完成${NC}"
echo ""
echo -e "${BLUE}💡 提示:${NC}"
echo "  - 在浏览器访问 ${DOKPLOY_SERVER_URL}/swagger"
echo "  - 登录 Dokploy 后可在 Swagger UI 里测试 API"
echo "  - API 文档: https://docs.dokploy.com/docs/api"
echo -e "${CYAN}======================================${NC}"
