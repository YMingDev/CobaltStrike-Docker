#!/bin/bash
# =============================================================================
# update-duckdns.sh — 更新 DuckDNS A 记录（DDNS）
#
# 职责：
#   - 获取当前服务器公网 IP
#   - 调用 DuckDNS API 将子域名 A 记录更新到此 IP
#   - 打印更新结果并在失败时退出非零状态码
#
# 环境变量：
#   DUCKDNS_DOMAIN  — 子域名（不含 .duckdns.org），如 mycs
#   DUCKDNS_TOKEN   — DuckDNS Token
#
# 被 entrypoint.sh 调用，也可以单独在容器内执行：
#   docker exec cs-nginx-proxy /scripts/update-duckdns.sh
# =============================================================================
set -e

DUCKDNS_DOMAIN="${DUCKDNS_DOMAIN}"
DUCKDNS_TOKEN="${DUCKDNS_TOKEN}"

# ── 参数校验 ──────────────────────────────────────────────────────────────────
if [ -z "$DUCKDNS_DOMAIN" ] || [ -z "$DUCKDNS_TOKEN" ]; then
    echo "[duckdns] ERROR: DUCKDNS_DOMAIN and DUCKDNS_TOKEN must be set." >&2
    exit 1
fi

# ── 获取公网 IP ───────────────────────────────────────────────────────────────
# 依次尝试多个公共 IP 查询服务，提升可靠性
get_public_ip() {
    local IP
    for service in \
        "https://api.ipify.org" \
        "https://icanhazip.com" \
        "https://ifconfig.me"; do
        IP=$(curl -fsSL --max-time 5 "$service" 2>/dev/null | tr -d '[:space:]')
        if [[ "$IP" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            echo "$IP"
            return 0
        fi
    done
    echo "[duckdns] ERROR: Failed to determine public IP address." >&2
    return 1
}

# ── 更新 DuckDNS A 记录 ───────────────────────────────────────────────────────
update_ip() {
    local PUBLIC_IP="$1"
    echo "[duckdns] Updating ${DUCKDNS_DOMAIN}.duckdns.org -> ${PUBLIC_IP} ..."

    local RESPONSE
    RESPONSE=$(curl -fsSL --max-time 10 \
        "https://www.duckdns.org/update?domains=${DUCKDNS_DOMAIN}&token=${DUCKDNS_TOKEN}&ip=${PUBLIC_IP}")

    if echo "$RESPONSE" | grep -q "^OK"; then
        echo "[duckdns] ✅ Update successful: ${DUCKDNS_DOMAIN}.duckdns.org -> ${PUBLIC_IP}"
    else
        echo "[duckdns] ❌ Update failed. DuckDNS response: ${RESPONSE}" >&2
        exit 1
    fi
}

# ── 主逻辑 ────────────────────────────────────────────────────────────────────
PUBLIC_IP=$(get_public_ip)
update_ip "$PUBLIC_IP"
