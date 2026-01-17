# Dokploy 数据库管理指南

## 目录

1. [示例项目：数据库配置](#示例项目数据库配置)
2. [支持的数据库](#支持的数据库)
3. [创建数据库](#创建数据库)
4. [查看连接信息](#查看连接信息)
5. [备份与恢复](#备份与恢复)
6. [监控](#监控)
7. [故障排查](#故障排查)

---

## 示例项目：数据库配置

> **说明**：示例项目的数据库配置定义在 `.claude/skills/center-skill/scripts/config.sh`。

### PostgreSQL 连接信息

| 项目 | 值 |
|------|-----|
| **主机** | `<server_ip>` |
| **端口** | `<db_port>` |
| **用户** | `<db_user>` |
| **数据库** | `<db_name>` |

### 执行数据库查询

示例项目通过 `db-query.sh` 脚本执行数据库查询：

```bash
# 查看表列表
./.claude/skills/center-skill/scripts/db-query.sh "\dt"

# 查看表结构
./.claude/skills/center-skill/scripts/db-query.sh "\d users"

# 执行 SELECT 查询
./.claude/skills/center-skill/scripts/db-query.sh "SELECT * FROM users LIMIT 10"

# 数据写入/更新/删除
./.claude/skills/center-skill/scripts/db-query.sh "INSERT INTO ..."
./.claude/skills/center-skill/scripts/db-query.sh "UPDATE ... SET ..."
./.claude/skills/center-skill/scripts/db-query.sh "DELETE FROM ..."
```

### 连接字符串

```bash
# config.sh 中定义的连接 URL
DB_URL="postgresql://<db_user>:***@<server_ip>:<db_port>/<db_name>"
```

### PHP 使用 PDO 连接

示例项目的 Dockerfile 中安装 PostgreSQL PDO 驱动：

```dockerfile
RUN docker-php-ext-install pdo pdo_pgsql
```

---

## 支持的数据库

| 数据库 | 说明 |
|-------------|------|
| **PostgreSQL** | 关系型数据库，大多数应用推荐 |
| **MySQL** | 关系型数据库，常用于 WordPress 等 |
| **MariaDB** | MySQL 兼容，开源 |
| **MongoDB** | NoSQL 文档数据库 |
| **Redis** | 内存缓存/会话存储 |

---

## 创建数据库

### 通过 UI 创建

1. 打开 **Dokploy 控制台**
2. 选择 **项目（Project）**
3. **Create Service** → **Database**
4. 选择数据库类型
5. 填写必要信息（名称/用户/密码）
6. 点击 **Create**

### 通过 API 创建

#### PostgreSQL

```bash
curl -X POST "http://$SERVER_IP:3000/api/postgres.create" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $API_KEY" \
  -d '{
    "name": "my-postgres",
    "projectId": "PROJECT_ID",
    "databaseName": "mydb",
    "databaseUser": "admin",
    "databasePassword": "secure-password"
  }'
```

#### MySQL

```bash
curl -X POST "http://$SERVER_IP:3000/api/mysql.create" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $API_KEY" \
  -d '{
    "name": "my-mysql",
    "projectId": "PROJECT_ID",
    "databaseName": "mydb",
    "databaseRootPassword": "root-password",
    "databaseUser": "admin",
    "databasePassword": "secure-password"
  }'
```

#### MongoDB

```bash
curl -X POST "http://$SERVER_IP:3000/api/mongo.create" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $API_KEY" \
  -d '{
    "name": "my-mongo",
    "projectId": "PROJECT_ID",
    "databaseUser": "admin",
    "databasePassword": "secure-password"
  }'
```

#### Redis

```bash
curl -X POST "http://$SERVER_IP:3000/api/redis.create" \
  -H "Content-Type: application/json" \
  -H "x-api-key: $API_KEY" \
  -d '{
    "name": "my-redis",
    "projectId": "PROJECT_ID"
  }'
```

---

## 查看连接信息

### 内部连接（同一 Dokploy 内应用）

在 Docker 网络内通过服务名进行连接：

```bash
# PostgreSQL
DATABASE_URL=postgres://user:password@service-name:5432/dbname

# MySQL
DATABASE_URL=mysql://user:password@service-name:3306/dbname

# MongoDB
MONGODB_URI=mongodb://user:password@service-name:27017/dbname

# Redis
REDIS_URL=redis://service-name:6379
```

### 外部连接

需要把端口暴露到外网：

1. 选择 **数据库服务**
2. **Advanced** → **Ports**
3. 配置主机端口映射（例如 `5432:5432`）

```bash
# 从外部连接
psql -h SERVER_IP -p 5432 -U admin -d mydb
```

### 查看连接字符串

```bash
# SSH 登录服务器后查看环境变量
ssh root@$SERVER_IP "docker inspect SERVICE_NAME | grep -A 20 'Env'"
```

---

## 备份与恢复

### PostgreSQL 备份

```bash
# SSH 登录服务器后执行
ssh root@$SERVER_IP

# 查看容器 ID
docker ps | grep postgres

# 用 pg_dump 备份
docker exec CONTAINER_ID pg_dump -U admin mydb > backup.sql

# 下载到本地
scp root@$SERVER_IP:~/backup.sql ./backup.sql
```

### PostgreSQL 恢复

```bash
# 上传备份文件
scp ./backup.sql root@$SERVER_IP:~/backup.sql

# 执行恢复
ssh root@$SERVER_IP "docker exec -i CONTAINER_ID psql -U admin mydb < ~/backup.sql"
```

### MySQL 备份

```bash
# 用 mysqldump 备份
ssh root@$SERVER_IP "docker exec CONTAINER_ID mysqldump -u admin -pPASSWORD mydb > backup.sql"
```

### MySQL 恢复

```bash
ssh root@$SERVER_IP "docker exec -i CONTAINER_ID mysql -u admin -pPASSWORD mydb < ~/backup.sql"
```

### MongoDB 备份

```bash
# 用 mongodump 备份
ssh root@$SERVER_IP "docker exec CONTAINER_ID mongodump --out /backup"

# 复制到本地
ssh root@$SERVER_IP "docker cp CONTAINER_ID:/backup ./mongodb-backup"
```

### Redis 备份

```bash
# 生成 RDB 快照
ssh root@$SERVER_IP "docker exec CONTAINER_ID redis-cli BGSAVE"

# 复制 dump.rdb 文件
ssh root@$SERVER_IP "docker cp CONTAINER_ID:/data/dump.rdb ./redis-backup.rdb"
```

---

## 监控

### 查看容器资源

```bash
# CPU/内存使用情况
ssh root@$SERVER_IP "docker stats --no-stream | grep postgres"
```

### 查看数据库状态

#### PostgreSQL

```bash
ssh root@$SERVER_IP "docker exec CONTAINER_ID psql -U admin -c 'SELECT pg_database_size(current_database());'"
```

#### MySQL

```bash
ssh root@$SERVER_IP "docker exec CONTAINER_ID mysql -u admin -pPASSWORD -e 'SHOW STATUS;'"
```

### 查看日志

```bash
# 数据库服务日志
ssh root@$SERVER_IP "docker service logs DB_SERVICE_NAME --tail 100"
```

---

## 故障排查

### 连接错误

| 错误 | 原因 | 解决 |
|------|------|------|
| `Connection refused` | 端口未开放或服务停止 | 检查端口配置并重启服务 |
| `Authentication failed` | 凭证错误 | 检查用户名/密码 |
| `Database does not exist` | 数据库未创建 | 创建数据库 |

### 重启服务

```bash
# 重启数据库服务
ssh root@$SERVER_IP "docker service update --force DB_SERVICE_NAME"
```

### 磁盘空间不足

```bash
# 检查磁盘占用
ssh root@$SERVER_IP "df -h"

# 清理旧的 Docker 镜像
ssh root@$SERVER_IP "docker image prune -a"
```

---

## 环境变量示例

应用连接数据库时常用的环境变量：

```bash
# PostgreSQL
DATABASE_URL=postgres://admin:password@my-postgres:5432/mydb

# MySQL
DATABASE_URL=mysql://admin:password@my-mysql:3306/mydb

# MongoDB
MONGODB_URI=mongodb://admin:password@my-mongo:27017/mydb?authSource=admin

# Redis
REDIS_URL=redis://my-redis:6379
```

---

## 检查清单

### 创建数据库

- [ ] 选择项目
- [ ] 选择数据库类型
- [ ] 设置用户名/密码
- [ ] 确认创建成功

### 配置备份

- [ ] 编写备份脚本
- [ ] 配置 Cron 计划
- [ ] 确认备份保存位置
- [ ] 完成一次恢复演练
