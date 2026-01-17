# Dokploy 服务器维护指南

## 目录

1. [例行检查](#例行检查)
2. [更新 Dokploy](#更新-dokploy)
3. [Docker 管理](#docker-管理)
4. [磁盘管理](#磁盘管理)
5. [安全检查](#安全检查)
6. [备份策略](#备份策略)
7. [监控](#监控)

---

## 例行检查

### 每日检查

```bash
# 服务器状态检查
ssh root@$SERVER_IP "uptime && df -h && free -h"

# Dokploy 核心服务状态
ssh root@$SERVER_IP "docker ps | grep -E 'dokploy|postgres|redis|traefik'"

# 最近错误日志
ssh root@$SERVER_IP "docker service logs dokploy --since 24h 2>&1 | grep -i error | tail -20"
```

### 每周检查

```bash
# 磁盘占用明细
ssh root@$SERVER_IP "du -sh /var/lib/docker/*"

# 未使用的 Docker 资源
ssh root@$SERVER_IP "docker system df"

# SSL 证书过期检查
echo | openssl s_client -connect example.com:443 -servername example.com 2>/dev/null | openssl x509 -noout -dates
```

---

## 更新 Dokploy

### 查看当前版本

```bash
# Dokploy 版本检查
ssh root@$SERVER_IP "docker inspect dokploy | grep -i version"

# 或者在 UI 的 Settings → About 查看
```

### 更新方式

#### 方法 1：通过 UI 更新（推荐）

1. 打开 Dokploy 控制台
2. 进入 **Settings** → **Server**
3. 点击 **Update**
4. 等待更新完成

#### 方法 2：通过 CLI 更新

```bash
# 登录服务器
ssh root@$SERVER_IP

# 运行 Dokploy 更新脚本（注意：执行远程脚本）
curl -sSL https://dokploy.com/install.sh | sh

# 或者手动更新
docker pull dokploy/dokploy:latest
docker service update --image dokploy/dokploy:latest dokploy
```

### 更新前注意事项

- [ ] 确认当前没有进行中的部署
- [ ] 完成重要数据备份
- [ ] 阅读更新说明（Breaking Changes）
- [ ] 如有需要，提前通知停机窗口

### 更新后检查

```bash
# 服务状态检查
ssh root@$SERVER_IP "docker service ls"

# Dokploy UI 访问测试
curl -sI http://$SERVER_IP:3000 | head -5
```

---

## Docker 管理

### 查看 Docker 版本

```bash
ssh root@$SERVER_IP "docker version"
```

### 更新 Docker

```bash
# Ubuntu/Debian
ssh root@$SERVER_IP "apt update && apt upgrade docker-ce docker-ce-cli containerd.io -y"

# CentOS/RHEL
ssh root@$SERVER_IP "yum update docker-ce docker-ce-cli containerd.io -y"
```

### 查看 Swarm 状态

```bash
# Swarm 节点状态
ssh root@$SERVER_IP "docker node ls"

# Swarm 服务状态
ssh root@$SERVER_IP "docker service ls"
```

### 重启服务

```bash
# 重启指定服务
ssh root@$SERVER_IP "docker service update --force SERVICE_NAME"

# 重启 Dokploy 全部服务
ssh root@$SERVER_IP "docker service update --force dokploy"

# 重启 Traefik
ssh root@$SERVER_IP "docker restart dokploy-traefik"
```

---

## 磁盘管理

### 查看占用

```bash
# 全盘占用
ssh root@$SERVER_IP "df -h"

# Docker 相关占用
ssh root@$SERVER_IP "docker system df -v"

# 各卷占用
ssh root@$SERVER_IP "du -sh /var/lib/docker/volumes/*"
```

### 清理

```bash
# 删除未使用镜像
ssh root@$SERVER_IP "docker image prune -a -f"

# 删除未使用容器
ssh root@$SERVER_IP "docker container prune -f"

# 删除未使用卷（注意：可能导致数据丢失）
ssh root@$SERVER_IP "docker volume prune -f"

# 全部清理（镜像、容器、网络）
ssh root@$SERVER_IP "docker system prune -a -f"
```

### 日志管理

```bash
# Docker 日志文件大小检查
ssh root@$SERVER_IP "du -sh /var/lib/docker/containers/*/*-json.log"

# 配置日志轮转（/etc/docker/daemon.json）
ssh root@$SERVER_IP 'cat > /etc/docker/daemon.json << EOF
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF'

# 重启 Docker（应用配置）
ssh root@$SERVER_IP "systemctl restart docker"
```

---

## 安全检查

### SSH 安全

```bash
# 登录失败尝试检查
ssh root@$SERVER_IP "grep 'Failed password' /var/log/auth.log | tail -20"

# SSH 公钥检查
ssh root@$SERVER_IP "cat ~/.ssh/authorized_keys"
```

### 防火墙

```bash
# UFW 状态检查（Ubuntu）
ssh root@$SERVER_IP "ufw status verbose"

# 仅开放必要端口
ssh root@$SERVER_IP "ufw allow 22/tcp"   # SSH
ssh root@$SERVER_IP "ufw allow 80/tcp"   # HTTP
ssh root@$SERVER_IP "ufw allow 443/tcp"  # HTTPS
ssh root@$SERVER_IP "ufw allow 3000/tcp" # Dokploy（如需要）
```

### 系统更新

```bash
# Ubuntu/Debian
ssh root@$SERVER_IP "apt update && apt upgrade -y"

# 仅安全更新
ssh root@$SERVER_IP "apt update && apt upgrade -y --only-upgrade"
```

### 漏洞扫描

```bash
# 容器镜像扫描（使用 trivy）
ssh root@$SERVER_IP "docker run --rm aquasec/trivy image dokploy/dokploy:latest"
```

---

## 备份策略

### 备份对象

| 对象 | 重要性 | 方法 |
|------|--------|------|
| **数据库** | 高 | pg_dump, mysqldump |
| **卷数据** | 高 | Dokploy 卷备份 |
| **Dokploy 配置** | 中 | 通常包含在 DB 备份中 |
| **Traefik 配置** | 低 | 复制 /etc/dokploy/traefik |

### 备份 Dokploy 数据库

```bash
# Dokploy PostgreSQL 备份
ssh root@$SERVER_IP "docker exec \$(docker ps -qf 'name=dokploy-postgres') pg_dumpall -U postgres > /root/dokploy-backup-\$(date +%Y%m%d).sql"

# 下载到本地
scp root@$SERVER_IP:/root/dokploy-backup-*.sql ./
```

### 自动备份脚本

```bash
#!/bin/bash
# /root/backup.sh

DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/root/backups"

mkdir -p $BACKUP_DIR

# Dokploy DB 备份
docker exec $(docker ps -qf 'name=dokploy-postgres') pg_dumpall -U postgres > $BACKUP_DIR/dokploy-$DATE.sql

# 备份 Traefik 配置
tar -czf $BACKUP_DIR/traefik-$DATE.tar.gz /etc/dokploy/traefik

# 删除 7 天以上的备份
find $BACKUP_DIR -type f -mtime +7 -delete

echo "Backup completed: $DATE"
```

Cron 配置：
```bash
# 每天凌晨 3 点备份
0 3 * * * /root/backup.sh >> /var/log/backup.log 2>&1
```

---

## 监控

### 资源监控

```bash
# 实时资源使用情况
ssh root@$SERVER_IP "docker stats --no-stream"

# 监控指定服务
ssh root@$SERVER_IP "docker stats --no-stream \$(docker ps -qf 'name=dokploy')"
```

### 告警/通知

在 Dokploy UI → Settings → Notifications 中配置：

- **Slack**：填写 Webhook URL
- **Discord**：填写 Webhook URL
- **Email**：配置 SMTP

### 健康检查

```bash
# Dokploy API 健康检查
curl -s http://$SERVER_IP:3000/api/health

# 所有服务健康检查
ssh root@$SERVER_IP "docker service ls --format '{{.Name}}: {{.Replicas}}'"
```

### 接入外部监控

- **UptimeRobot**：HTTP(S) 存活监控
- **Prometheus + Grafana**：指标采集/可视化
- **Netdata**：实时系统监控

---

## 应急响应

### Dokploy 无法访问

```bash
# 1. 服务器连通性检查
ssh root@$SERVER_IP "echo 'OK'"

# 2. Docker 状态检查
ssh root@$SERVER_IP "systemctl status docker"

# 3. 核心服务检查
ssh root@$SERVER_IP "docker ps"

# 4. 磁盘空间检查
ssh root@$SERVER_IP "df -h"

# 5. 重启服务
ssh root@$SERVER_IP "docker service scale dokploy=0 && docker service scale dokploy=1"
```

### 数据库恢复

```bash
# PostgreSQL 恢复模式检查
ssh root@$SERVER_IP "docker logs \$(docker ps -qf 'name=dokploy-postgres') | tail -50"

# 重启服务
ssh root@$SERVER_IP "docker service update --force dokploy-postgres"
```

### 回滚

```bash
# 回滚到上一版本
ssh root@$SERVER_IP "docker service update --rollback dokploy"
```

---

## 检查清单

### 每月维护

- [ ] 检查 Dokploy 更新
- [ ] 更新系统包
- [ ] 清理磁盘
- [ ] 备份恢复演练
- [ ] 检查 SSL 证书有效期
- [ ] 审核安全日志

### 紧急联系

- Dokploy GitHub Issues: https://github.com/Dokploy/dokploy/issues
- Dokploy Discord: https://discord.gg/dokploy
