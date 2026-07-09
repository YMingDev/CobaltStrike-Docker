<div align="center">

# 🎯 CobaltStrike-Docker

**将 Cobalt Strike 4.9.1 完整容器化的 Docker 解决方案**

[![GitHub Actions](https://github.com/YMingDev/CobaltStrike-Docker/actions/workflows/docker-publish.yml/badge.svg)](https://github.com/YMingDev/CobaltStrike-Docker/actions/workflows/docker-publish.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)](https://docs.docker.com/compose/)
[![GHCR](https://img.shields.io/badge/GHCR-ghcr.io-181717?logo=github&logoColor=white)](https://ghcr.io/ymingdev/cobaltstrike-docker)
[![CS Version](https://img.shields.io/badge/Cobalt_Strike-4.9.1-red?logo=target&logoColor=white)](https://www.cobaltstrike.com/)

</div>

---

## ✨ 功能特性

- 🐳 **全面容器化** — TeamServer、Client、Nginx 反代三个服务均以 Docker 容器运行，环境一致、部署快捷
- 🔐 **TLS 指纹伪装** — Nginx 四层 TCP 代理彻底替换 CS 原有 SSL 证书及 JA3/JA3S TLS 握手指纹，有效规避 Shodan / ZoomEye 识别
- 🌍 **免费域名 + 自动证书** — 集成 DuckDNS + acme.sh，通过 DNS-01 质询自动签发 Let's Encrypt 证书，无需开放 80 端口
- 🖥️ **浏览器访问 GUI** — Client 容器内置 Xvfb + Fluxbox + x11vnc + noVNC，通过 `http://localhost:6080/` 在浏览器中操作完整 CS Java Swing 界面
- 🀄 **中文字体支持** — Client 镜像预装中文字体，解决中文乱码问题
- 📜 **Malleable C2 支持** — 挂载 `profiles/` 目录，一行变量切换 C2 Profile
- 🔄 **证书热重置** — 设置 `RESET_KEYSTORE=true` 无需重建镜像即可重置 SSL 证书
- ⚙️ **极简配置** — 复制 `.env.example`，填写几个必要变量，`docker compose up -d` 即可运行
- 📦 **预构建镜像** — 三个服务镜像均已推送至 GitHub Container Registry，可直接拉取使用

---

## 🏗️ 架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                         外部访问                                 │
│                                                                   │
│   Operator ──────────────────────────────────────────────────┐   │
│   (CS Client)          TCP 443 (TLS)                         │   │
│                                                               │   │
│   浏览器   ──────────── http://host:6080/                    │   │
│   (noVNC)                                                     │   │
└───────────────────────────────────────────────────┬───────────┘
                                                    │
                    ┌───────────────────────────────▼───────────┐
                    │            Docker Host                     │
                    │                                            │
                    │  ┌──────────────────────────────────────┐ │
                    │  │       nginx-proxy (可选)              │ │
                    │  │   nginx:alpine + acme.sh              │ │
                    │  │                                        │ │
                    │  │  ┌─ DuckDNS DNS-01 ─► Let's Encrypt  │ │
                    │  │  └─ 降级：自签名证书                  │ │
                    │  │                                        │ │
                    │  │  外: 443/tcp  ──►  内: 50050/tcp      │ │
                    │  │  (stream TCP proxy + TLS 终结)        │ │
                    │  └───────────────────┬──────────────────┘ │
                    │                      │ Docker 网络         │
                    │  ┌───────────────────▼──────────────────┐ │
                    │  │       teamserver                       │ │
                    │  │   eclipse-temurin:11-jdk              │ │
                    │  │   固定监听 :50050                     │ │
                    │  └──────────────────────────────────────┘ │
                    │                                            │
                    │  ┌──────────────────────────────────────┐ │
                    │  │       client                           │ │
                    │  │   ubuntu:22.04                        │ │
                    │  │   Xvfb + Fluxbox + x11vnc + noVNC    │ │
                    │  │   外: 6080/tcp  (HTTP noVNC)          │ │
                    │  └──────────────────────────────────────┘ │
                    └────────────────────────────────────────────┘
```

```mermaid
graph TD
    A[Operator / CS Client] -->|TCP 443 TLS| B[nginx-proxy<br/>nginx:alpine + acme.sh]
    C[浏览器 noVNC] -->|http :6080| D[client<br/>ubuntu:22.04<br/>Xvfb+Fluxbox+x11vnc+noVNC]
    B -->|stream TCP proxy :50050| E[teamserver<br/>eclipse-temurin:11-jdk<br/>:50050]
    D -->|CS GUI 连接| E
    B -.->|DNS-01| F[DuckDNS + Let's Encrypt]
    B -.->|降级| G[自签名证书]
```

---

## 📁 项目结构

```
CobaltStrike-4.9.1/
├── .env.example              # 配置模板，复制为 .env 并填写
├── .gitignore
├── docker-compose.yml        # 统一编排入口
├── profiles/                 # Malleable C2 Profile 目录（挂载至容器）
├── Server/
│   ├── Dockerfile            # 基于 eclipse-temurin:11-jdk
│   └── docker-entrypoint.sh  # 启动脚本，含证书初始化逻辑
├── Client/
│   ├── Dockerfile            # 基于 ubuntu:22.04
│   └── entrypoint.sh         # 启动 Xvfb / noVNC / CS GUI
└── nginx/
    ├── Dockerfile            # 基于 nginx:alpine + acme.sh
    ├── entrypoint.sh         # 证书申请 / 自签名降级逻辑
    └── nginx.conf.template   # Nginx stream 代理配置模板
```

---

## 🚀 快速开始

### 前置条件

- Docker Engine ≥ 20.10
- Docker Compose Plugin ≥ 2.0（`docker compose` 命令）
- Cobalt Strike 4.9.1 授权文件（`cobaltstrike.auth` 或相应授权）

---

### 方案一：从 GHCR 直接拉取镜像（推荐）

> 适合生产环境，无需本地构建，速度最快。

**第一步：克隆仓库（获取配置文件）**

```bash
git clone https://github.com/YMingDev/CobaltStrike-Docker.git
cd CobaltStrike-Docker
```

**第二步：配置环境变量**

```bash
cp .env.example .env
nano .env   # 按实际情况填写（至少填写必填项）
```

**第三步：将 CS 4.9.1 文件放入对应目录**

```bash
# 将 cobaltstrike-dist-unix.tgz 或解压后的文件放到 Server/ 目录
# 具体路径取决于 Dockerfile 中的 COPY 指令
ls Server/
```

**第四步：拉取镜像并启动**

```bash
# 拉取预构建镜像
docker pull ghcr.io/ymingdev/cobaltstrike-docker/teamserver:latest
docker pull ghcr.io/ymingdev/cobaltstrike-docker/client:latest
docker pull ghcr.io/ymingdev/cobaltstrike-docker/nginx-proxy:latest

# 启动所有服务
docker compose up -d

# 查看运行状态
docker compose ps
```

---

### 方案二：本地构建镜像

> 适合开发调试或需要自定义 Dockerfile 的场景。

**第一步：克隆仓库**

```bash
git clone https://github.com/YMingDev/CobaltStrike-Docker.git
cd CobaltStrike-Docker
```

**第二步：配置环境变量**

```bash
cp .env.example .env
nano .env
```

**第三步：本地构建并启动**

```bash
# 构建所有镜像
docker compose build

# 或只构建特定服务
docker compose build teamserver
docker compose build client
docker compose build nginx-proxy

# 启动
docker compose up -d
```

**访问服务：**

| 服务 | 地址 | 说明 |
|------|------|------|
| TeamServer | `host:50050` | CS Operator 连接端口（直连，无 Nginx） |
| TeamServer（经 Nginx） | `host:443` | TLS 加密，指纹伪装 |
| Client noVNC | `http://localhost:6080/` | 浏览器访问 CS GUI |

---

## 🦆 DuckDNS 注册与配置详细步骤

> DuckDNS 提供免费子域名，配合 acme.sh 的 DNS-01 质询可在无需开放 80 端口的情况下自动申请 Let's Encrypt 证书。

### Step 1：注册 DuckDNS 账号

1. 打开 [https://www.duckdns.org](https://www.duckdns.org)
2. 使用 GitHub / Google / Twitter 账号登录
3. 登录后在页面顶部可以看到你的 **Token**（形如 `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`），妥善保存

### Step 2：创建子域名

1. 在 DuckDNS 主页的 **"sub domain"** 输入框中填写你想要的子域名前缀
   例如填写 `mycs` → 完整域名为 `mycs.duckdns.org`
2. 点击 **"add domain"** 按钮
3. 在下方域名列表中找到刚创建的域名，在 **"current ip"** 栏填写你的服务器公网 IP
4. 点击 **"update ip"** 保存

### Step 3：验证 DNS 解析

```bash
# 等待 1-2 分钟后验证
dig mycs.duckdns.org +short
# 应该返回你的服务器公网 IP
```

### Step 4：配置 .env 文件

```bash
# 编辑 .env，填写以下变量
DUCKDNS_DOMAIN=mycs          # 只填子域名前缀，不含 .duckdns.org
DUCKDNS_TOKEN=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx  # 你的 DuckDNS Token
USE_SELFSIGNED=false         # 使用 Let's Encrypt（确保 DNS 已解析）
```

### Step 5：启动 Nginx 反代

```bash
docker compose up -d nginx-proxy

# 查看证书申请日志
docker compose logs -f nginx-proxy
# 首次启动会自动调用 acme.sh 申请证书，成功后 Nginx 开始代理
```

> **提示**：Let's Encrypt 证书有效期 90 天，acme.sh 会在容器内通过 cron 自动续期，无需手动干预。

---

### 降级：使用自签名证书

若无法配置 DuckDNS 或仅在内网使用，设置：

```bash
USE_SELFSIGNED=true
NGINX_CERT_CN=api.internal.corp   # 证书中的 CN（任意字符串）
```

自签名证书同样能替换 CS 的 TLS 指纹，防止指纹识别扫描。

---

## ⚙️ 环境变量参考

### TeamServer 相关

| 变量 | 必填 | 默认值 | 说明 |
|------|:----:|--------|------|
| `COBALT_STRIKE_IP` | ✅ | — | TeamServer 对外公网 IP（写入 CS 元数据） |
| `COBALT_STRIKE_PASSWORD` | ✅ | — | Operator 连接密码 |
| `KEYSTORE_PASS` | | `0123456` | CS SSL keystore 文件密码 |
| `CERT_CN` | | `localhost` | keystore 证书的 Common Name |
| `RESET_KEYSTORE` | | `false` | 设为 `true` 在下次启动时重置 SSL 证书 |
| `COBALT_STRIKE_PROFILE` | | — | Malleable C2 Profile 路径（容器内路径） |

### Nginx 反代相关

| 变量 | 必填 | 默认值 | 说明 |
|------|:----:|--------|------|
| `DUCKDNS_DOMAIN` | | — | DuckDNS 子域名前缀（不含 `.duckdns.org`） |
| `DUCKDNS_TOKEN` | | — | DuckDNS API Token |
| `USE_SELFSIGNED` | | `false` | 强制使用自签名证书（跳过 ACME 申请） |
| `NGINX_CERT_CN` | | `api.internal.corp` | 自签名证书的 Common Name |

### Client（noVNC）相关

| 变量 | 必填 | 默认值 | 说明 |
|------|:----:|--------|------|
| `VNC_PASSWORD` | | — | noVNC 网页访问密码（建议设置） |
| `RESOLUTION` | | `1440x900x24` | 虚拟桌面分辨率（格式：`宽x高x色深`） |

---

## 📋 使用场景

### 场景一：仅运行 TeamServer

> 适合已有反向代理或直接暴露端口的情况。

```bash
# .env 最小配置
COBALT_STRIKE_IP=1.2.3.4
COBALT_STRIKE_PASSWORD=YourStrongPassword

# 只启动 teamserver
docker compose up -d teamserver
```

Operator 使用 CS Client 连接 `1.2.3.4:50050`，密码为 `YourStrongPassword`。

---

### 场景二：TeamServer + Nginx 反代（指纹伪装）

> 推荐用于红队实战，通过 TLS 指纹伪装规避扫描识别。

```bash
# .env 配置
COBALT_STRIKE_IP=1.2.3.4
COBALT_STRIKE_PASSWORD=YourStrongPassword
DUCKDNS_DOMAIN=mycs
DUCKDNS_TOKEN=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx

# 启动 teamserver + nginx-proxy
docker compose up -d teamserver nginx-proxy
```

Operator 使用 CS Client 连接 `mycs.duckdns.org:443`，CS 自动使用 TLS 连接。

---

### 场景三：完整三服务（TeamServer + Nginx + Client）

> 适合无本地 CS Client 环境，完全通过浏览器操作。

```bash
# .env 完整配置
COBALT_STRIKE_IP=1.2.3.4
COBALT_STRIKE_PASSWORD=YourStrongPassword
DUCKDNS_DOMAIN=mycs
DUCKDNS_TOKEN=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
VNC_PASSWORD=MyVncPass123
RESOLUTION=1440x900x24

# 启动所有服务
docker compose up -d
```

浏览器访问 `http://localhost:6080/`，输入 VNC 密码，即可看到完整的 CS GUI 界面。

---

## 🛠️ 常用操作命令

### 查看日志

```bash
# 查看所有服务日志（实时）
docker compose logs -f

# 只看 TeamServer 日志
docker compose logs -f teamserver

# 只看 Nginx 日志（含证书申请信息）
docker compose logs -f nginx-proxy

# 只看 Client 日志
docker compose logs -f client
```

### 重置 SSL 证书

```bash
# 方法一：通过环境变量触发重置
# 编辑 .env，设置 RESET_KEYSTORE=true
# 重启 teamserver 服务
docker compose restart teamserver

# 重置完成后记得将 RESET_KEYSTORE 改回 false
# 否则每次重启都会重置

# 方法二：直接删除证书文件后重启
docker compose exec teamserver rm -f /opt/cobaltstrike/cobaltstrike.store
docker compose restart teamserver
```

### 切换 Malleable C2 Profile

```bash
# 1. 将新的 .profile 文件放入 profiles/ 目录
cp my_new_profile.profile profiles/

# 2. 编辑 .env，设置 Profile 路径（容器内挂载路径）
COBALT_STRIKE_PROFILE=/profiles/my_new_profile.profile

# 3. 重启 teamserver 使配置生效
docker compose restart teamserver

# 4. 验证 Profile 加载成功（无报错即为成功）
docker compose logs teamserver | tail -30
```

### 服务管理

```bash
# 停止所有服务
docker compose down

# 停止并删除数据卷（谨慎！会删除持久化数据）
docker compose down -v

# 重启单个服务
docker compose restart teamserver
docker compose restart nginx-proxy
docker compose restart client

# 查看所有服务状态
docker compose ps

# 进入容器交互式 Shell
docker compose exec teamserver bash
docker compose exec nginx-proxy sh
docker compose exec client bash
```

### 更新镜像

```bash
# 拉取最新镜像
docker compose pull

# 重新创建容器（使用新镜像）
docker compose up -d --force-recreate
```

### 查看 Nginx 证书状态

```bash
# 查看 acme.sh 证书信息
docker compose exec nginx-proxy acme.sh --list

# 手动触发续期（通常无需手动操作）
docker compose exec nginx-proxy acme.sh --renew -d mycs.duckdns.org --force
```

---

## 🔒 安全建议

> ⚠️ **重要**：Cobalt Strike 是专业的红队工具，请确保合规授权使用。

1. **🔑 使用强密码**
   `COBALT_STRIKE_PASSWORD` 和 `VNC_PASSWORD` 务必使用复杂密码（建议 16 位以上，含大小写字母、数字、特殊字符）。

2. **🌐 限制访问来源**
   在云服务商安全组/防火墙中，将 50050、443、6080 端口的访问来源限制为已知 IP 地址，切勿对全网开放。

3. **🚫 不要提交 .env 文件**
   `.env` 文件已加入 `.gitignore`，切勿将其提交至 Git 仓库，以防泄露密码和 Token。

4. **🔄 定期更换证书和密码**
   建议定期（每 30-90 天）更换 `COBALT_STRIKE_PASSWORD` 并重置 SSL 证书。

5. **📡 启用 Malleable C2 Profile**
   使用定制化的 C2 Profile 进一步混淆流量特征，提高隐蔽性。

6. **🛡️ 避免使用默认端口**
   如条件允许，可修改 `docker-compose.yml` 将 TeamServer 端口映射为非标准端口。

7. **📋 合规使用**
   - 仅在获得明确授权的渗透测试项目中使用
   - 遵守当地法律法规
   - 禁止用于未授权攻击活动

---

## 📦 镜像信息

所有镜像均由 GitHub Actions 自动构建并推送至 GitHub Container Registry：

| 服务 | 镜像地址 | 基础镜像 |
|------|----------|----------|
| TeamServer | `ghcr.io/ymingdev/cobaltstrike-docker/teamserver:latest` | `eclipse-temurin:11-jdk` |
| Client | `ghcr.io/ymingdev/cobaltstrike-docker/client:latest` | `ubuntu:22.04` |
| Nginx 反代 | `ghcr.io/ymingdev/cobaltstrike-docker/nginx-proxy:latest` | `nginx:alpine` |

```bash
# 拉取所有镜像
docker pull ghcr.io/ymingdev/cobaltstrike-docker/teamserver:latest
docker pull ghcr.io/ymingdev/cobaltstrike-docker/client:latest
docker pull ghcr.io/ymingdev/cobaltstrike-docker/nginx-proxy:latest
```

---

## 📄 License

本项目以 [MIT License](LICENSE) 开源。

```
MIT License

Copyright (c) 2024 YMingDev

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

<div align="center">

**⭐ 如果这个项目对你有帮助，欢迎点个 Star！**

Made with ❤️ by [YMingDev](https://github.com/YMingDev)

</div>
