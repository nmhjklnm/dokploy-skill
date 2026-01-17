# Cloudflare 域名配置指南

## 目录

1. [SSL 模式概览](#ssl-模式概览)
2. [配置 Full (Strict)](#配置-full-strict)
3. [配置 Flexible](#配置-flexible)
4. [注意事项](#注意事项)

---

## SSL 模式概览

Cloudflare 提供 5 种 SSL 加密模式：

| 模式 | 说明 | 安全级别 |
|------|------|----------|
| **Off** | 不启用加密 | 无 |
| **Flexible** | 仅 Cloudflare ↔ 访问者加密 | 低 |
| **Full** | 端到端加密（允许自签证书） | 中 |
| **Full (Strict)** | 端到端加密 + 校验证书 | 高 |
| **Strict (SSL-Only Origin Pull)** | 强制源站加密 | 最高 |

**推荐：**生产环境使用 **Full (Strict)**

---

## 修改 SSL 模式

1. 打开 Cloudflare 控制台
2. Account Home → 选择域名
3. SSL/TLS → Overview
4. Configure SSL/TLS Encryption
5. 选择模式并保存

---

## 配置 Full (Strict)

### 重要：必须按顺序执行

证书配置方式有两种：

### 方式 1：Let's Encrypt（推荐）

**优点：**自动续期，配置简单

**步骤：**

1. **配置 Cloudflare DNS**
   ```
   Type: A
   Name: api（或你想要的子域名）
   Content: 服务器 IP（例如 1.2.3.4）
   Proxy status: Proxied（橙色云朵）
   ```

2. **在 Dokploy 中配置域名**
   - Domains → Create Domain
   - Host: `api.dokploy.com`
   - HTTPS: **ON**
   - Certificate: **Let's Encrypt**

3. **等待签发证书**（通常 1-2 分钟）

### 方式 2：Cloudflare Origin CA

**优点：**最长 15 年有效期，无需续期

**步骤：**

1. **在 Cloudflare 生成证书**
   - SSL/TLS → Origin Server
   - 点击 Create Certificate
   - 填写 Hostname（例如 `*.example.com`、`example.com`）
   - 选择有效期（最长 15 年）
   - 点击 Create

2. **复制证书内容**
   - Origin Certificate（PEM 格式）
   - Private Key（PEM 格式）

   **警告：Private Key 只在此时显示一次，务必保存！**

3. **在 Dokploy 中注册证书**
   - Settings → Certificates
   - Add Certificate
   - 粘贴证书与私钥

4. **在 Dokploy 中配置域名**
   - Domains → Create Domain
   - Host: `api.example.com`
   - HTTPS: **ON**
   - Certificate: **None**（会自动应用已注册的证书）

---

## 配置 Flexible

**注意：**源站与 Cloudflare 之间的流量不会加密。

**步骤：**

1. **配置 Cloudflare DNS**
   ```
   Type: A
   Name: api
   Content: 服务器 IP
   Proxy status: Proxied
   ```

2. **在 Dokploy 中配置域名**
   - Domains → Create Domain
   - Host: `api.example.com`
   - HTTPS: **OFF**
   - Certificate: **None**

---

## 注意事项

### 区分 Container Port 与 Host Port

| 配置位置 | 用途 |
|----------|------|
| Domains → Container Port | Traefik 内部路由（不对外暴露） |
| Advanced → Ports | 直接暴露主机端口 |

**重要：**Domains 里的 Container Port 必须与应用实际监听端口一致。

### Cloudflare 免费套餐限制

| 支持 | 不支持 |
|------|--------|
| `example.com` | `staging.api.example.com` |
| `api.example.com` | （子域名的子域名） |

**解决：**如需要更深层级子域名，升级付费套餐或使用独立域名。

### 证书 Hostname 必须匹配

使用 Origin CA 时，证书的 Hostname 必须与域名严格匹配：

```
# 证书：*.example.com
api.example.com      # 可用
www.example.com      # 可用
staging.example.com  # 可用

# 证书：example.com
example.com          # 可用
api.example.com      # 不可用（需要通配符）
```

---

## 快速检查清单

### Full (Strict) + Let's Encrypt

- [ ] 在 Cloudflare 添加 A 记录（Proxied）
- [ ] 在 Dokploy 开启 HTTPS
- [ ] Certificate 选择 Let's Encrypt
- [ ] 测试域名访问

### Full (Strict) + Origin CA

- [ ] 在 Cloudflare 生成 Origin CA 证书
- [ ] 安全保存证书与私钥
- [ ] 在 Dokploy Settings 注册证书
- [ ] 在 Dokploy 开启 HTTPS，Certificate 选择 None
- [ ] 测试域名访问

### Flexible

- [ ] 在 Cloudflare 添加 A 记录（Proxied）
- [ ] 在 Dokploy 关闭 HTTPS
- [ ] Certificate 选择 None
- [ ] 测试域名访问
