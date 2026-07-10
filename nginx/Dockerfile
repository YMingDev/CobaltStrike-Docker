FROM nginx:alpine

# 运行时依赖：curl（API 请求 / acme.sh 安装）、openssl（证书生成）、
#             socat（acme.sh 内部使用）、bash（脚本运行）、gettext（envsubst）
RUN apk add --no-cache curl openssl socat bash gettext

# 拷贝配置模板与所有脚本
COPY nginx.conf.template /etc/nginx/nginx.conf.template
COPY entrypoint.sh       /entrypoint.sh
COPY scripts/            /scripts/

# 统一设置可执行权限
RUN chmod +x /entrypoint.sh /scripts/*.sh

# 只暴露 50050（DNS-01 验证无需 HTTP，不监听 80 端口）
EXPOSE 50050

ENTRYPOINT ["/entrypoint.sh"]
