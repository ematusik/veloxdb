# VeloxDB security backports

VeloxDB = KeyDB `v6.3.4` (Snapchat/KeyDB, last release Oct 2023) + security fixes
backported from the Redis **6.2** maintenance branch (6.2.7 → 6.2.24, the branch
KeyDB 6.3.x is derived from) and selected fixes from Redis 7.2.x.

Every fix is a separate commit on the `velox/6.3` branch. Upstream fixes keep the
original author, message and a `(cherry picked from …)` trail; KeyDB-specific
adaptations (C → C++ files, `server.` → `g_pserver->`, per-thread Lua client,
`keydb` Lua global) are resolved inside that commit or in a follow-up commit
prefixed with `KeyDB:` / `VeloxDB:`.

Source of the CVE list: Bitnami vulndb (`data/keydb`), OSV, Redis 6.2/7.2 release
notes. Status: **fixed** = patched in VeloxDB; **n/a** = code path does not exist in
the KeyDB 6.3 code base.

## Fixed

| CVE / issue | Severity | Area | Upstream fix | Redis release |
|---|---|---|---|---|
| CVE-2022-24735 | High | Lua sandbox: code injection running with another user's ACL | 13c1e1f29, 21414ad48, b2ce3719a, 11b602fbf, afb48c6cc (+ VeloxDB `keydb` global allow-list) | 6.2.7 |
| CVE-2022-24736 | Medium | Lua: NULL deref on malformed script | same series as above | 6.2.7 |
| #11032 | — | Lua: crash when script returns a table with metatable | e1b17f123 | 6.2.8 |
| #9652 | — | Sentinel logs `auth-pass` in clear text | 389c5e14a | 6.2.8 |
| — | — | EXPIRE overflow check | 49c1c96fc | 6.2.7 |
| CVE-2022-36021 | Medium | KEYS/SCAN pattern matching exponential time (DoS) | f44b6a0e9 | 6.2.11 |
| CVE-2022-24834 | High | Lua cjson/cmsgpack heap overflow | 405d14fd4 | 6.2.13 |
| CVE-2023-45145 | Low | Unix socket chmod after listen (race) | 8f30d2a60 | 6.2.14 |
| CVE-2024-31449 | High | Lua `bit.tohex` stack overflow → RCE | 1f7c148be | 6.2.16 |
| CVE-2024-31228 | Medium | Unbounded pattern matching (DoS) | 9317bf646 | 6.2.16 |
| CVE-2024-46981 | Critical | Lua GC use-after-free → RCE | ca0a9ab82 | 6.2.17 |
| CVE-2025-21605 | High | Unauthenticated client output buffer growth (DoS) | 5e93f9cb9 | 6.2.18 |
| CVE-2025-32023 | High | HyperLogLog out-of-bounds write → RCE | df47cffd0 | 6.2.19 |
| CVE-2025-48367 | High | accept() error handling (DoS) | 0fe674359 | 6.2.19 |
| CVE-2025-49844 | Critical | "RediShell" Lua use-after-free → RCE | 5785f3e6e | 6.2.20 |
| CVE-2025-46817 | High | Lua `unpack` integer overflow → RCE | 229af5a62 | 6.2.20 |
| CVE-2025-46818 | High | Lua script running in another user's context | de5e6aef1 (new config `lua-enable-deprecated-api`, default `no`) | 6.2.20 |
| CVE-2025-46819 | High | Lua lexer out-of-bounds read (DoS) | ef2255405 | 6.2.20 |
| — | High | HyperLogLog MurmurHash overflow with 2 GB+ entries | 0bca98244 | 6.2.21 |
| — | — | DENYOOM flag for SUBSCRIBE/PSUBSCRIBE | 5c4246b55 | 6.2.22 |
| CVE-2026-25243 | High | RESTORE invalid memory access → RCE | f3304e009 | 6.2.22 |
| — | — | Lua debugger crash on non-string error | fd0be291f | 6.2.22 |
| — | High | Stream RESTORE with shared NACK → use-after-free | 41a958720 | 6.2.23 |
| — | Medium | ACL key-permission bypass in SORT | 6218ec203 | 6.2.23 |
| — | High | TLS pending-data list use-after-free | b12c4db14 | 6.2.24 |
| — | High | PUBLISH > 4 GB heap overflow on cluster bus | c9c8ba4a0 (manual port) | 7.2.17 |
| CVE-2026-23631 (analogous) | High | Full sync processed while a timed-out script runs | 80c2b5a0a (adapted guard) | 7.2.14 |
| CVE-2021-32762 follow-up | — | hiredis calloc() overflow | 21ab5d4f7 | 6.2.7 |

Fixes that KeyDB 6.3.4 already contained (CVE-2021-*, CVE-2022-35977,
CVE-2023-22458, CVE-2023-25155, CVE-2023-28856) were verified and left unchanged.

## Not applicable to the KeyDB 6.3 code base

| CVE / issue | Reason |
|---|---|
| CVE-2026-23479, #15594 (blocked client UAF) | Requires client eviction (`maxmemory-clients`, Redis 7.0+); not present. Redis did not backport to 6.2. |
| ACL GEORADIUS/XREAD key checks, ACL KEYNUM OOB (7.2.16) | Depend on 7.x key-specs / ACL selectors; Redis did not backport to 6.2. |
| CVE-2024-31227, CVE-2024-51741 | ACL selectors (7.0+). |
| CVE-2025-27151 | `redis-check-aof` multi-part AOF (7.0+). |
| CVE-2025-62507 | XACKDEL (8.2+). |
| CVE-2026-25588 / CVE-2026-25589 | RedisTimeSeries / RedisBloom modules (not shipped). |
| CVE-2025-46686 | Disputed; Redis did not change 6.2. Mitigate with `client-query-buffer-limit` and auth. |
| CVE-2022-31144, CVE-2022-35951, CVE-2023-36824, CVE-2023-41053, CVE-2023-41056 and other 7.x-only entries | Code introduced in Redis 7.x. |

## Behaviour changes worth knowing

* **Lua globals are read-only** (CVE-2022-24735). Scripts that *create* globals
  (`x = 1` without `local`) already failed on KeyDB 6.3.4; scripts that *modify*
  built-in tables (e.g. `string.foo = …`) now fail too.
* **`lua-enable-deprecated-api`** (default `no`): `getfenv`/`setfenv`/`newproxy`
  are no longer available to scripts unless enabled (CVE-2025-46818).
* **Unauthenticated clients** are disconnected when their reply buffer exceeds
  1 KB (CVE-2025-21605).
* **MOTD is compiled out** in the container image (`NO_MOTD=yes`): no outbound
  call to keydb.dev and no libcurl in the image. `enable-motd` is still accepted.
* `redis_version` in `INFO` and the replication handshake stay `6.3.4` so VeloxDB
  nodes interoperate with stock KeyDB 6.3.4 peers (mixed multi-master during
  rollout works). The fork version is reported as `veloxdb_version`.
