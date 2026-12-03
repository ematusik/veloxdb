#!/usr/bin/env bash
# Renders bitnami/keydb (upstream) and charts/veloxdb with the same values and
# fails if anything other than chart metadata labels differs.
# Usage: hack/chart-compat-diff.sh [values-file ...]   (default: ci/compat-values/*.yaml)
set -euo pipefail
BITNAMI_VERSION="${BITNAMI_VERSION:-0.5.23}"
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT

helm pull oci://registry-1.docker.io/bitnamicharts/keydb --version "$BITNAMI_VERSION" -d "$work" >/dev/null
tar -xzf "$work/keydb-${BITNAMI_VERSION}.tgz" -C "$work"

# Normalise fields that are expected to differ (chart name/version labels, NOTES).
normalise() {
  sed -E \
    -e 's#(helm\.sh/chart: )"?[a-z]+-[0-9][^" ]*"?#\1CHART#' \
    -e 's#(app\.kubernetes\.io/version: )"?[^" ]+"?#\1VERSION#' \
    -e '/^# Source: /s#^\# Source: [a-z]+/#\# Source: CHART/#'
}

rc=0
files=("$@"); [[ ${#files[@]} -gt 0 ]] || files=("$root"/ci/compat-values/*.yaml)
for v in "${files[@]}"; do
  echo "== $(basename "$v")"
  helm template pr-keydb "$work/keydb"        -n test -f "$v" | normalise > "$work/upstream.yaml"
  helm template pr-keydb "$root/charts/veloxdb" -n test -f "$v" | normalise > "$work/velox.yaml"
  if diff -u "$work/upstream.yaml" "$work/velox.yaml"; then echo "   identical"; else rc=1; fi
done
exit $rc
