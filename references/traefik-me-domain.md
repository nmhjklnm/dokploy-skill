# 使用 traefik.me 配置 Dokploy 域名

这是一个无需配置 DNS、开箱即用的“通配符域名”服务。

---

## ⚠️ 重要警告：不支持 SSL/HTTPS

**traefik.me 域名无法签发 SSL 证书！**

| 项目 | 状态 | 说明 |
|------|------|------|
| Let's Encrypt HTTP-01 | ❌ 不可用 | Challenge 失败 |
| Let's Encrypt DNS-01 | ❌ 不可用 | 你无法控制 DNS（无法完成验证） |
| traefik.me 通配符证书 | ❌ 已停止 | 服务停止，旧证书已过期/撤销 |
| 自签证书 | ⚠️ 可用 | 浏览器会提示不安全 |

### 为什么不能用 SSL？

1. **Let's Encrypt HTTP-01 会失败**：traefik.me 是“把 IP 嵌进域名”的公共服务，你无法证明域名所有权。

2. **DNS-01 也做不了**：你无法控制 traefik.me 的 DNS 记录。

3. **历史通配符证书已停止**：traefik.me 运营者不再提供通配符证书，旧证书已过期/撤销。

### 只能使用 HTTP

```
✅ 正确用法: http://myapp.<server_ip>.traefik.me
❌ 错误用法: https://myapp.<server_ip>.traefik.me
```

**如果你需要 HTTPS，请购买真实域名并配置证书。**

---

## 什么是 traefik.me？

traefik.me 是一种“魔法域名”服务：把 IP 写进域名里，它就会自动解析到该 IP。

| 域名示例 | 解析结果 |
|------------|-------------|
| `10.0.0.1.traefik.me` | 10.0.0.1 |
| `www.10.0.0.1.traefik.me` | 10.0.0.1 |
| `myapp.<server_ip>.traefik.me` | <server_ip> |
| `api.<server_ip_dash>.traefik.me` | <server_ip> |

**优点：**
- 不需要配置 DNS
- 即刻可用
- 适合开发/测试环境
- 免费

---

## 在 Dokploy 中配置 traefik.me 域名

### 第 1 步：确定域名格式

假设你的 Dokploy 服务器 IP 为 `<server_ip>`：

```
# 点号（.）方式 - 推荐
myapp.<server_ip>.traefik.me

# 短横线（-）方式
myapp.<server_ip_dash>.traefik.me
```

### 第 2 步：在 Dokploy 控制台添加域名

1. 打开 **Dokploy 控制台**
2. 进入 **Project** → 选择 **Application**
3. 打开 **Domains** 标签页
4. 点击 **Add Domain**
5. 填写以下信息：

| 项目 | 值 | 说明 |
|------|-----|------|
| **Host** | `myapp.<server_ip>.traefik.me` | 应用名 + IP + traefik.me |
| **HTTPS** | ❌ 必须关闭 | ⚠️ 无法签发 SSL 证书 |
| **Certificate** | `none` | 不使用证书 |
| **Port** | `80` 或应用端口 | 应用端口 |
| **Path** | `/` | 默认值 |

> ⚠️ **警告**：如果开启 HTTPS，会使用自签证书（TRAEFIK DEFAULT CERT），浏览器会提示不安全；并且 **不可能** 通过 Let's Encrypt 申请证书。

6. 点击 **Create**

### 第 3 步：访问测试

```bash
# 用 HTTP 测试
curl http://myapp.<server_ip>.traefik.me

# 或在浏览器访问
# http://myapp.<server_ip>.traefik.me
```

---

## 通过 API 配置域名

```bash
# 配置环境变量
DOKPLOY_SERVER_URL="http://<server_ip>:3000"
DOKPLOY_API_KEY="your-api-key"
APPLICATION_ID="your-app-id"

# 添加 traefik.me 域名
curl -X 'POST' \
  "${DOKPLOY_SERVER_URL}/api/domain.create" \
  -H 'Content-Type: application/json' \
  -H "x-api-key: ${DOKPLOY_API_KEY}" \
  -d '{
    "applicationId": "'${APPLICATION_ID}'",
    "host": "myapp.<server_ip>.traefik.me",
    "https": false,
    "port": 80,
    "path": "/",
    "certificateType": "none"
  }'
```

---

## 多个应用的域名示例

Dokploy 服务器 IP：`<server_ip>`

| 应用 | traefik.me 域名 |
|-------------|------------------|
| Web | `web.<server_ip>.traefik.me` |
| API | `api.<server_ip>.traefik.me` |
| Admin | `admin.<server_ip>.traefik.me` |
| Dev | `dev.<server_ip>.traefik.me` |
| Staging | `staging.<server_ip>.traefik.me` |

---

## 注意事项

### ❌ HTTPS/SSL 绝对不可用

**traefik.me 只支持 HTTP，无法签发 SSL 证书。**

- ❌ 无法签发 Let's Encrypt 证书（HTTP-01、DNS-01 都会失败）
- ❌ traefik.me 提供的通配符证书已停止（过期/撤销）
- ❌ 在 Dokploy 开启 HTTPS 只能使用自签证书（浏览器会警告）

**如果你需要 SSL，可选方案：**
- 购买真实域名后使用 Let's Encrypt（推荐）
- Cloudflare 域名 + DNS-01 验证申请通配符证书
- 使用 sslip.io 或 nip.io（可进行单独的 HTTP-01 验证）

### 仅用于开发/测试

- ⚠️ **生产环境禁止使用**
- ⚠️ 传输敏感数据请使用真实域名 + HTTPS
- ⚠️ 登录/支付等必须使用 HTTPS

### 验证 DNS 解析

```bash
# 检查解析是否正确
dig myapp.<server_ip>.traefik.me +short
# 输出: <server_ip>

# 或使用 nslookup
nslookup myapp.<server_ip>.traefik.me
```

---

## 故障排查

### 无法访问

1. **端口**：确认应用在正确端口运行
2. **防火墙**：确认 80 端口已放行
3. **Traefik 状态**：
   ```bash
   ssh root@<server_ip> "docker ps | grep traefik"
   ```

### 502 Bad Gateway

- 确认应用正在运行
- 确认应用监听在 `0.0.0.0`
- 查看容器日志：
  ```bash
  ssh root@<server_ip> "docker service logs <service-name> --tail 50"
  ```

---

## 总结

| 步骤 | 说明 |
|------|------|
| 1 | 确定域名格式：`应用名.<server_ip>.traefik.me` |
| 2 | Dokploy 控制台 → Domains → Add Domain |
| 3 | 关闭 HTTPS，配置端口 |
| 4 | 保存后用 HTTP 访问测试 |

**示例：**
- 服务器 IP：`<server_ip>`
- 应用名：`myapp`
- 域名：`http://myapp.<server_ip>.traefik.me`
