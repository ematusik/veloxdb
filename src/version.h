#define KEYDB_REAL_VERSION "6.3.4"
#define KEYDB_VERSION_NUM 0x00060304
extern const char *KEYDB_SET_VERSION;   // Unlike real version, this can be overriden by the config

enum VersionCompareResult
{
    EqualVersion,
    OlderVersion,
    NewerVersion,
    IncompatibleVersion,
};

struct SymVer
{
    long major;
    long minor;
    long build;
};

#ifdef __cplusplus
extern "C"
{
#endif

struct SymVer parseVersion(const char *version);
enum VersionCompareResult compareVersion(struct SymVer *pver);

#ifdef __cplusplus
}
#endif

/* VeloxDB: security-maintained fork of KeyDB. KEYDB_REAL_VERSION is kept at
 * 6.3.4 on purpose: it is used in the replication/active-replica handshake
 * and must stay wire-compatible with upstream KeyDB 6.3.4 peers. */
#ifndef VELOXDB_VERSION
#define VELOXDB_VERSION "6.3.4-velox.1"
#endif
