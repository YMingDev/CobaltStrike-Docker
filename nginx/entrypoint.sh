#!/bin/bash
set -e

# ── 环境变量 ──────────────────────────────────────────────────────────────────
DUCKDNS_DOMAIN="${DUCKDNS_DOMAIN}"      # DuckDNS 子域名（不含 .duckdns.org），如 mycs
DUCKDNS_TOKEN="${DUCKDNS_TOKEN}"        # DuckDNS Token
USE_SELFSIGNED="${USE_SELFSIGNED:-false}"
NGINX_CERT_CN="${NGINX_CERT_CN:-api.internal.corp}"
CERT_DIR=/etc/nginx/certs
ACME_SH="$HOME/.acme.sh/acme.sh"

mkdir -p "$CERT_DIR"

# ── 函数：更新 DuckDNS IP ─────────────────────────────────────────────────────
update_duckdns_ip() {
    local PUBLIC_IP
    PUBLIC_IP=$(curl -s https://api.ipify.org)
    echo "[*] Updating DuckDNS: ${DUCKDNS_DOMAIN}.duckdns.org -> $PUBLIC_IP"
    local RESULT
    RESULT=$(curl -s "https://www.duckdns.org/update?domains=${DUCKDNS_DOMAIN}&token=${DUCKDNS_TOKEN}&ip=${PUBLIC_IP}")
    if echo "$RESULT" | grep -q 'OK'; then
        echo "[+] DuckDNS updated successfully."
    else
        echo "[!] DuckDNS update failed. Response: $RESULT"
    fi
}

# ── 函数：用 acme.sh + DuckDNS DNS-01 申请 Let's Encrypt 证书 ────────────────
obtain_letsencrypt() {
    local FULL_DOMAIN="${DUCKDNS_DOMAIN}.duckdns.org"
    echo "[*] Issuing Let's Encrypt cert for $FULL_DOMAIN via DNS-01 (DuckDNS)..."

    # acme.sh 原生支持 DuckDNS DNS-01，只需传入 token
    export DuckDNS_Token="$DUCKDNS_TOKEN"
    "$ACME_SH" --issue \
        --dns dns_duckdns \
        -d "$FULL_DOMAIN" \
        --server letsencrypt \
        --force

    # 将证书安装到 Nginx 的目录，续期后自动 reload Nginx
    "$ACME_SH" --install-cert \
        -d "$FULL_DOMAIN" \
        --cert-file     "$CERT_DIR/server.crt" \
        --key-file      "$CERT_DIR/server.key" \
        --fullchain-file "$CERT_DIR/server.crt" \
        --reloadcmd "nginx -s reload 2>/dev/null || true"

    echo "[+] Let's Encrypt certificate installed successfully!"
}

# ── 函数：生成自签名证书（降级方案）─────────────────────────────────────────
generate_selfsigned() {
    echo "[*] Generating self-signed certificate (CN=$NGINX_CERT_CN)..."
    openssl req -x509 -newkey rsa:2048 -nodes \
        -keyout "$CERT_DIR/server.key" \
        -out    "$CERT_DIR/server.crt" \
        -days 3650 \
        -subj "/CN=${NGINX_CERT_CN}/O=Internal Services/OU=Platform/C=US"
    echo "[!] Self-signed cert generated. For stronger obfuscation, set DUCKDNS_TOKEN."
}

# ── 主逻辑：证书获取 ──────────────────────────────────────────────────────────
if [ "$USE_SELFSIGNED" = "true" ]; then
    # 强制自签名模式
    [ ! -f "$CERT_DIR/server.crt" ] && generate_selfsigned

elif [ -n "$DUCKDNS_DOMAIN" ] && [ -n "$DUCKDNS_TOKEN" ]; then
    # ✅ DuckDNS 模式：更新 IP → 申请 Let's Encrypt 证书
    update_duckdns_ip

    if [ ! -f "$CERT_DIR/server.crt" ]; then
        obtain_letsencrypt || {
            echo "[!] Let's Encrypt failed, falling back to self-signed certificate."
            generate_selfsigned
        }
    else
        echo "[*] Certificate already exists. acme.sh will auto-renew when needed."
    fi

    # 后台定时任务：每 6 小时更新一次 DuckDNS IP（应对动态 IP 场景）
    # acme.sh 自身已通过 cron 管理证书续期，无需手动处理
    ( while true; do sleep 6h; update_duckdns_ip; done ) &

else
    # 无 Token 且未强制自签名 → 自动降级
    echo "[!] DUCKDNS_TOKEN not set. Falling back to self-signed certificate."
    [ ! -f "$CERT_DIR/server.crt" ] && generate_selfsigned
fi

# ── 渲染 Nginx 配置（将变量替换到模板中）────────────────────────────────────
FULL_DOMAIN="${DUCKDNS_DOMAIN}.duckdns.org"
export NGINX_SERVER_NAME="${FULL_DOMAIN:-_}"
envsubst '${NGINX_SERVER_NAME}' < /etc/nginx/nginx.conf.template > /etc/nginx/nginx.conf

echo "[*] Starting Nginx..."
exec nginx -g 'daemon off;'
