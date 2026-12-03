# VeloxDB helper shell — drop-in replacement for bitnami/os-shell as used by the
# chart (volumePermissions init container: bash, chown, mkdir, find, sysctl).
# Intentionally minimal: no Go helper binaries, no curl/jq/yq.
#
# Build from the repository root:
#   docker build -f packaging/veloxdb-shell/Dockerfile -t veloxdb-shell:1.0.0 .
# SPDX-License-Identifier: Apache-2.0

ARG BASE_IMAGE=docker.io/library/debian:12-slim
FROM ${BASE_IMAGE}
ARG TARGETARCH
LABEL org.opencontainers.image.title="veloxdb-shell" \
      org.opencontainers.image.source="https://github.com/ematusik/veloxdb" \
      org.opencontainers.image.url="https://github.com/ematusik/veloxdb" \
      org.opencontainers.image.description="Minimal helper shell for the VeloxDB chart (bitnami/os-shell compatible subset)" \
      org.opencontainers.image.licenses="Apache-2.0"
ENV HOME="/" OS_ARCH="${TARGETARCH:-amd64}" OS_FLAVOUR="debian-12" OS_NAME="linux"
COPY packaging/veloxdb-shell/prebuildfs /
COPY packaging/veloxdb/rootfs/opt/bitnami/common/bin/wait-for-port /opt/bitnami/common/bin/wait-for-port
SHELL ["/bin/bash", "-o", "errexit", "-o", "nounset", "-o", "pipefail", "-c"]
RUN install_packages ca-certificates procps && \
    apt-get update -qq && apt-get upgrade -y && \
    apt-get clean && rm -rf /var/lib/apt/lists /var/cache/apt/archives && \
    chmod 0755 /opt/bitnami/common/bin/wait-for-port && \
    (find / -xdev -perm /6000 -type f -exec chmod a-s {} \; || true)
ENV APP_VERSION="1.0.0" BITNAMI_APP_NAME="os-shell" PATH="/opt/bitnami/common/bin:$PATH"
USER 1001
