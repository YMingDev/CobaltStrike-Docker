FROM --platform=linux/amd64 eclipse-temurin:11-jdk

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    iproute2 \
    curl \
    && rm -rf /var/lib/apt/lists/*

COPY . /app

RUN chmod +x teamserver TeamServerImage c2lint docker-entrypoint.sh

# TeamServer 管理端口（内部固定，外部通过 Docker 端口映射控制）
EXPOSE 50050

ENTRYPOINT ["./docker-entrypoint.sh"]
