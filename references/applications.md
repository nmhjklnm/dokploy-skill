# Dokploy 应用管理指南

## 目录

1. [概览](#概览)
2. [基础管理功能](#基础管理功能)
3. [高级设置](#高级设置)
4. [资源管理](#资源管理)
5. [存储（卷/挂载）](#存储卷挂载)
6. [键盘快捷键](#键盘快捷键)

---

## 概览

Dokploy 中的应用通常被视为单个服务/容器，因此每个应用都可以在独立的工作区里管理。

---

## 基础管理功能

### General（常规）

- 配置代码来源（GitHub / Git / Docker）
- 配置构建方式（Nixpacks / Dockerfile 等）
- 部署、更新、删除、停止等操作

### Environment（环境变量）

```bash
# 单行变量
DATABASE_URL=postgres://user:pass@host:5432/db

# 多行变量（用双引号包裹）
PRIVATE_KEY="-----BEGIN RSA PRIVATE KEY-----
MIIEowIBAAKCAQEA...
-----END RSA PRIVATE KEY-----"
```

### Monitoring（监控）

展示 4 个图表：
- 内存使用
- CPU 使用
- 磁盘使用
- 网络流量

**说明：**只有在当前页面打开时才会实时刷新。

### Logs（日志）

查看运行中应用的日志与错误信息。

### Deployments（部署）

- 查看最近 10 次部署记录
- 可取消排队中的部署
- 支持 GitHub / Gitea / GitLab / Bitbucket / DockerHub Webhook

### Domains（域名）

- 绑定自定义域名
- 通过 `traefik.me` 生成免费测试域名

---

## 高级设置

### Run Command（运行命令）

在容器内部执行自定义 shell 命令。

```bash
# 调试示例
ls -la /app
cat /app/config.json
```

### Cluster Settings（集群设置）

| 配置项 | 说明 |
|------|------|
| Replicas | 运行实例数量 |
| Registry | 拉取镜像的 Docker Registry |

**重要：**修改配置后务必点击 “Redeploy”。

### Swarm 设置

#### Health Check（健康检查）

```yaml
# 示例配置
Test: ["CMD", "curl", "-f", "http://localhost:3000/health"]
Interval: 30s
Timeout: 10s
Retries: 3
Start Period: 40s
```

#### Restart Policy（重启策略）

| 选项 | 说明 |
|------|------|
| Condition | 触发重启条件（on-failure/any/none） |
| Delay | 重启间隔 |
| Max Attempts | 最大尝试次数 |
| Window | 策略评估时间窗口 |

#### Update Settings（更新设置）

| 选项 | 说明 |
|------|------|
| Parallelism | 并发更新容器数 |
| Delay | 更新间隔 |
| Failure Action | 失败时动作（pause/continue/rollback） |
| Monitor | 更新后的监控时间 |

#### Rollback Config（回滚设置）

更新失败时自动回滚：
- Parallelism：回滚并发数
- Delay：回滚间隔
- Max Failure Ratio：最大允许失败比例

### Mode（模式）

| 模式 | 说明 |
|------|------|
| Replicated | 按指定数量副本运行 |
| Global | 每个节点都运行 |
| Replicated Job | 一次性任务（按副本运行） |

### Network（网络）

- 配置网络名称与别名
- 驱动选项（例如 MTU）

### Labels（标签）

用于服务识别与分类的 Key-Value 元数据：

```yaml
labels:
  environment: production
  team: backend
  version: "1.2.3"
```

---

## 构建服务器

可以使用外部构建服务器，把构建过程从部署服务器中拆分出去。

**优点：**
- 使用更强的构建资源（与部署服务器隔离）
- 一次构建，多台服务器复用
- 与生产环境隔离

**限制：**目前仅支持普通应用（不支持 Docker Compose）。

---

## 资源管理

### 内存设置

| 配置项 | 说明 | 示例 |
|------|------|------|
| Memory Limit | 最大内存使用量 | `256MB`, `1GB`, `2GB` |
| Memory Reservation | 最小预留内存 | `128MB`, `512MB` |

### CPU 设置

| 配置项 | 说明 | 示例 |
|------|------|------|
| CPU Limit | 最大核数 | `2`, `0.5`, `1.5` |
| CPU Reservation | 最小预留核数 | `0.25`, `1` |

**规则：**Reservation 必须小于等于 Limit。

```yaml
# 正确配置
resources:
  limits:
    cpus: "2"
    memory: "1GB"
  reservations:
    cpus: "0.5"
    memory: "256MB"
```

---

## 存储（卷/挂载）

### 挂载类型

| 类型 | 说明 | 场景 |
|------|------|-------------|
| **Bind Mount** | 主机路径 → 容器路径 | 直接访问主机文件 |
| **Volume Mount** | 使用 Docker 管理卷 | 数据持久化、备份 |
| **File Mount** | 挂载单个文件 | 注入配置文件 |

### Bind Mount 示例

```yaml
# 把主机的 /data/uploads 挂载到容器的 /app/uploads
mounts:
  - type: bind
    source: /data/uploads
    target: /app/uploads
```

### Volume Mount 示例

```yaml
# 使用 Docker 命名卷
volumes:
  app-data:
    driver: local

services:
  app:
    volumes:
      - app-data:/app/data
```

### File Mount 示例

```yaml
# 挂载配置文件
mounts:
  - type: file
    source: ../files/config.json
    target: /app/config.json
```

---

## 其它设置

### Redirects（重定向）

通过正则表达式做 URL 重定向，常用于 SEO：

```
# www → non-www 重定向
^https://www\.example\.com(.*)$ → https://example.com$1
```

### Security（安全）

使用 Basic Auth 限制应用访问：

```
Username: admin
Password: ********
```

### Ports（端口）

把主机端口映射到容器内部端口：

```yaml
ports:
  - "8080:3000"   # 主机 8080 → 容器 3000
  - "443:443"    # HTTPS
```

### Traefik

动态管理 HTTP 流量：
- 负载均衡
- SSL 终止
- 基于域名的路由

---

## 键盘快捷键

以 `g` 作为前缀键：

| 快捷键 | 跳转到 |
|--------|----------|
| `g` + `e` | Environment（环境变量） |
| `g` + `d` | Deployments（部署） |
| `g` + `l` | Logs（日志） |
| `g` + `m` | Monitoring（监控） |
| `g` + `a` | Advanced（高级设置） |
