FROM --platform=linux/amd64 ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# 安装 OpenJDK 11 JRE、虚拟桌面栈（Xvfb + Fluxbox + x11vnc + noVNC）、中文字体
RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-11-jre \
    xvfb \
    fluxbox \
    x11vnc \
    novnc \
    websockify \
    fonts-wqy-zenhei \
    fonts-wqy-microhei \
    fonts-noto-cjk \
    fonts-dejavu \
    dbus-x11 \
    x11-utils \
    && rm -rf /var/lib/apt/lists/*

# 设置 noVNC 默认首页（直接进入 VNC 视图，无需手动点击）
RUN ln -sf /usr/share/novnc/vnc.html /usr/share/novnc/index.html

WORKDIR /app

COPY . /app

RUN chmod +x entrypoint.sh cobaltstrike-client.sh

# 6080: noVNC Web 控制台（浏览器访问），5900: 原始 VNC 端口
EXPOSE 6080 5900

ENTRYPOINT ["./entrypoint.sh"]
