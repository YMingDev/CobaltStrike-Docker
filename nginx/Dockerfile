FROM nginx:alpine

# acme.sh 依赖：curl（API 请求）、openssl（证书操作）、socat（acme.sh 内部使用）、bash、gettext（envsubst）
RUN apk add --no-cache curl openssl socat bash gettext

# 安装 acme.sh（纯 shell，无需 Python，比 certbot 轻量得多）
RUN curl https://get.acme.sh | sh -s email=placeholder@example.com

COPY nginx.conf.template /etc/nginx/nginx.conf.template
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# 只暴露 50050，不再需要 80 端口（DNS-01 验证无需 HTTP）
EXPOSE 50050

ENTRYPOINT ["/entrypoint.sh"]
