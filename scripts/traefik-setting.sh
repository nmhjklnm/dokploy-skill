#!/bin/bash
# traefik-setting.sh - Traefik 静态配置检查脚本
#
# 用法:
#   ./traefik-setting.sh --ssh-connection=root@1.2.3.4 [--dokploy-server-url=http://1.2.3.4:3000]
#
# 这个脚本用于查看 Dokploy 服务器上的 Traefik 静态配置（traefik.yml）。

# 设置脚本目录并加载 config.sh
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

# 解析参数
parse_server_params "$@"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Dokploy Traefik 静态配置检查${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "${GREEN}服务器:${NC} $ROOT_SSH_CONNECTION"
[ -n "$DOKPLOY_SERVER_URL" ] && echo -e "${GREEN}Dokploy URL:${NC} $DOKPLOY_SERVER_URL"
echo ""

# Traefik 静态配置文件路径
TRAEFIK_CONFIG="/etc/dokploy/traefik/traefik.yml"

echo -e "${YELLOW}[1/3] Traefik 静态配置 (traefik.yml)${NC}"
echo "----------------------------------------"
ssh "$ROOT_SSH_CONNECTION" "cat $TRAEFIK_CONFIG 2>/dev/null || echo '找不到文件: $TRAEFIK_CONFIG'"
echo ""

echo -e "${YELLOW}[2/3] Traefik 动态配置文件列表${NC}"
echo "----------------------------------------"
ssh "$ROOT_SSH_CONNECTION" "ls -la /etc/dokploy/traefik/dynamic/ 2>/dev/null || echo '找不到目录'"
echo ""

echo -e "${YELLOW}[3/3] Traefik 容器状态${NC}"
echo "----------------------------------------"
ssh "$ROOT_SSH_CONNECTION" "docker ps --filter 'name=traefik' --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'"
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}检查完成${NC}"
echo -e "${GREEN}========================================${NC}"
