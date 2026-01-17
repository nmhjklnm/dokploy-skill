# Dokploy 构建类型指南

## 目录

1. [构建类型对比](#构建类型对比)
2. [Nixpacks（默认）](#nixpacks默认)
3. [Railpack（新）](#railpack新)
4. [Dockerfile](#dockerfile)
5. [Buildpack](#buildpack)
6. [Static（静态站点）](#static静态站点)
7. [推荐使用场景](#推荐使用场景)

---

## 构建类型对比

| 构建类型 | 特点 | 适用场景 |
|----------|------|-------------|
| **Nixpacks** | 自动检测、使用简单 | 大多数项目、原型 |
| **Railpack** | 更现代、优化更好 | Node.js / Python / Go / PHP |
| **Dockerfile** | 完全可控 | 复杂构建、特殊需求 |
| **Heroku Buildpack** | Heroku 兼容 | 从 Heroku 迁移 |
| **Paketo Buildpack** | 云原生 | 企业环境 |
| **Static** | NGINX 优化 | 静态站点、SPA |

---

## Nixpacks（默认）

Dokploy 的默认构建类型，会自动识别项目并完成构建。

### 常用环境变量

| 变量 | 说明 | 示例 |
|------|------|------|
| `NIXPACKS_INSTALL_CMD` | 覆盖安装命令 | `npm ci --legacy-peer-deps` |
| `NIXPACKS_BUILD_CMD` | 覆盖构建命令 | `npm run build:prod` |
| `NIXPACKS_START_CMD` | 覆盖启动命令 | `node server.js` |
| `NIXPACKS_PKGS` | 额外 Nix 包 | `ffmpeg imagemagick` |
| `NIXPACKS_APT_PKGS` | 额外 Apt 包 | `libssl-dev libpq-dev` |
| `NIXPACKS_NO_CACHE` | 禁用缓存 | `1` |

### 部署静态站点

使用 Nixpacks 部署静态站点时，可以填写 `Publish Directory`：

```
# Astro 项目
Publish Directory: dist

# Next.js（静态导出）
Publish Directory: out

# React (Vite)
Publish Directory: dist
```

Dokploy 会自动用 NGINX 优化的 Dockerfile 运行。

---

## Railpack（新）

可以理解为 Nixpacks 的后续方案，提供更优化、更现代的构建环境。

### 支持语言

- Node.js
- Python
- Go
- PHP
- StaticFile
- Shell Scripts

### 常用环境变量

| 变量 | 说明 | 示例 |
|------|------|------|
| `RAILPACK_BUILD_CMD` | 构建阶段命令 | `npm run build` |
| `RAILPACK_START_CMD` | 启动命令 | `npm start` |
| `RAILPACK_PACKAGES` | Mise 包 | `node@20 pnpm@8` |
| `RAILPACK_BUILD_APT_PACKAGES` | 构建阶段 Apt 包 | `build-essential` |
| `RAILPACK_DEPLOY_APT_PACKAGES` | 运行阶段 Apt 包 | `libpq5` |

### 固定版本

在应用设置里通过 `Railpack Version` 固定指定版本：

```
Railpack Version: 0.15.1
```

这样可以保证构建结果一致。

---

## Dockerfile

使用自己的 Dockerfile 可以实现完全可控的构建。

### 基本设置

| 字段 | 说明 | 示例 |
|------|------|------|
| `Dockerfile Path` | Dockerfile 路径（必填） | `Dockerfile`, `docker/Dockerfile.prod` |
| `Docker Context Path` | 构建上下文路径 | `.` |
| `Docker Build Stage` | 多阶段构建的 target | `production` |

### Build Arguments（构建参数）

向 Dockerfile 的 `ARG` 传值：

```dockerfile
# Dockerfile
ARG NODE_VERSION=20
ARG APP_ENV=production

FROM node:${NODE_VERSION}-alpine
ENV NODE_ENV=${APP_ENV}
```

在 Dokploy 中配置：
```
NODE_VERSION=20
APP_ENV=production
```

### Build Secrets（构建 Secret）

用于安全传递敏感信息（不会出现在最终镜像中）：

```dockerfile
# Dockerfile
RUN --mount=type=secret,id=npm_token \
    NPM_TOKEN=$(cat /run/secrets/npm_token) \
    npm install
```

**优点：**API Token、密码等不会残留在镜像 layer 中。

### 多阶段构建示例

```dockerfile
# build stage
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

# production stage
FROM node:20-alpine AS production
WORKDIR /app
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/node_modules ./node_modules
EXPOSE 3000
CMD ["node", "dist/main.js"]
```

在 Dokploy 中设置 `Docker Build Stage: production`

---

## Buildpack

### Heroku Buildpack

用于从 Heroku 平台迁移时提供兼容性。

```
# 版本（默认：24）
Buildpack Version: 24
```

### Paketo Buildpack

基于云原生标准和现代最佳实践的 Buildpack。

**优点：**
- 自动应用安全补丁
- 优化构建缓存
- 支持多语言

---

## Static（静态站点）

使用 NGINX 优化部署静态内容。

### 工作原理

将根目录下的文件提供在 `/usr/share/nginx/html`。

### 域名设置

**重要：**配置域名时需要使用 **端口 80**。

```
Container Port: 80
```

### 适合的项目

- HTML/CSS/JS 静态站点
- 已构建的 SPA（React/Vue/Angular）
- 文档站点（Docusaurus/VitePress）
- Landing Page

---

## 推荐使用场景

| 场景 | 推荐构建类型 |
|------|--------------|
| 快速原型 | **Nixpacks** |
| Node.js/Python 项目 | **Nixpacks** 或 **Railpack** |
| 依赖复杂 | **Dockerfile** |
| 从 Heroku 迁移 | **Heroku Buildpack** |
| 静态站点 | **Static** 或 **Nixpacks + Publish Directory** |
| 需要完全可控 | **Dockerfile** |

---

## 构建类型选择流程图

```
开始
  │
  ├─ 是静态站点吗？ ─── Yes ──→ Static 或 Nixpacks + Publish Directory
  │
  No
  │
  ├─ 有 Dockerfile 吗？ ─── Yes ──→ Dockerfile
  │
  No
  │
  ├─ 是从 Heroku 迁移的吗？ ─── Yes ──→ Heroku Buildpack
  │
  No
  │
  ├─ 需要特殊包吗？ ─── Yes ──→ Nixpacks + NIXPACKS_PKGS
  │
  No
  │
  └─ 使用默认值 ──→ Nixpacks
```
