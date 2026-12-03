<p align="center">
  <img src="docs/assets/brand/veloxdb-banner.svg" alt="VeloxDB" width="640">
</p>

<p align="center">
  <a href="https://github.com/ematusik/veloxdb/actions/workflows/veloxdb.yml"><img alt="CI" src="https://github.com/ematusik/veloxdb/actions/workflows/veloxdb.yml/badge.svg?branch=velox/6.3"></a>
</p>

# VeloxDB

**VeloxDB** is a security-maintained fork of [KeyDB](https://github.com/Snapchat/KeyDB)
6.3.4 (multithreaded Redis fork with active replication / multi-master). KeyDB has had
no release since October 2023; VeloxDB backports the security fixes released since then
in the Redis 6.2 / 7.2 maintenance branches and ships drop-in replacements for the
Bitnami container images and Helm chart.

* **Same server**: KeyDB 6.3.4 + ~30 security backports (full list:
  [SECURITY-BACKPORTS.md](SECURITY-BACKPORTS.md)). Wire-compatible with stock KeyDB
  6.3.4 peers, so a multi-master mesh can be upgraded one node at a time.
* **Same image contract** as `bitnami/keydb:6.3.4-debian-12-rXX`: paths under
  `/opt/bitnami`, `/bitnami/keydb/data`, `KEYDB_*` env vars, scripts, UID 1001.
* **Same chart contract** as `bitnami/keydb` 0.5.23: identical `values.yaml` keys,
  resource names, labels and selectors (CI renders both charts and diffs them).

Original KeyDB README: [README-KEYDB.md](README-KEYDB.md).

## Artifacts

| Artifact | Replaces | Tag |
|---|---|---|
| `ghcr.io/ematusik/veloxdb` | `bitnami/keydb` | `6.3.4-velox.N` |
| `ghcr.io/ematusik/veloxdb-exporter` | `bitnami/redis-exporter` | `1.99.0-velox.N` |
| `ghcr.io/ematusik/veloxdb-shell` | `bitnami/os-shell` (subset used by the chart) | `1.0.0` |
| `oci://ghcr.io/ematusik/charts/veloxdb` | `bitnamicharts/keydb` | `1.x` |

Images are built for `linux/amd64` and `linux/arm64`, scanned with Trivy (build fails on
fixable HIGH/CRITICAL), shipped with SBOM + provenance and signed with cosign (keyless).
A weekly scheduled build picks up Debian security updates.

## Migrating from bitnami/keydb

Release name, namespace and values stay the same; only the chart reference and image
coordinates change. With ArgoCD:

```yaml
sources:
- repoURL: <your chart mirror>          # mirror of oci://ghcr.io/ematusik/charts
  chart: <path>/veloxdb
  targetRevision: 1.0.*
  helm:
    valueFiles:
    - $values/apps/<app>/values/values.yaml
```

```yaml
# values.yaml - only these keys change
image:
  registry: <your registry mirror>
  repository: <path>/veloxdb
  tag: 6.3.4-velox.1
metrics:
  image:
    registry: <your registry mirror>
    repository: <path>/veloxdb-exporter
    tag: 1.99.0-velox.1
```

The chart defaults `nameOverride` to `keydb`, so the StatefulSet, Services, ConfigMaps
and PVCs keep their names and selectors: ArgoCD updates them in place (rolling restart)
instead of recreating them on empty volumes. If you already set `nameOverride` or
`fullnameOverride`, your value still wins.

Behaviour changes are listed at the end of [SECURITY-BACKPORTS.md](SECURITY-BACKPORTS.md)
(read-only Lua globals, `lua-enable-deprecated-api`, unauthenticated output limit).

## Versioning

`6.3.4-velox.N`: `6.3.4` is the KeyDB base (also what `INFO` reports as
`redis_version`, kept for replication compatibility); `N` increments with each
security release. `INFO server` additionally reports `veloxdb_version`.

## Building locally

```bash
make -j"$(nproc)" BUILD_TLS=yes USE_SYSTEMD=no NO_MOTD=yes
./runtest --clients 8                         # full test suite

docker build -f packaging/veloxdb/Dockerfile          -t veloxdb:dev .
docker build -f packaging/veloxdb-exporter/Dockerfile -t veloxdb-exporter:dev .
docker build -f packaging/veloxdb-shell/Dockerfile    -t veloxdb-shell:dev .

hack/chart-compat-diff.sh                     # needs helm + access to registry-1.docker.io
```

## Backporting a new fix

```bash
git remote add redis https://github.com/redis/redis.git && git fetch redis 6.2 7.2
hack/backport.sh <redis-commit>          # maps src/*.c -> *.cpp, 3-way merge
# resolve: server. -> g_pserver->, o->ptr -> ptrFromObj(o), (char*)o->ptr -> szFromObj(o)
make distclean && make -j BUILD_TLS=yes NO_MOTD=yes && ./runtest --single <unit>
```

Then add the row to `SECURITY-BACKPORTS.md`, regenerate `vex/veloxdb.openvex.json`,
bump `VELOXDB_VERSION` (`src/version.h`), `VELOX_VERSION` (workflow), chart
`appVersion`/`version` and image tags, and tag `vX.Y.Z`.

Note: `make` does not rebuild `deps/` (Lua, hiredis) after their sources change.
Always run `make distclean` after backporting a fix under `deps/`.

## License

Server code: BSD-3-Clause (KeyDB / Redis). Packaging scripts under `packaging/*/prebuildfs`,
`packaging/*/rootfs` and the Helm chart are derived from Bitnami (Broadcom) and remain
Apache-2.0. VeloxDB is not affiliated with Snap Inc., Redis Ltd. or Broadcom/Bitnami.
