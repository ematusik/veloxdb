#!/usr/bin/env bash
# Apply a redis/redis commit onto this tree, mapping src/*.c -> src/*.cpp where
# KeyDB renamed files, using a 3-way merge. Usage: hack/backport.sh <redis-commit>
# (requires: git remote add redis https://github.com/redis/redis.git && git fetch redis 6.2 7.2)
set -uo pipefail
c=$1
tmp=$(mktemp)
git format-patch -1 --stdout "$c" > "$tmp"
for f in $(git show --name-only --format= "$c"); do
  if [[ $f == src/*.c && ! -e $f && -e ${f}pp ]]; then
    sed -i "s#\([ab]/\)$f\b#\1${f}pp#g" "$tmp"
  fi
done
if git am -3 --keep-non-patch "$tmp" >/tmp/bp.log 2>&1; then
  echo "OK  $c $(git log -1 --format=%s)"; rm -f "$tmp"; exit 0
else
  echo "CONFLICT $c"; git status --short | grep -E '^(UU|AA|DU|UD|DD|AU|UA)'; rm -f "$tmp"; exit 1
fi
