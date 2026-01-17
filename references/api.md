# Dokploy API 使用说明

Dokploy 提供 RESTful API，用于自动化应用部署、管理与监控。本文整理了 Dokploy API 的常用能力与使用方式。

**官方文档**: https://docs.dokploy.com/docs/api

---

## 示例项目：API 配置

> **说明**：示例项目的 Dokploy API 配置在 `.claude/skills/center-skill/scripts/config.sh` 中。

### 主要配置项

| 变量 | 说明 |
|------|------|
| `DOKPLOY_URL` | `http://<server_ip>:3000` |
| `DOKPLOY_APP_ID` | `<app_id>` |
| `DOKPLOY_API_KEY` | 见 config.sh |

### 通用 API 函数（config.sh）

```bash
# Dokploy API 调用函数
dokploy_api() {
  local endpoint="$1"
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
```

### 示例项目：API 使用示例

```bash
# 加载配置文件
source ./.claude/skills/center-skill/scripts/config.sh

# 查询部署列表
get_deployments | jq '.[] | {status, createdAt, title}'

# 查看最新部署状态
get_latest_status
```

---

## 1. API 认证（Authentication）

### 1.1 生成 API Token

Dokploy API 使用 **JWT Token** 机制。

**生成方式：**
1. 登录 Dokploy 控制台
2. 打开 `/settings/profile`
3. 在 **API/CLI** 区域生成 Token
4. 妥善保存生成的 Token

### 1.2 认证 Header

所有 API 请求都需要带上以下 Header：

```
x-api-key: YOUR-GENERATED-API-KEY
```

---

## 2. API 基本信息

| 项目 | 值 |
|------|-----|
| **Base URL** | `https://your-dokploy-domain.com/api` |
| **认证方式** | API Key（Header：`x-api-key`） |
| **响应格式** | JSON |
| **Swagger UI** | `https://your-dokploy-domain.com/swagger` |

---

## 3. 权限模型

### 3.1 管理员（Admin）
- 可在 Swagger UI 直接测试 API
- 可访问全部 API 端点
- 默认仅已认证的管理员可访问

### 3.2 普通用户
- 默认 **不能** 访问 API
- 管理员可授予的权限：
  - 生成访问 Token 的权限
  - 访问 Swagger UI 的权限

---

## 4. 主要 API 端点

### 4.1 项目 API（Project）

#### 查询所有项目
```bash
curl -X 'GET' \
  'https://your-domain.com/api/project.all' \
  -H 'accept: application/json' \
  -H 'x-api-key: YOUR-API-KEY'
```

#### 创建项目
```bash
curl -X 'POST' \
  'https://your-domain.com/api/project.create' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "name": "my-project",
    "description": "项目描述"
  }'
```

---

### 4.2 应用 API（Application）

#### 创建应用
```bash
curl -X 'POST' \
  'https://your-domain.com/api/application.create' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "name": "my-app",
    "projectId": "project-id-here",
    "appName": "my-app"
  }'
```

#### 启动应用
```bash
curl -X 'POST' \
  'https://your-domain.com/api/application.start' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "applicationId": "app-id-here"
  }'
```

#### 停止应用
```bash
curl -X 'POST' \
  'https://your-domain.com/api/application.stop' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "applicationId": "app-id-here"
  }'
```

#### 重新部署应用
```bash
curl -X 'POST' \
  'https://your-domain.com/api/application.redeploy' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "applicationId": "app-id-here"
  }'
```

#### 保存环境变量
```bash
curl -X 'POST' \
  'https://your-domain.com/api/application.saveEnvironment' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "applicationId": "app-id-here",
    "env": "KEY1=value1\nKEY2=value2"
  }'
```

#### 设置构建类型
```bash
curl -X 'POST' \
  'https://your-domain.com/api/application.saveBuildType' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "applicationId": "app-id-here",
    "buildType": "dockerfile"
  }'
```

**支持的构建类型：**
- `dockerfile` - 使用 Dockerfile
- `heroku_buildpacks` - Heroku Buildpack
- `paketo_buildpacks` - Paketo Buildpack
- `nixpacks` - Nixpacks
- `static` - 静态文件
- `railpack` - Railpack

---

### 4.3 数据库 API

#### 创建 PostgreSQL
```bash
curl -X 'POST' \
  'https://your-domain.com/api/postgres.create' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "name": "my-postgres",
    "projectId": "project-id-here",
    "databaseName": "mydb",
    "databaseUser": "admin",
    "databasePassword": "secure-password"
  }'
```

#### 创建 MySQL
```bash
curl -X 'POST' \
  'https://your-domain.com/api/mysql.create' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "name": "my-mysql",
    "projectId": "project-id-here",
    "databaseName": "mydb",
    "databaseRootPassword": "root-password",
    "databaseUser": "admin",
    "databasePassword": "secure-password"
  }'
```

#### 创建 MongoDB
```bash
curl -X 'POST' \
  'https://your-domain.com/api/mongo.create' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "name": "my-mongo",
    "projectId": "project-id-here",
    "databaseUser": "admin",
    "databasePassword": "secure-password"
  }'
```

