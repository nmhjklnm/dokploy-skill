# Dokploy 故障排查指南

## 目录

1. [示例项目：调试脚本](#示例项目调试脚本)
2. [域名/访问问题](#域名访问问题)
3. [挂载/卷问题](#挂载卷问题)
4. [Docker Compose 问题](#docker-compose-问题)
5. [Dokploy UI 无法访问](#dokploy-ui-无法访问)
6. [其它问题](#其它问题)

---

## 示例项目：调试脚本

示例项目里提供了一些用于排查部署问题的脚本。

### 查看部署错误

```bash
# 自动检查最近失败的部署
./.claude/skills/center-skill/scripts/deploy-error-check.sh auto

# 通过指定部署 ID 查看错误
./.claude/skills/center-skill/scripts/deploy-error-check.sh <deploymentId>
```

**输出内容：**
- 部署 ID、状态、创建时间、标题
- 日志路径（需要 SSH 到服务器查看）
- 错误日志内容（会高亮 ERROR/WARNING）
- 排查建议

### 实时监控部署

```bash
./.claude/skills/center-skill/scripts/deploy-watch.sh
```

**监控内容：**
- 部署状态（running → done/error）
- 检测到新的部署
- 状态变更提示
- 最近 5 次部署记录

### 查看部署状态

```bash
./.claude/skills/center-skill/scripts/deploy-monitor.sh
```

**输出信息：**
- 最新一次部署的详细信息（状态、创建时间、标题、部署 ID）
- 最近 10 次部署列表

---

## 域名/访问问题

### 🔧 Traefik 日志配置与排查

遇到域名无法访问的问题，建议先开启 Traefik 日志定位原因。

**1. 在 Traefik 配置里开启日志**

在 Dokploy UI → Settings → Traefik → traefik.yml 中添加下面配置：

```yaml
log:
  level: INFO

accessLog:
  format: json
  filePath: /etc/dokploy/traefik/dynamic/access.log
  fields:
    defaultMode: keep
    headers:
      defaultMode: drop
```

**2. SSH 到服务器查看日志**

```bash
# 登录服务器（使用 config.sh 的 ROOT_SSH_CONNECTION）
ssh root@服务器IP

# 实时查看 Traefik 访问日志
tail -f /etc/dokploy/traefik/dynamic/access.log

# 查看 Traefik 服务日志
docker logs dokploy-traefik --tail 100 -f

# 查看 Traefik 容器状态
docker ps | grep traefik
```

**3. 处理完成后重启相关服务**

```bash
# 重启 Traefik
docker restart dokploy-traefik

# 重启 Dokploy 全部服务（如需要）
docker service update --force dokploy
```

**4. 看日志时重点关注**

| 日志字段 | 含义 |
|----------|----------|
| `OriginStatus` | 后端响应码（502 通常是应用侧问题） |
| `RequestHost` | 请求的域名 |
| `RouterName` | 路由规则是否匹配 |
| `ServiceName` | 实际转发到的服务 |

---

### 应用域名不生效

**检查项：**

1. **检查端口映射**
   - Next.js: 3000
   - Laravel: 8000
   - Django: 8000

2. **建议关闭 Advanced → Ports**

3. **申请 Let's Encrypt 之前先确认域名解析到服务器 IP**

4. **确保应用监听在 `0.0.0.0`**

```javascript
// Vite 配置示例
export default defineConfig({
  preview: {
    port: 3000,
    host: true,  // 监听所有网卡
  }
});
```

### Bad Gateway（502）错误

**常见原因：**

1. **端口不一致** - 检查域名配置的 Container Port 与应用实际端口
2. **只监听在 127.0.0.1** - 需要改为 `0.0.0.0`

```javascript
// Express.js 示例
app.listen(3000, '0.0.0.0', () => {
  console.log('Server running');
});
```

### Template/Compose 场景下出现 404

**原因：**
- **Applications**: 使用 Traefik 文件系统配置（域名变更自动生效）
- **Templates/Compose**: 使用 Traefik 标签（**域名变更后需要重新部署**）

**处理方式：**修改域名后记得重新部署服务。

---

## 挂载/卷问题

### 因挂载导致应用无法启动

在 Docker Swarm 中，如果挂载配置无效，可能会出现“部署成功但不运行”的情况。

**处理：**
1. 校验挂载配置
2. 在 Swarm 区域查看实际报错信息

### Docker Compose 卷挂载规则

文件挂载会自动落到 `files` 目录：

```
/application-name
  /code
  /files
```

**正确写法：**
```yaml
volumes:
  - "../files/my-database:/var/lib/mysql"
  - "../files/my-configs:/etc/my-app/config"
```

**错误写法：**
```yaml
volumes:
  - "/folder:/path/in/container"  # 禁止使用绝对路径
```

### 仓库文件挂载问题

**问题：**开启 AutoDeploy 后，每次部署都会执行 `git clone`，导致仓库内容被重置。

**解决：**把需要保留的文件移到 Dokploy 的 File Mount，并使用 `../files/` 路径引用。

---

## Docker Compose 问题

### 域名不生效

**解决：**通常不需要暴露主机端口，只需要声明容器端口：

```yaml
services:
  app:
    image: dokploy/dokploy:latest
    ports:
      - 3000      # 正确写法（不带主机端口）
      - 80
```

### 应用跑在其它 worker 节点时，UI 看不到日志/监控

当应用被调度到其它 worker 节点上运行时，UI 可能无法访问日志和监控数据。

**原因：**相关数据/容器不在同一节点时，UI 无法直接访问

---

## Dokploy UI 无法访问

### 排查步骤

**1. 检查磁盘空间**

磁盘不足可能导致数据库进入恢复模式。

```bash
# 清理不必要的 Docker 资源
docker system prune -a
docker image prune -a
```

**2. 检查容器状态**

```bash
docker ps
# 检查 4 个核心容器：
# - dokploy
# - dokploy-postgres
# - dokploy-redis
# - dokploy-traefik
```

**3. 查看日志**

```bash
docker service logs dokploy
docker service logs dokploy-postgres
docker service logs dokploy-redis
docker logs dokploy-traefik
```

**4. 数据库连接异常时重启**

```bash
docker service scale dokploy=0
docker service scale dokploy=1
```

**5. Traefik 配置错误**

确认并修复 YAML 结构错误后重启：

```bash
docker restart dokploy-traefik
```

---

## 其它问题

### Docker Swarm 初始化失败

**报错：**`must specify a listening address...`

**解决：**
```bash
curl -sSL https://dokploy.com/install.sh | ADVERTISE_ADDR=your-ip sh
```

### 远程服务器部署时日志加载不出来

**可能原因：**
1. 服务器性能不足（并发处理不住，可能触发 SSL 错误）
2. 磁盘空间不足

### Traefik 网络断开报错

重启时出现网络连接关闭的报错通常是**正常现象**，可以忽略。

---

## 核心检查清单

| 现象 | 检查项 |
|------|----------|
| 域名无法访问 | 端口、监听地址（0.0.0.0）、DNS 配置 |
| 502 Bad Gateway | 端口一致性、应用是否正常运行 |
| 404 Not Found（Compose） | 修改域名后需要重新部署 |
| 挂载后不运行 | 挂载路径有效性、Swarm 日志 |
| UI 无法访问 | 磁盘空间、4 个核心容器状态 |
