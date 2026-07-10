#!/bin/bash
# =============================================================================
# install-acme.sh — 安装 / 验证 acme.sh
#
# 职责：
#   - 检查 acme.sh 是否已安装（优先使用 volume 内已有版本）
#   - 若未安装则从官方地址下载并安装
#   - 配置默认 CA 为 Let's Encrypt
#
# 被 entrypoint.sh 调用，不应直接执行。
# =============================================================================
set -e

ACME_SH="$HOME/.acme.sh/acme.sh"
ACME_INSTALL_EMAIL="${ACME_EMAIL:-acme@example.com}"

install_acme() {
    echo "[acme] acme.sh not found, downloading from https://get.acme.sh ..."
    curl -fsSL https://get.acme.sh | sh -s "email=${ACME_INSTALL_EMAIL}" --no-cron
    echo "[acme] acme.sh installed at $HOME/.acme.sh"
}

configure_acme() {
    # 设置默认 CA 为 Let's Encrypt（acme.sh 新版默认是 ZeroSSL，需手动切换）
    "$ACME_SH" --set-default-ca --server letsencrypt --quiet 2>/dev/null || true
    echo "[acme] Default CA set to Let's Encrypt."
}

# ── 主逻辑 ────────────────────────────────────────────────────────────────────
if [ -f "$ACME_SH" ]; then
    echo "[acme] acme.sh already installed: $($ACME_SH --version 2>/dev/null | head -1)"
else
    install_acme
fi

configure_acme
