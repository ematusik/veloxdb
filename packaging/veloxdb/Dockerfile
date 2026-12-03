# VeloxDB container image — drop-in replacement for bitnami/keydb:6.3.4-debian-12-rXX
#
# Keeps the Bitnami filesystem layout, scripts, env vars and UID 1001 so that the
# bitnami/keydb Helm chart (and the VeloxDB chart) work without changes.
#
# Build from the repository root:
#   docker build -f packaging/veloxdb/Dockerfile -t veloxdb:6.3.4-velox.1 .
#
# SPDX-License-Identifier: BSD-3-Clause AND Apache-2.0
#   (KeyDB/VeloxDB sources: BSD-3-Clause; Bitnami scripts in prebuildfs/ and rootfs/: Apache-2.0)

ARG BASE_IMAGE=docker.io/library/debian:12-slim

########################################################################
# Build stage
########################################################################
FROM ${BASE_IMAGE} AS build

ARG VELOX_GIT_SHA=00000000
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      build-essential pkg-config ca-certificates \
      autoconf automake libtool \
      libssl-dev uuid-dev zlib1g-dev libbz2-dev libzstd-dev && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . .

# NO_MOTD=yes drops the libcurl dependency (and its ~25 transitive libraries).
# MOTD only fetched a banner from keydb.dev at startup; the 'enable-motd'
# config directive is still accepted.
RUN make distclean >/dev/null 2>&1 || true; \
    make -j"$(nproc)" BUILD_TLS=yes USE_SYSTEMD=no NO_MOTD=yes && \
    mkdir -p /out/opt/bitnami/keydb/bin /out/opt/bitnami/keydb/etc && \
    for b in keydb-server keydb-cli keydb-benchmark keydb-check-aof keydb-check-rdb keydb-sentinel; do \
      install -m 0755 "src/${b}" /out/opt/bitnami/keydb/bin/; \
    done && \
    install -m 0644 keydb.conf /out/opt/bitnami/keydb/etc/keydb-default.conf && \
    install -m 0644 COPYING /out/opt/bitnami/keydb/LICENSE && \
    # Resolve the exact runtime packages from the binaries' shared libraries,
    # so the runtime stage installs nothing more than needed.
    ldd /out/opt/bitnami/keydb/bin/keydb-server /out/opt/bitnami/keydb/bin/keydb-cli \
      | awk '/=>/ {print $3}' | sort -u \
      | xargs -r dpkg -S 2>/dev/null | cut -d: -f1 | sort -u > /out/runtime-packages.txt && \
    cat /out/runtime-packages.txt

########################################################################
# Runtime stage
########################################################################
FROM ${BASE_IMAGE}
ARG BASE_IMAGE

ARG TARGETARCH
ARG VELOX_VERSION=6.3.4-velox.1
ARG VELOX_GIT_SHA=00000000
ARG IMAGE_REVISION=1

LABEL org.opencontainers.image.title="veloxdb" \
      org.opencontainers.image.source="https://github.com/ematusik/veloxdb" \
      org.opencontainers.image.url="https://github.com/ematusik/veloxdb" \
      org.opencontainers.image.description="VeloxDB - security-maintained fork of KeyDB 6.3.4, drop-in compatible with bitnami/keydb" \
      org.opencontainers.image.version="${VELOX_VERSION}" \
      org.opencontainers.image.revision="${VELOX_GIT_SHA}" \
      org.opencontainers.image.licenses="BSD-3-Clause AND Apache-2.0" \
      org.opencontainers.image.base.name="${BASE_IMAGE}"

ENV HOME="/" \
    OS_ARCH="${TARGETARCH:-amd64}" \
    OS_FLAVOUR="debian-12" \
    OS_NAME="linux"

COPY packaging/veloxdb/prebuildfs /
SHELL ["/bin/bash", "-o", "errexit", "-o", "nounset", "-o", "pipefail", "-c"]

COPY --from=build /out/runtime-packages.txt /tmp/runtime-packages.txt
RUN install_packages ca-certificates procps $(grep -vE '^(libc6|libgcc-s1|libstdc\+\+6)$' /tmp/runtime-packages.txt) libstdc++6 libgcc-s1 && \
    rm -f /tmp/runtime-packages.txt && \
    apt-get update -qq && apt-get upgrade -y && \
    apt-get clean && rm -rf /var/lib/apt/lists /var/cache/apt/archives

COPY --from=build /out/opt/bitnami /opt/bitnami
COPY packaging/veloxdb/rootfs /

RUN chmod 0755 /opt/bitnami/common/bin/wait-for-port && \
    chmod g+rwX /opt/bitnami && \
    find / -xdev -perm /6000 -type f -exec chmod a-s {} \; || true
RUN /opt/bitnami/scripts/keydb/postunpack.sh

ENV APP_VERSION="6.3.4" \
    BITNAMI_APP_NAME="keydb" \
    VELOXDB_VERSION="${VELOX_VERSION}" \
    IMAGE_REVISION="${IMAGE_REVISION}" \
    PATH="/opt/bitnami/common/bin:/opt/bitnami/keydb/bin:$PATH"

EXPOSE 6379

USER 1001
ENTRYPOINT [ "/opt/bitnami/scripts/keydb/entrypoint.sh" ]
CMD [ "/opt/bitnami/scripts/keydb/run.sh" ]
