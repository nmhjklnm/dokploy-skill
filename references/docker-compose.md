# Dokploy Docker Compose 管理指南

## 目录

1. [示例项目：Docker 配置](#示例项目docker-配置)
2. [概览](#概览)
3. [创建 Compose 服务](#创建-compose-服务)
4. [Compose 文件编写规则](#compose-文件编写规则)
5. [卷挂载](#卷挂载)
6. [网络配置](#网络配置)
7. [环境变量](#环境变量)
8. [域名配置](#域名配置)
9. [故障排查](#故障排查)

---

## 示例项目：Docker 配置

> **重要**：示例项目在 Dokploy 部署时 **不使用 docker-compose.yml**，只使用 Dockerfile。

### 本地开发用 docker-compose.yml

仅用于本地开发环境的 docker-compose.yml：

```yaml
# docker-compose.yml（仅本地开发）
services:
  center:
    build:
      context: .
      dockerfile: etc/docker/Dockerfile
    ports:
      - "8080:80"
    volumes:
      - .:/www          # 源码实时生效
      - ./uploads:/uploads  # 上传文件持久保存
```

**启动方式：**
```bash
docker compose up
```

**访问地址：**
- 本地开发：`http://127.0.0.1:8080`
- Browser-Sync：`http://localhost:3000`（执行 `npm run dev` 时）

### Dokploy 部署用 Dockerfile

```dockerfile
# etc/docker/Dockerfile
FROM php:8.4-fpm

# 安装 PHP PDO 驱动（PostgreSQL）+ nginx + GD 库 + APCu
RUN apt-get update \
  && apt-get install -y nginx libpq-dev \
  libpng-dev libjpeg-dev libwebp-dev libfreetype6-dev \
  && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
  && docker-php-ext-install pdo pdo_pgsql gd \
  && pecl install apcu \
  && docker-php-ext-enable apcu \
  && rm -rf /var/lib/apt/lists/*

# 创建 uploads 目录并设置权限
RUN mkdir -p /uploads && chmod 777 /uploads

# 复制 PHP 配置文件（例如上传大小 50M）
COPY etc/php/php.ini /usr/local/etc/php/php.ini

# 设置工作目录并复制源码
WORKDIR /www
COPY . /www

# 应用 nginx 配置
COPY etc/nginx/nginx.conf /etc/nginx/nginx.conf
COPY etc/nginx/conf.d/center.conf /etc/nginx/conf.d/center.conf

# 同时启动 PHP-FPM + Nginx
EXPOSE 80
CMD php-fpm -D && nginx -g "daemon off;"
```

### 本地 vs Dokploy 部署差异

| 项目 | 本地开发 | Dokploy 部署 |
|------|----------|-------------|
| **源码** | 卷挂载（实时生效） | COPY 进镜像 |
| **端口** | 8080:80 | 80（由 Traefik 路由） |
| **docker-compose.yml** | 使用 | 不使用 |
| **Dockerfile** | 使用 | 使用 |

---

## 概览

使用 Docker Compose 可以更方便地部署多容器应用。

**Applications vs Docker Compose：**

| 特性 | Applications | Docker Compose |
|------|-------------|----------------|
| 容器数量 | 单容器 | 多容器 |
| 配置方式 | UI | YAML 文件 |
| 域名生效 | 自动 | 需要重新部署 |
| 复杂拓扑 | 有限制 | 更灵活 |

---

## 创建 Compose 服务

### 通过 UI 创建

1. 打开 **Dokploy 控制台**
2. 选择 **项目（Project）**
3. **Create Service** → **Compose**
4. 输入名称
5. 点击 **Create**
6. 在 **General** 页编写 Compose 文件
7. 点击 **Deploy**

### Git 集成

1. 在 **Source** 中选择 Git Provider
2. 填写仓库 URL
3. 选择分支
4. 指定 Compose 文件路径（默认 `docker-compose.yml`）

---

## Compose 文件编写规则

### 基本结构

```yaml
version: "3.8"

services:
  app:
    image: node:20-alpine
    ports:
      - 3000  # 只声明容器端口（不写主机端口）
    environment:
      - NODE_ENV=production
    volumes:
      - app-data:/app/data

  db:
    image: postgres:15-alpine
    environment:
      POSTGRES_DB: mydb
      POSTGRES_USER: admin
      POSTGRES_PASSWORD: password
    volumes:
      - db-data:/var/lib/postgresql/data

volumes:
  app-data:
  db-data:
```

### 必要规则

#### 1. 端口暴露方式

```yaml
# 正确写法（不带主机端口）
ports:
  - 3000
  - 80

# 错误写法（带主机端口，可能与 Traefik 冲突）
ports:
  - "8080:3000"
```

#### 2. 卷路径

```yaml
# 正确写法（相对路径 + files 目录）
volumes:
  - "../files/data:/app/data"

# 错误写法（绝对路径）
volumes:
  - "/host/path:/container/path"
```

#### 3. 网络（可选）

Dokploy 会自动配置网络，非特殊情况可以省略。

---

## 卷挂载

### 命名卷（Named Volume）- 推荐

```yaml
services:
  app:
    volumes:
      - app-data:/app/data

volumes:
  app-data:  # 必须定义
```

**优点：**
- Docker 自动管理
- 支持备份能力
- 保证数据持久化

### Bind Mount（绑定挂载）

```yaml
services:
  app:
    volumes:
      - "../files/uploads:/app/uploads"
```

**目录结构：**
```
/application-name
  /code       # Git 源码
  /files      # 绑定挂载文件
```

### 查看卷名称

Compose 创建的卷名通常为 `{应用名}_{卷名}`：

```bash
# 查看卷列表
ssh root@$SERVER_IP "docker volume ls | grep 应用名"

# 示例：n8n-compose_n8n_data
```

---

## 网络配置

### 服务间通信

同一个 Compose 文件内的服务可通过服务名互相通信：

```yaml
services:
  app:
    environment:
      DATABASE_URL: postgres://admin:password@db:5432/mydb

  db:
    image: postgres:15
```

### 连接外部网络

当需要连接到其它 Dokploy 服务时：

```yaml
services:
  app:
    networks:
      - default
      - dokploy-network

networks:
  dokploy-network:
    external: true
```

---

## 环境变量

### 内联方式

```yaml
services:
  app:
    environment:
      - NODE_ENV=production
      - DATABASE_URL=postgres://user:pass@db:5432/mydb
```

### Dokploy 的 Environment 页面

除了 Compose 文件，也可以在 Dokploy UI 的 **Environment** 页配置。

**优先级：**Dokploy Environment > Compose 文件

### 敏感信息处理

```yaml
# 在 Compose 文件中引用变量
services:
  app:
    environment:
      - API_KEY=${API_KEY}
```

在 Dokploy Environment 页面设置 `API_KEY=真实值`

---

## 域名配置

### Traefik Label 方式

```yaml
services:
  app:
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.myapp.rule=Host(`myapp.example.com`)"
      - "traefik.http.routers.myapp.entrypoints=websecure"
      - "traefik.http.routers.myapp.tls.certresolver=letsencrypt"
      - "traefik.http.services.myapp.loadbalancer.server.port=3000"
```

### Dokploy UI 方式

1. 选择 Compose 服务
2. 打开 **Domains**
3. 添加域名
4. 点击 **Deploy**（重要：需要重新部署）

**注意：**Compose 的域名修改后必须重新部署才能生效。

---

## 故障排查

### 域名访问 404

**原因：**Compose 使用 Traefik label，修改域名后需要重新部署

**解决：**
```bash
# 重新部署
curl -X POST "http://$SERVER_IP:3000/api/compose.redeploy" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $API_KEY" \
  -d '{"composeId": "COMPOSE_ID"}'
```

### 卷数据丢失

**原因：**
- 执行了 `docker-compose down -v`
- AutoDeploy 初始化了卷

**解决：**
- 重要数据迁移到 Bind Mount（`../files/`）
- 配置命名卷备份

### 服务间连接失败

**检查项：**
1. 服务名是否正确
2. 是否在同一个网络
3. 端口是否正确

```bash
# 检查网络
ssh root@$SERVER_IP "docker network ls"

# 检查容器网络
ssh root@$SERVER_IP "docker inspect CONTAINER_ID | grep -A 20 'Networks'"
```

### 查看日志

```bash
# Compose 服务日志
ssh root@$SERVER_IP "docker compose -f /path/to/compose.yml logs -f"

# 指定服务日志
ssh root@$SERVER_IP "docker service logs SERVICE_NAME --tail 100"
```

---

## 示例 Compose 文件

### WordPress + MySQL

```yaml
version: "3.8"

services:
  wordpress:
    image: wordpress:latest
    ports:
      - 80
    environment:
      WORDPRESS_DB_HOST: db
      WORDPRESS_DB_USER: wordpress
      WORDPRESS_DB_PASSWORD: wordpress
      WORDPRESS_DB_NAME: wordpress
    volumes:
      - wp-content:/var/www/html/wp-content

  db:
    image: mysql:8.0
    environment:
      MYSQL_DATABASE: wordpress
      MYSQL_USER: wordpress
      MYSQL_PASSWORD: wordpress
      MYSQL_ROOT_PASSWORD: rootpassword
    volumes:
      - db-data:/var/lib/mysql

volumes:
  wp-content:
  db-data:
```

### Next.js + PostgreSQL + Redis

```yaml
version: "3.8"

services:
  app:
    build: .
    ports:
      - 3000
    environment:
      DATABASE_URL: postgres://admin:password@db:5432/mydb
      REDIS_URL: redis://redis:6379
    depends_on:
      - db
      - redis

  db:
    image: postgres:15-alpine
    environment:
      POSTGRES_DB: mydb
      POSTGRES_USER: admin
      POSTGRES_PASSWORD: password
    volumes:
      - db-data:/var/lib/postgresql/data

  redis:
    image: redis:alpine
    volumes:
      - redis-data:/data

volumes:
  db-data:
  redis-data:
```

---

## 检查清单

### 部署前

- [ ] 检查端口暴露方式（不带主机端口）
- [ ] 检查卷路径（使用相对路径）
- [ ] 环境变量配置完成
- [ ] 敏感信息分离

### 部署后

- [ ] 检查服务状态
- [ ] 查看日志
- [ ] 测试域名访问
- [ ] 检查卷数据
