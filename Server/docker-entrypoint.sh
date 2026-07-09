#!/bin/bash
set -e

source ./source-common.sh

# ── 1. 确定服务器 IP ──────────────────────────────────────────────────────────
IP="${COBALT_STRIKE_IP}"
if [ -z "$IP" ]; then
    IP=$(hostname -I | awk '{print $1}')
    print_info "COBALT_STRIKE_IP not set. Auto-detected: $IP"
fi

# ── 2. 确认密码 ────────────────────────────────────────────────────────────────
PASSWORD="${COBALT_STRIKE_PASSWORD}"
if [ -z "$PASSWORD" ]; then
    print_error "COBALT_STRIKE_PASSWORD environment variable is required."
    exit 1
fi

# ── 3. Keystore 管理 ──────────────────────────────────────────────────────────
KEYSTORE_PASS="${KEYSTORE_PASS:-0123456}"
CERT_CN="${CERT_CN:-localhost}"

if [ "${RESET_KEYSTORE}" = "true" ] && [ -e ./cobaltstrike.store ]; then
    print_info "RESET_KEYSTORE=true: Removing existing keystore..."
    rm -f ./cobaltstrike.store
fi

echo
if [ -e ./cobaltstrike.store ]; then
    print_info "Will use existing X509 certificate and keystore (for SSL)"
else
    print_info "Generating new X509 certificate and keystore (for SSL)"
    keytool -keystore ./cobaltstrike.store \
        -storepass "${KEYSTORE_PASS}" \
        -keypass "${KEYSTORE_PASS}" \
        -genkey -keyalg RSA -keysize 2048 \
        -alias cobaltstrike \
        -dname "CN=${CERT_CN}, OU=IT, O=Company, L=New York, S=NY, C=US" \
        -validity 3650
fi

# ── 4. 启动 TeamServer ────────────────────────────────────────────────────────
PROFILE="${COBALT_STRIKE_PROFILE}"
print_section_header "Starting Cobalt Strike TeamServer"
print_info "Bind: 0.0.0.0:50050 | Advertised IP: $IP"

CMD_ARGS=(
    -Dcobaltstrike.server_port=50050
    -Dcobaltstrike.server_bindto=0.0.0.0
    -Djavax.net.ssl.keyStore=./cobaltstrike.store
    -Djavax.net.ssl.keyStorePassword="${KEYSTORE_PASS}"
    teamserver "${IP}" "${PASSWORD}"
)

if [ -n "$PROFILE" ]; then
    print_info "Using Malleable C2 Profile: $PROFILE"
    exec ./TeamServerImage "${CMD_ARGS[@]}" "${PROFILE}"
else
    exec ./TeamServerImage "${CMD_ARGS[@]}"
fi
