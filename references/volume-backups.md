# Dokploy 卷备份指南

## 目录

1. [概览](#概览)
2. [支持范围](#支持范围)
3. [卷挂载配置](#卷挂载配置)
4. [创建备份](#创建备份)
5. [恢复备份](#恢复备份)
6. [Docker Compose 卷](#docker-compose-卷)
7. [注意事项](#注意事项)

---

## 概览

Dokploy 的卷备份功能可以把 Docker 命名卷备份到 S3 存储。

**主要用途：**
- 备份 SQLite 数据库
- 备份用户上传文件
- 保证应用数据可持久化

---

## 支持范围

### 支持的服务类型

| 服务类型 | 是否支持 |
|------------|----------|
| Application（应用） | O |
| Docker Compose | O |

### 支持的挂载类型

| 挂载类型 | 是否支持 | 备注 |
|------------|----------|------|
| **Volume Mount**（命名卷） | O | 推荐 |
| **Bind Mount**（`../files`） | X | 需要迁移到命名卷 |

---

## 卷挂载配置

### 应用（Application）

1. 打开 **Advanced → Mounts**
2. 选择 **Volume Mount**
3. 设置卷名与容器路径

```yaml
# 示例
Volume Name: app-data
Mount Path: /app/data
```

### Docker Compose

在 Compose 文件里定义命名卷：

```yaml
version: "3.8"

services:
  app:
    image: myapp:latest
    volumes:
      - app-data:/app/data
      - app-uploads:/app/uploads

volumes:
  app-data:    # 命名卷定义
  app-uploads: # 命名卷定义
```

---

## 创建备份

### 配置项

| 项目 | 说明 | 示例 |
|------|------|------|
| **名称** | 备份标识 | `daily-backup` |
| **计划** | Cron 格式 | `0 0 * * *`（每天 00:00） |
| **目标** | S3 存储 | 预先配置好的 S3 目标 |
| **服务名** | 要备份的服务 | 支持自动补全 |
| **卷名** | 要备份的卷 | 通常可自动填充 |

### Cron 示例

| 表达式 | 说明 |
|--------|------|
| `0 0 * * *` | 每天 00:00 |
| `0 */6 * * *` | 每 6 小时 |
| `0 0 * * 0` | 每周日 00:00 |
| `0 0 1 * *` | 每月 1 日 00:00 |
| `*/30 * * * *` | 每 30 分钟 |

### 配置 S3 目标

需要提前配置 S3 兼容存储：

- AWS S3
- MinIO
- DigitalOcean Spaces
- Cloudflare R2
- Backblaze B2

---

## 恢复备份

### 恢复步骤

1. 进入 **卷备份** 页面
2. 选择 **Restore**
3. 选择 **S3 目标**
4. 选择 **备份文件**
5. 填写 **目标卷名**（新卷名）

### 恢复前必须确认

| 检查项 | 操作 |
|----------|------|
| 目标卷是否已存在？ | 需要先删除旧卷 |
| 是否有容器正在使用该卷？ | 需要先停止相关容器 |

```bash
# 查看卷
docker volume ls | grep app-data

# 删除卷（先停止容器）
docker volume rm app-data
```

---

## Docker Compose 卷

### 卷命名规则

Docker Compose 创建的卷通常符合以下模式：

```
{appName}_{volumeName}
```

**示例：**
- 应用名：`n8n-n8n-kqlble`
- Compose 卷：`n8n_data`
- 实际卷名：`n8n-n8n-kqlble_n8n_data`

### 查看卷名

```bash
docker volume ls --filter name=<app_name>
```

---

## 注意事项

### 是否在备份期间停止容器

| 选项 | 说明 | 推荐 |
|------|------|------|
| **OFF** | 备份期间停止容器，结束后再启动 | O（保证数据一致性） |
| **ON** | 备份期间容器继续运行 | X（写入中可能不一致） |

**建议：**为了避免数据不一致/损坏，推荐选择 OFF（备份期间停止容器）。

### 从 Bind Mount 迁移到命名卷

把 Bind Mount（`../files`）迁移到命名卷：

```bash
# 1. 创建临时卷
docker volume create app-data-temp

# 2. 复制数据
docker run --rm \
  -v $(pwd)/../files/data:/source:ro \
  -v app-data-temp:/dest \
  alpine cp -av /source/. /dest/

# 3. 修改 Compose 文件
# volumes:
#   - "../files/data:/app/data"  # 迁移前
#   - "app-data:/app/data"       # 迁移后

# 4. 重新部署
```

### 备份存储容量

考虑 S3 存储容量与成本：

1. 设置 **保留策略**（自动删除旧备份）
2. 合理调整 **备份频率**
3. 大卷可考虑 **增量备份**

---

## 快速检查清单

### 备份配置

- [ ] S3 目标已配置
- [ ] 确认使用命名卷（不使用 Bind Mount）
- [ ] 备份计划已设置
- [ ] 确认“停止容器”选项为 OFF
- [ ] 执行一次测试备份

### 恢复准备

- [ ] 确认目标卷不存在
- [ ] 停止相关容器
- [ ] 必要时删除旧卷
- [ ] 执行恢复
- [ ] 验证数据一致性
- [ ] 重启相关容器
