#!/bin/bash
# =============================================================================
# entrypoint.sh — Nginx 容器主入口（编排脚本）
#
# 执行顺序：
#   1. 安装 / 验证 acme.sh          ← /scripts/install-acme.sh
#   2. 更新 DuckDNS A 记录（DDNS）   ← /scripts/update-duckdns.sh
#   3. 申请 / 续期 Let's Encrypt 证书（acme.sh DNS-01 via DuckDNS）
#      或降级生成自签名证书
#   4. 渲染 Nginx 配置并启动
#   5. 后台定时更新 DuckDNS IP（应对动态 IP 场景）
# =============================================================================
set -e

# ── 环境变量 ──────────────────────────────────────────────────────────────────
DUCKDNS_DOMAIN="${DUCKDNS_DOMAIN}"
DUCKDNS_TOKEN="${DUCKDNS_TOKEN}"
USE_SELFSIGNED="${USE_SELFSIGNED:-false}"
NGINX_CERT_CN="${NGINX_CERT_CN:-api.internal.corp}"
CERT_DIR=/etc/nginx/certs
ACME_SH="$HOME/.acme.sh/acme.sh"

mkdir -p "$CERT_DIR"

# ── Step 1: 安装 / 验证 acme.sh ──────────────────────────────────────────────
/scripts/install-acme.sh

# ── 内部函数 ──────────────────────────────────────────────────────────────────

obtain_letsencrypt() {
    local FULL_DOMAIN="${DUCKDNS_DOMAIN}.duckdns.org"
    echo "[cert] Issuing Let's Encrypt cert for ${FULL_DOMAIN} via DNS-01 (DuckDNS)..."

    # acme.sh 原生支持 DuckDNS DNS-01，只需导出 token
    # 文档：https://github.com/acmesh-official/acme.sh/wiki/dnsapi#dns_duckdns
    export DuckDNS_Token="$DUCKDNS_TOKEN"

    "$ACME_SH" --issue \
        --dns dns_duckdns \
        -d "$FULL_DOMAIN" \
        --server letsencrypt \
        --force

    # 将证书安装到 Nginx 目录，证书续期后自动 reload Nginx
    "$ACME_SH" --install-cert \
        -d "$FULL_DOMAIN" \
        --cert-file      "$CERT_DIR/server.crt" \
        --key-file       "$CERT_DIR/server.key" \
        --fullchain-file "$CERT_DIR/server.crt" \
        --reloadcmd      "nginx -s reload 2>/dev/null || true"

    echo "[cert] ✅ Let's Encrypt certificate installed successfully!"
}

generate_selfsigned() {
    echo "[cert] Generating self-signed certificate (CN=${NGINX_CERT_CN})..."
    openssl req -x509 -newkey rsa:2048 -nodes \
        -keyout "$CERT_DIR/server.key" \
        -out    "$CERT_DIR/server.crt" \
        -days 3650 \
        -subj "/CN=${NGINX_CERT_CN}/O=Internal Services/OU=Platform/C=US"
    echo "[cert] ⚠️  Self-signed cert generated. Set DUCKDNS_TOKEN for a real certificate."
}

# ── Step 2 & 3: 证书获取逻辑 ─────────────────────────────────────────────────
if [ "$USE_SELFSIGNED" = "true" ]; then
    # 强制自签名模式
    [ ! -f "$CERT_DIR/server.crt" ] && generate_selfsigned

elif [ -n "$DUCKDNS_DOMAIN" ] && [ -n "$DUCKDNS_TOKEN" ]; then
    # ✅ DuckDNS 模式
    # Step 2: 更新 DuckDNS A 记录（让域名指向本机 IP）
    /scripts/update-duckdns.sh

    # Step 3: 申请 Let's Encrypt 证书（acme.sh 通过 DuckDNS API 完成 DNS-01 验证）
    if [ ! -f "$CERT_DIR/server.crt" ]; then
        obtain_letsencrypt || {
            echo "[cert] ❌ Let's Encrypt failed, falling back to self-signed certificate."
            generate_selfsigned
        }
    else
        echo "[cert] Certificate already exists, skipping issuance. acme.sh handles renewal."
    fi

    # Step 5: 后台定时任务 — 每 6 小时更新一次 DuckDNS IP（应对动态 IP 场景）
    # 注：证书续期由 acme.sh 内置的 cron 任务自动处理，无需额外设置
    (
        while true; do
            sleep 6h
            /scripts/update-duckdns.sh || echo "[duckdns] Periodic update failed, will retry in 6h."
        done
    ) &

else
    # 无 Token 且未强制自签名 → 自动降级
    echo "[cert] DUCKDNS_TOKEN not set. Falling back to self-signed certificate."
    [ ! -f "$CERT_DIR/server.crt" ] && generate_selfsigned
fi

# ── Step 4: 渲染 Nginx 配置并启动 ────────────────────────────────────────────
FULL_DOMAIN="${DUCKDNS_DOMAIN}.duckdns.org"
export NGINX_SERVER_NAME="${FULL_DOMAIN:-_}"
envsubst '${NGINX_SERVER_NAME}' < /etc/nginx/nginx.conf.template > /etc/nginx/nginx.conf

echo "[nginx] Starting Nginx..."
exec nginx -g 'daemon off;'
