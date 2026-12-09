# 后端运行时镜像：JAR 由宿主机 Maven 构建（见 deploy/oneclick.sh）
# 运行时基础镜像可通过 --build-arg BACKEND_RUNTIME_IMAGE 覆盖
ARG BACKEND_RUNTIME_IMAGE=eclipse-temurin:17-jre
FROM ${BACKEND_RUNTIME_IMAGE}

WORKDIR /app

# curl 用于 compose 健康检查
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

COPY smart-boot-exec.jar /app/app.jar

EXPOSE 9999 4573 8091

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
