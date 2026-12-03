# VeloxDB metrics exporter — drop-in replacement for bitnami/redis-exporter
# (same layout: /opt/bitnami/redis-exporter/bin/redis_exporter, bash, UID 1001).
# Built from source with a current Go toolchain so Go stdlib CVEs are patched.
#
# Build from the repository root:
#   docker build -f packaging/veloxdb-exporter/Dockerfile -t veloxdb-exporter:1.99.0-velox.1 .
# SPDX-License-Identifier: MIT AND Apache-2.0

ARG BASE_IMAGE=docker.io/library/debian:12-slim
ARG GO_IMAGE=docker.io/library/golang:1-bookworm

FROM ${GO_IMAGE} AS build
ARG REDIS_EXPORTER_VERSION=v1.99.0
ENV CGO_ENABLED=0 GOFLAGS=-trimpath
RUN git clone --depth 1 --branch "${REDIS_EXPORTER_VERSION}" https://github.com/oliver006/redis_exporter.git /src
WORKDIR /src
# Bump all Go module dependencies to their latest patch releases before building.
RUN go get -u=patch ./... && go mod tidy && \
    go build -ldflags "-s -w -X main.BuildVersion=${REDIS_EXPORTER_VERSION#v} -X main.BuildCommitSha=$(git rev-parse HEAD) -X main.BuildDate=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      -o /out/redis_exporter . && \
    install -m 0644 LICENSE /out/LICENSE

FROM ${BASE_IMAGE}
ARG TARGETARCH
ARG REDIS_EXPORTER_VERSION=v1.99.0
LABEL org.opencontainers.image.title="veloxdb-exporter" \
      org.opencontainers.image.source="https://github.com/ematusik/veloxdb" \
      org.opencontainers.image.url="https://github.com/ematusik/veloxdb" \
      org.opencontainers.image.description="Prometheus exporter for VeloxDB/KeyDB (oliver006/redis_exporter), bitnami/redis-exporter compatible" \
      org.opencontainers.image.licenses="MIT AND Apache-2.0"
ENV HOME="/" OS_ARCH="${TARGETARCH:-amd64}" OS_FLAVOUR="debian-12" OS_NAME="linux"
COPY packaging/veloxdb-exporter/prebuildfs /
SHELL ["/bin/bash", "-o", "errexit", "-o", "nounset", "-o", "pipefail", "-c"]
RUN install_packages ca-certificates procps && \
    apt-get update -qq && apt-get upgrade -y && \
    apt-get clean && rm -rf /var/lib/apt/lists /var/cache/apt/archives
COPY --from=build /out/redis_exporter /opt/bitnami/redis-exporter/bin/redis_exporter
COPY --from=build /out/LICENSE /opt/bitnami/redis-exporter/LICENSE
RUN chmod g+rwX /opt/bitnami && (find / -xdev -perm /6000 -type f -exec chmod a-s {} \; || true)
ENV APP_VERSION="${REDIS_EXPORTER_VERSION#v}" \
    BITNAMI_APP_NAME="redis-exporter" \
    PATH="/opt/bitnami/redis-exporter/bin:$PATH"
EXPOSE 9121
USER 1001
ENTRYPOINT [ "redis_exporter" ]
