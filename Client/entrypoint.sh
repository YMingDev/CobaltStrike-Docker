#!/bin/bash
set -e

export DISPLAY=:1
RESOLUTION="${RESOLUTION:-1440x900x24}"

# 1. 启动 Xvfb 虚拟显示（软件渲染，极低性能开销）
echo "[*] Starting Xvfb ($RESOLUTION)..."
Xvfb :1 -screen 0 $RESOLUTION -ac +extension GLX +render -noreset &
sleep 1

# 2. 启动 Fluxbox 窗口管理器（使 GUI 可正常最大化/移动/调整大小）
echo "[*] Starting Fluxbox window manager..."
fluxbox &
sleep 1

# 3. 启动 x11vnc VNC 服务
echo "[*] Starting x11vnc..."
if [ -n "$VNC_PASSWORD" ]; then
    mkdir -p ~/.vnc
    x11vnc -storepasswd "$VNC_PASSWORD" ~/.vnc/passwd
    x11vnc -rfbport 5900 -shared -forever -bg -display :1 -rfbauth ~/.vnc/passwd -noxdamage -quiet
else
    echo "[!] Warning: VNC_PASSWORD not set, running without authentication."
    x11vnc -rfbport 5900 -shared -forever -bg -display :1 -nopw -noxdamage -quiet
fi

# 4. 启动 websockify 代理，使浏览器可通过 WebSocket 连接 VNC
echo "[*] Starting noVNC websockify proxy on port 6080..."
websockify --web=/usr/share/novnc/ 6080 localhost:5900 &

# 等待 VNC 服务完全就绪
sleep 2

echo "[*] =================================================="
echo "[*] noVNC GUI ready at: http://localhost:6080/"
echo "[*] =================================================="

# 5. 启动 Cobalt Strike Client（所有参数透传）
echo "[*] Launching Cobalt Strike Client..."
exec bash ./cobaltstrike-client.sh "$@"