#### 创建 Redis
```bash
curl -X 'POST' \
  'https://your-domain.com/api/redis.create' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "name": "my-redis",
    "projectId": "project-id-here"
  }'
```

---

### 4.4 域名 API

#### 创建域名
```bash
curl -X 'POST' \
  'https://your-domain.com/api/domain.create' \
  -H 'Content-Type: application/json' \
  -H 'x-api-key: YOUR-API-KEY' \
  -d '{
    "applicationId": "app-id-here",
    "host": "myapp.example.com",
    "https": true,
    "certificateType": "letsencrypt"
  }'
```

---

### 4.5 部署 API（Deployment）

#### 查询部署列表
```bash
curl -X 'GET' \
  'https://your-domain.com/api/deployment.all?applicationId=app-id-here' \
  -H 'accept: application/json' \
  -H 'x-api-key: YOUR-API-KEY'
```

---

## 5. Swagger UI 使用说明

你可以通过 Swagger UI 以可视化方式测试 API。

### 访问方式
1. 浏览器访问 `https://your-dokploy-domain.com/swagger`
2. 使用 Dokploy 账号登录
3. 点击 “Authorize”
4. 输入 API Key

### Swagger UI 能做什么
- 查看所有可用 API 端点
- 查看每个端点的参数与响应格式
- 使用 “Try it out” 实时测试 API
- 查看请求/响应示例

---

## 6. 错误处理

### 常见 HTTP 状态码

| 状态码 | 说明 |
|-----------|------|
| `200` | 成功 |
| `201` | 创建成功 |
| `400` | 请求错误（参数错误） |
| `401` | 认证失败（API Key 缺失或无效） |
| `403` | 无权限 |
| `404` | 资源不存在 |
| `500` | 服务器内部错误 |

### 401 Unauthorized 排查

1. **检查 API Key**：确认 `x-api-key` Header 是否正确
2. **检查有效期**：确认 Token 未过期
3. **检查权限**：确认账号对该 API 有访问权限

---

## 7. 实用示例

### 7.1 新建项目并部署应用（完整流程）

```bash
# 设置环境变量
export DOKPLOY_API_KEY="your-api-key"
export DOKPLOY_URL="https://your-dokploy-domain.com/api"

# 1. 创建项目
PROJECT_RESPONSE=$(curl -s -X 'POST' \
  "${DOKPLOY_URL}/project.create" \
  -H 'Content-Type: application/json' \
  -H "x-api-key: ${DOKPLOY_API_KEY}" \
  -d '{"name": "production-app", "description": "生产环境应用"}')

PROJECT_ID=$(echo $PROJECT_RESPONSE | jq -r '.projectId')
echo "项目 ID: $PROJECT_ID"

# 2. 创建应用
APP_RESPONSE=$(curl -s -X 'POST' \
  "${DOKPLOY_URL}/application.create" \
  -H 'Content-Type: application/json' \
  -H "x-api-key: ${DOKPLOY_API_KEY}" \
  -d "{\"name\": \"web-app\", \"projectId\": \"${PROJECT_ID}\", \"appName\": \"web-app\"}")

APP_ID=$(echo $APP_RESPONSE | jq -r '.applicationId')
echo "应用 ID: $APP_ID"

# 3. 设置环境变量
curl -X 'POST' \
  "${DOKPLOY_URL}/application.saveEnvironment" \
  -H 'Content-Type: application/json' \
  -H "x-api-key: ${DOKPLOY_API_KEY}" \
  -d "{\"applicationId\": \"${APP_ID}\", \"env\": \"NODE_ENV=production\nPORT=3000\"}"

# 4. 部署应用
curl -X 'POST' \
  "${DOKPLOY_URL}/application.redeploy" \
  -H 'Content-Type: application/json' \
  -H "x-api-key: ${DOKPLOY_API_KEY}" \
  -d "{\"applicationId\": \"${APP_ID}\"}"

echo "部署完成！"
```

### 7.2 对接 CI/CD（GitHub Actions 示例）

```yaml
name: Deploy to Dokploy

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - name: Trigger Dokploy Deployment
        run: |
          curl -X 'POST' \
            '${{ secrets.DOKPLOY_URL }}/api/application.redeploy' \
            -H 'Content-Type: application/json' \
            -H 'x-api-key: ${{ secrets.DOKPLOY_API_KEY }}' \
            -d '{"applicationId": "${{ secrets.DOKPLOY_APP_ID }}"}'
```

---

## 8. 注意事项

⚠️ **安全注意：**
- 不要把 API Key 直接写死在代码里
- 使用环境变量或 Secret Manager
- 如发生泄露请立即轮换/重置 Key

⚠️ **使用 API 的注意：**
- API 属于“高权限入口”，请确认自己理解正在执行的操作
- 为避免误操作，建议先在测试环境验证
- Swagger 文档可能与实际 API 有差异，请以最新官方文档为准

---

## 9. 参考链接

- [Dokploy 官方文档](https://docs.dokploy.com/docs/core)
- [Dokploy API 文档](https://docs.dokploy.com/docs/api)
- [Application API 参考](https://docs.dokploy.com/docs/api/reference-application)
- [Dokploy GitHub](https://github.com/Dokploy/dokploy)
