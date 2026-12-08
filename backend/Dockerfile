# syntax=docker/dockerfile:1

# ---------- 构建阶段：Maven + JDK 17 ----------
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /build
COPY . .
RUN mvn -B -Dmaven.test.skip=true -pl smart-boot -am package

# ---------- 运行阶段：JRE 17 ----------
FROM eclipse-temurin:17-jre
WORKDIR /app

# curl 用于 compose 健康检查
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=build /build/smart-boot/target/smart-boot-exec.jar /app/app.jar

EXPOSE 9999 4573 8091

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
