#if defined(__APPLE__)
#define _DARWIN_C_SOURCE
#else
#define _DEFAULT_SOURCE
#define _XOPEN_SOURCE 700
#endif

#include "client-update.h"

#include <errno.h>
#include <fcntl.h>
#include <ftw.h>
#include <limits.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#include <sys/random.h>
#if defined(__APPLE__)
#include <sys/proc.h>
#include <sys/sysctl.h>
#define BUNDLE "ramshoot-macos-arm64"
#define TREE BUNDLE "/Ramshoot.app"
#define LAUNCHER_REL "Contents/MacOS/Ramshoot"
#define VERSION_REL "Contents/Resources/VERSION"
#else
#define BUNDLE "ramshoot-linux-x86_64"
#define TREE BUNDLE
#define LAUNCHER_REL "ramshoot-client"
#define VERSION_REL "VERSION"
#endif
#define ASSET BUNDLE ".tar.gz"
#define OFFICIAL_RELEASES "https://github.com/hirsel-lang/ramshoot/releases"
#define CURL "/usr/bin/curl"
#define TAG_MAX 32

// Only the test build reads its releases from a local fixture over plain HTTP.
#ifdef RAMSHOOT_UPDATE_TESTING
#define PROTO "=http,https"
static const char *releases(void) {
    const char *fixture = getenv("RAMSHOOT_UPDATE_TEST_RELEASES");
    return fixture && *fixture ? fixture : OFFICIAL_RELEASES;
}
static int injected(const char *step) {
    const char *fail = getenv("RAMSHOOT_UPDATE_TEST_FAIL");
    return fail && strcmp(fail, step) == 0;
}
#else
#define PROTO "=https"
static const char *releases(void) { return OFFICIAL_RELEASES; }
static int injected(const char *step) {
    (void)step;
    return 0;
}
#endif

typedef enum { P_NONE, P_CHECK, P_RESOLVE, P_SUMS, P_SIZE, P_ASSET, P_EXTRACT, P_SEALED } Phase;

static struct {
    char install[PATH_MAX];
    char parent[PATH_MAX];
    char channel[PATH_MAX];
    const char *kind;
    char installed[TAG_MAX + 1];
    int argc;
    char **argv;
    pid_t game;
    unsigned long long game_start;

    unsigned long long seq;
    const char *state;
    char available[TAG_MAX + 1];
    unsigned long long done, total;
    const char *reason;
    char approved[TAG_MAX + 1];
    char target[TAG_MAX + 1];
    char want[65];
    char work[PATH_MAX];
    int armed;

    Phase phase;
    pid_t job;
    int job_fd;
    char out[16384];
    size_t out_len;
} u;

// ---------------------------------------------------------------------------------------------
// Release tags
// ---------------------------------------------------------------------------------------------

static int is_digit(char c) { return c >= '0' && c <= '9'; }

static int is_tag_char(char c) {
    return is_digit(c) || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '.' || c == '-';
}

// The form the release workflow tags: v<d>.<d>.<d>, optionally -[0-9A-Za-z.-]+, at most 32 bytes.
static int valid_tag(const char *s, size_t n) {
    if (n < 6 || n > TAG_MAX || s[0] != 'v') {
        return 0;
    }
    size_t i = 1;
    for (int part = 0; part < 3; ++part) {
        size_t start = i;
        while (i < n && is_digit(s[i])) {
            ++i;
        }
        if (i == start) {
            return 0;
        }
        if (part < 2) {
            if (i >= n || s[i] != '.') {
                return 0;
            }
            ++i;
        }
    }
    if (i == n) {
        return 1;
    }
    if (s[i] != '-' || i + 1 == n) {
        return 0;
    }
    for (++i; i < n; ++i) {
        if (!is_tag_char(s[i])) {
            return 0;
        }
    }
    return 1;
}

static int cmp_digits(const char *a, size_t an, const char *b, size_t bn) {
    while (an > 1 && *a == '0') {
        ++a;
        --an;
    }
    while (bn > 1 && *b == '0') {
        ++b;
        --bn;
    }
    if (an != bn) {
        return an < bn ? -1 : 1;
    }
    int c = memcmp(a, b, an);
    return c < 0 ? -1 : c > 0;
}

static int all_digits(const char *s, size_t n) {
    for (size_t i = 0; i < n; ++i) {
        if (!is_digit(s[i])) {
            return 0;
        }
    }
    return n > 0;
}

// Semantic version precedence of two valid tags: a release outranks its prereleases, and
// prerelease identifiers compare numerically when both are digits, otherwise by ASCII.
static int tag_cmp(const char *a, const char *b) {
    const char *pa = a + 1, *pb = b + 1;
    for (int part = 0; part < 3; ++part) {
        size_t na = strspn(pa, "0123456789"), nb = strspn(pb, "0123456789");
        int c = cmp_digits(pa, na, pb, nb);
        if (c) {
            return c;
        }
        pa += na;
        pb += nb;
        if (part < 2) {
            ++pa;
            ++pb;
        }
    }
    if (!*pa || !*pb) {
        return (*pa ? -1 : 0) + (*pb ? 1 : 0);
    }
    ++pa;
    ++pb;
    for (;;) {
        size_t na = strcspn(pa, "."), nb = strcspn(pb, ".");
        int da = all_digits(pa, na), db = all_digits(pb, nb);
        int c;
        if (da && db) {
            c = cmp_digits(pa, na, pb, nb);
        } else if (da != db) {
            c = da ? -1 : 1;
        } else {
            size_t m = na < nb ? na : nb;
            c = memcmp(pa, pb, m);
            c = c < 0 ? -1 : c > 0 ? 1 : (na < nb ? -1 : na > nb);
        }
        if (c) {
            return c;
        }
        pa += na;
        pb += nb;
        if (!*pa || !*pb) {
            return (*pa ? 1 : 0) - (*pb ? 1 : 0);
        }
        ++pa;
        ++pb;
    }
}

// Reads a VERSION file the way the game's lobby label does; "" for anything but one tag.
static void read_tag_file(const char *path, char out[TAG_MAX + 1]) {
    out[0] = '\0';
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) {
        return;
    }
    char buf[TAG_MAX + 2];
    ssize_t n = read(fd, buf, sizeof buf);
    close(fd);
    if (n <= 0 || (size_t)n > TAG_MAX + 1) {
        return;
    }
    size_t len = (size_t)n;
    if (buf[len - 1] == '\n') {
        --len;
    }
    if (len <= TAG_MAX && valid_tag(buf, len)) {
        memcpy(out, buf, len);
        out[len] = '\0';
    }
}

// ---------------------------------------------------------------------------------------------
// SHA-256 (FIPS 180-4)
// ---------------------------------------------------------------------------------------------

static const uint32_t K256[64] = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
};

typedef struct {
    uint32_t h[8];
    uint64_t bits;
    unsigned char block[64];
    size_t used;
} Sha256;

#define ROR(x, n) (((x) >> (n)) | ((x) << (32 - (n))))

static void sha256_block(Sha256 *s, const unsigned char *p) {
    uint32_t w[64];
    for (int i = 0; i < 16; ++i) {
        w[i] = (uint32_t)p[4 * i] << 24 | (uint32_t)p[4 * i + 1] << 16 |
               (uint32_t)p[4 * i + 2] << 8 | p[4 * i + 3];
    }
    for (int i = 16; i < 64; ++i) {
        uint32_t s0 = ROR(w[i - 15], 7) ^ ROR(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = ROR(w[i - 2], 17) ^ ROR(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a = s->h[0], b = s->h[1], c = s->h[2], d = s->h[3];
    uint32_t e = s->h[4], f = s->h[5], g = s->h[6], h = s->h[7];
    for (int i = 0; i < 64; ++i) {
        uint32_t t1 = h + (ROR(e, 6) ^ ROR(e, 11) ^ ROR(e, 25)) + ((e & f) ^ (~e & g)) + K256[i] + w[i];
        uint32_t t2 = (ROR(a, 2) ^ ROR(a, 13) ^ ROR(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
        h = g;
        g = f;
        f = e;
        e = d + t1;
        d = c;
        c = b;
        b = a;
        a = t1 + t2;
    }
    s->h[0] += a;
    s->h[1] += b;
    s->h[2] += c;
    s->h[3] += d;
    s->h[4] += e;
    s->h[5] += f;
    s->h[6] += g;
    s->h[7] += h;
}

static void sha256_init(Sha256 *s) {
    static const uint32_t iv[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                                   0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19};
    memcpy(s->h, iv, sizeof iv);
    s->bits = 0;
    s->used = 0;
}

static void sha256_update(Sha256 *s, const unsigned char *p, size_t n) {
    s->bits += (uint64_t)n * 8;
    while (n > 0) {
        size_t take = 64 - s->used < n ? 64 - s->used : n;
        memcpy(s->block + s->used, p, take);
        s->used += take;
        p += take;
        n -= take;
        if (s->used == 64) {
            sha256_block(s, s->block);
            s->used = 0;
        }
    }
}

static void sha256_hex(Sha256 *s, char out[65]) {
    uint64_t bits = s->bits;
    unsigned char pad = 0x80;
    sha256_update(s, &pad, 1);
    pad = 0;
    while (s->used != 56) {
        sha256_update(s, &pad, 1);
    }
    unsigned char len[8];
    for (int i = 0; i < 8; ++i) {
        len[i] = (unsigned char)(bits >> (56 - 8 * i));
    }
    sha256_update(s, len, 8);
    for (int i = 0; i < 8; ++i) {
        snprintf(out + 8 * i, 9, "%08x", s->h[i]);
    }
}

static int sha256_file(const char *path, char out[65]) {
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) {
        return -1;
    }
    Sha256 s;
    sha256_init(&s);
    unsigned char buf[65536];
    ssize_t n;
    while ((n = read(fd, buf, sizeof buf)) > 0) {
        sha256_update(&s, buf, (size_t)n);
    }
    close(fd);
    if (n < 0) {
        return -1;
    }
    sha256_hex(&s, out);
    return 0;
}

// ---------------------------------------------------------------------------------------------
// Files
// ---------------------------------------------------------------------------------------------

static int join(char *out, size_t cap, const char *a, const char *b) {
    int n = snprintf(out, cap, "%s/%s", a, b);
    return n < 0 || (size_t)n >= cap ? -1 : 0;
}

static int remove_entry(const char *path, const struct stat *st, int type, struct FTW *ftw) {
    (void)st;
    (void)type;
    (void)ftw;
    return remove(path) == 0 || errno == ENOENT ? 0 : -1;
}

static int remove_tree(const char *path) {
    struct stat st;
    if (lstat(path, &st) != 0) {
        return errno == ENOENT ? 0 : -1;
    }
    return nftw(path, remove_entry, 16, FTW_DEPTH | FTW_PHYS);
}

static void drop_work(void) {
    if (u.work[0]) {
        remove_tree(u.work);
        u.work[0] = '\0';
    }
}

// Reads at most cap - 1 bytes of a small file into buf, NUL-terminated. Returns its length.
static ssize_t read_small(const char *path, char *buf, size_t cap) {
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) {
        return -1;
    }
    size_t len = 0;
    ssize_t n;
    while (len + 1 < cap && (n = read(fd, buf + len, cap - 1 - len)) > 0) {
        len += (size_t)n;
    }
    char extra;
    int over = len + 1 >= cap && read(fd, &extra, 1) > 0;
    close(fd);
    if (over) {
        return -1;
    }
    buf[len] = '\0';
    return (ssize_t)len;
}

// ---------------------------------------------------------------------------------------------
// The install's own files
// ---------------------------------------------------------------------------------------------

#if !defined(__APPLE__)
static struct {
    char *list;
    size_t root_len;
    char first[256];
} manifest;

static int listed(const char *rel, int dir) {
    size_t n = strlen(rel);
    for (const char *line = manifest.list; *line; line += strlen(line) + 1) {
        if (dir ? strncmp(line, rel, n) == 0 && line[n] == '/' : strcmp(line, rel) == 0) {
            return 1;
        }
    }
    return 0;
}

static int check_entry(const char *path, const struct stat *st, int type, struct FTW *ftw) {
    (void)st;
    if (ftw->level == 0) {
        return 0;
    }
    const char *rel = path + manifest.root_len + 1;
    int dir = type == FTW_D || type == FTW_DP;
    if ((!dir && strcmp(rel, "SHA256SUMS.txt") == 0) || listed(rel, dir)) {
        return 0;
    }
    snprintf(manifest.first, sizeof manifest.first, "%s", rel);
    return 1;
}
#endif

// Whether the install holds exactly what its release shipped, so swapping it loses nothing the
// player put there. Linux bundles list every file in SHA256SUMS.txt; a macOS bundle is sealed
// by its code signature, which codesign checks.
static int install_unmodified(void) {
#if defined(__APPLE__)
    pid_t pid = fork();
    if (pid == 0) {
        int null = open("/dev/null", O_RDWR);
        dup2(null, 0);
        dup2(null, 1);
        dup2(null, 2);
        execl("/usr/bin/codesign", "codesign", "--verify", "--deep", "--strict", u.install, (char *)NULL);
        _exit(127);
    }
    int status;
    return pid > 0 && waitpid(pid, &status, 0) == pid && WIFEXITED(status) && WEXITSTATUS(status) == 0;
#else
    char path[PATH_MAX];
    if (join(path, sizeof path, u.install, "SHA256SUMS.txt") != 0) {
        return 0;
    }
    static char sums[1 << 20];
    ssize_t len = read_small(path, sums, sizeof sums);
    if (len <= 0) {
        return 0;
    }
    // Keep the names only, each NUL-terminated, the list ending in an empty name.
    char *write = sums;
    for (char *line = sums; *line;) {
        char *end = strchr(line, '\n');
        if (end) {
            *end = '\0';
        }
        char *name = strstr(line, "  ");
        if (name && name - line == 64) {
            size_t n = strlen(name + 2);
            memmove(write, name + 2, n + 1);
            write += n + 1;
        }
        line = end ? end + 1 : line + strlen(line);
    }
    *write = '\0';
    manifest.list = sums;
    manifest.root_len = strlen(u.install);
    manifest.first[0] = '\0';
    return nftw(u.install, check_entry, 16, FTW_PHYS) == 0;
#endif
}

// ---------------------------------------------------------------------------------------------
// Status and requests
// ---------------------------------------------------------------------------------------------

static void publish(void) {
    char line[256];
    int n = snprintf(line, sizeof line, "%llu %s %s %s %s %llu %llu %s\n", u.seq, u.state, u.kind,
                     u.installed[0] ? u.installed : "-", u.available[0] ? u.available : "-", u.done,
                     u.total, u.reason);
    char tmp[PATH_MAX], path[PATH_MAX];
    if (n < 0 || (size_t)n >= sizeof line || join(tmp, sizeof tmp, u.channel, ".status") != 0 ||
        join(path, sizeof path, u.channel, "status") != 0) {
        return;
    }
    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) {
        return;
    }
    int ok = write(fd, line, (size_t)n) == n;
    close(fd);
    if (ok) {
        rename(tmp, path);
    }
}

static void set_state(const char *state, const char *reason) {
    u.state = state;
    u.reason = reason;
    publish();
}

static void fail(const char *reason) {
    drop_work();
    u.phase = P_NONE;
    set_state("failed", reason);
}

typedef struct {
    unsigned long long seq;
    char verb[16];
    char tag[TAG_MAX + 1];
} Request;

// One line: "<seq> check", "<seq> update <tag>", "<seq> cancel" or "<seq> restart <tag>".
static int read_request(Request *r) {
    char path[PATH_MAX], buf[128];
    if (join(path, sizeof path, u.channel, "request") != 0) {
        return 0;
    }
    ssize_t len = read_small(path, buf, sizeof buf);
    if (len <= 0) {
        return 0;
    }
    if (buf[len - 1] == '\n') {
        buf[--len] = '\0';
    }
    char *p = buf;
    size_t digits = strspn(p, "0123456789");
    if (digits == 0 || digits > 18 || p[digits] != ' ') {
        return 0;
    }
    r->seq = strtoull(p, NULL, 10);
    p += digits + 1;
    size_t verb = strcspn(p, " ");
    if (verb == 0 || verb >= sizeof r->verb) {
        return 0;
    }
    memcpy(r->verb, p, verb);
    r->verb[verb] = '\0';
    p += verb;
    r->tag[0] = '\0';
    int takes_tag = strcmp(r->verb, "update") == 0 || strcmp(r->verb, "restart") == 0;
    if (takes_tag) {
        if (*p != ' ' || !valid_tag(p + 1, strlen(p + 1))) {
            return 0;
        }
        strcpy(r->tag, p + 1);
    } else if (*p || (strcmp(r->verb, "check") != 0 && strcmp(r->verb, "cancel") != 0)) {
        return 0;
    }
    return 1;
}

// ---------------------------------------------------------------------------------------------
// Child jobs: curl, tar and codesign run one at a time while the helper keeps polling
// ---------------------------------------------------------------------------------------------

static void start_job(Phase phase, char *const args[]) {
    int fds[2];
    if (pipe(fds) != 0) {
        fail("disk");
        return;
    }
    pid_t pid = fork();
    if (pid < 0) {
        close(fds[0]);
        close(fds[1]);
        fail("disk");
        return;
    }
    if (pid == 0) {
        int null = open("/dev/null", O_RDWR);
        dup2(null, 0);
        dup2(fds[1], 1);
        dup2(null, 2);
        execv(args[0], args);
        _exit(127);
    }
    close(fds[1]);
    fcntl(fds[0], F_SETFL, O_NONBLOCK);
    fcntl(fds[0], F_SETFD, FD_CLOEXEC);
    u.phase = phase;
    u.job = pid;
    u.job_fd = fds[0];
    u.out_len = 0;
}

static void drain_job(void) {
    if (u.job_fd < 0) {
        return;
    }
    char buf[4096];
    ssize_t n;
    while ((n = read(u.job_fd, buf, sizeof buf)) > 0) {
        size_t room = sizeof u.out - 1 - u.out_len;
        size_t take = (size_t)n < room ? (size_t)n : room;
        memcpy(u.out + u.out_len, buf, take);
        u.out_len += take;
    }
    u.out[u.out_len] = '\0';
}

static void stop_job(void) {
    if (u.job > 0) {
        kill(u.job, SIGTERM);
        waitpid(u.job, NULL, 0);
    }
    if (u.job_fd >= 0) {
        close(u.job_fd);
    }
    u.job = -1;
    u.job_fd = -1;
    u.phase = P_NONE;
}

static const char *curl_reason(int code) {
    switch (code) {
    case 5:
    case 6:
    case 7:
    case 28:
    case 35:
    case 56:
        return "offline";
    case 22:
        return "http";
    case 63:
        return "reply";
    case 127:
        return "tool";
    default:
        return "network";
    }
}

static char url[PATH_MAX];

static void curl_job(Phase phase, const char *mode, const char *output, const char *target) {
    char *args[24];
    int n = 0;
    args[n++] = CURL;
    args[n++] = "-q";
    args[n++] = "--proto";
    args[n++] = PROTO;
    args[n++] = "--proto-redir";
    args[n++] = PROTO;
    args[n++] = "--tlsv1.2";
    args[n++] = "-fsS";
    args[n++] = "--connect-timeout";
    args[n++] = "15";
    if (strcmp(mode, "redirect") == 0) {
        args[n++] = "--max-time";
        args[n++] = "30";
        args[n++] = "-o";
        args[n++] = "/dev/null";
        args[n++] = "-w";
        args[n++] = "%{redirect_url}";
    } else if (strcmp(mode, "head") == 0) {
        args[n++] = "--max-time";
        args[n++] = "30";
        args[n++] = "-IL";
    } else {
        args[n++] = "-L";
        args[n++] = "--speed-limit";
        args[n++] = "1024";
        args[n++] = "--speed-time";
        args[n++] = "60";
        args[n++] = "--max-filesize";
        args[n++] = strcmp(mode, "small") == 0 ? "1048576" : "4294967296";
        args[n++] = "-o";
        args[n++] = (char *)output;
    }
    args[n++] = (char *)target;
    args[n] = NULL;
    start_job(phase, args);
}

static void release_url(const char *tag, const char *file) {
    snprintf(url, sizeof url, "%s/download/%s/%s", releases(), tag, file);
}

static void start_resolve(Phase phase) {
    snprintf(url, sizeof url, "%s/latest", releases());
    curl_job(phase, "redirect", NULL, url);
}

// The tag GitHub's /releases/latest redirect names, or "" when the reply is anything else.
static void resolved_tag(char out[TAG_MAX + 1]) {
    out[0] = '\0';
    char prefix[PATH_MAX];
    snprintf(prefix, sizeof prefix, "%s/tag/", releases());
    size_t n = strlen(prefix);
    if (strncmp(u.out, prefix, n) == 0 && valid_tag(u.out + n, strlen(u.out + n))) {
        strcpy(out, u.out + n);
    }
}

static void sums_entry(const char *path) {
    u.want[0] = '\0';
    static char sums[1 << 20];
    if (read_small(path, sums, sizeof sums) <= 0) {
        return;
    }
    for (char *line = strtok(sums, "\n"); line; line = strtok(NULL, "\n")) {
        size_t hex = strspn(line, "0123456789abcdef");
        const char *name = line + hex;
        if (hex != 64 || (strncmp(name, "  ", 2) != 0 && strncmp(name, " *", 2) != 0)) {
            continue;
        }
        if (strcmp(name + 2, ASSET) == 0) {
            memcpy(u.want, line, 64);
            u.want[64] = '\0';
            return;
        }
    }
}

static unsigned long long last_length(void) {
    unsigned long long length = 0;
    for (char *line = u.out; *line;) {
        char *end = strchr(line, '\n');
        if (strncasecmp(line, "content-length:", 15) == 0) {
            length = strtoull(line + 15, NULL, 10);
        }
        line = end ? end + 1 : line + strlen(line);
    }
    return length;
}

static void work_path(char *out, size_t cap, const char *rel) {
    if (join(out, cap, u.work, rel) != 0) {
        out[0] = '\0';
    }
}

static void finish_resolve_for_update(void) {
    char latest[TAG_MAX + 1];
    resolved_tag(latest);
    if (!latest[0]) {
        fail("reply");
        return;
    }
    if (strcmp(latest, u.approved) != 0) {
        u.phase = P_NONE;
        strcpy(u.available, latest);
        if (u.installed[0] && tag_cmp(latest, u.installed) <= 0) {
            set_state("current", "changed");
        } else {
            set_state("available", "changed");
        }
        return;
    }
    if (tag_cmp(latest, u.installed) <= 0) {
        u.phase = P_NONE;
        set_state("current", "-");
        return;
    }
    strcpy(u.target, latest);
    char pattern[PATH_MAX];
    if (join(pattern, sizeof pattern, u.parent, ".ramshoot-update.XXXXXX") != 0 || !mkdtemp(pattern)) {
        fail("disk");
        return;
    }
    strcpy(u.work, pattern);
    char sums[PATH_MAX];
    work_path(sums, sizeof sums, "SHA256SUMS.txt");
    release_url(u.target, "SHA256SUMS.txt");
    curl_job(P_SUMS, "small", sums, url);
}

static void staged_tree(char *out, size_t cap) { work_path(out, cap, "x/" TREE); }

// The extracted release must be the tag that was verified, laid out as the launcher expects.
static int staged_layout_ok(void) {
    char tree[PATH_MAX], launcher[PATH_MAX], version[PATH_MAX], tag[TAG_MAX + 1];
    staged_tree(tree, sizeof tree);
    struct stat st;
    if (lstat(tree, &st) != 0 || !S_ISDIR(st.st_mode) || join(launcher, sizeof launcher, tree, LAUNCHER_REL) ||
        join(version, sizeof version, tree, VERSION_REL)) {
        return 0;
    }
    if (lstat(launcher, &st) != 0 || !S_ISREG(st.st_mode) || !(st.st_mode & S_IXUSR)) {
        return 0;
    }
    read_tag_file(version, tag);
    return strcmp(tag, u.target) == 0;
}

static void become_ready(void) {
    u.phase = P_NONE;
    strcpy(u.available, u.target);
    u.done = u.total;
    set_state("ready", "-");
}

static void after_extract(void) {
    char asset[PATH_MAX];
    work_path(asset, sizeof asset, ASSET);
    unlink(asset);
    if (!staged_layout_ok()) {
        fail("layout");
        return;
    }
#if defined(__APPLE__)
    char *args[] = {"/usr/bin/codesign", "--verify", "--deep", "--strict", u.install, NULL};
    start_job(P_SEALED, args);
#else
    if (!install_unmodified()) {
        fail("modified");
        return;
    }
    become_ready();
#endif
}

static void job_finished(int code) {
    Phase phase = u.phase;
    if (u.job_fd >= 0) {
        close(u.job_fd);
    }
    u.job = -1;
    u.job_fd = -1;
    u.phase = P_NONE;
    switch (phase) {
    case P_CHECK: {
        if (code != 0) {
            set_state("failed", curl_reason(code));
            return;
        }
        char latest[TAG_MAX + 1];
        resolved_tag(latest);
        if (!latest[0]) {
            set_state("failed", "reply");
            return;
        }
        strcpy(u.available, latest);
        if (!u.installed[0] || tag_cmp(latest, u.installed) > 0) {
            set_state("available", "-");
        } else {
            set_state("current", tag_cmp(latest, u.installed) < 0 ? "ahead" : "-");
        }
        return;
    }
    case P_RESOLVE:
        if (code != 0) {
            fail(curl_reason(code));
        } else {
            finish_resolve_for_update();
        }
        return;
    case P_SUMS: {
        if (code != 0) {
            fail(curl_reason(code));
            return;
        }
        char sums[PATH_MAX];
        work_path(sums, sizeof sums, "SHA256SUMS.txt");
        sums_entry(sums);
        if (!u.want[0]) {
            fail("no-asset");
            return;
        }
        release_url(u.target, ASSET);
        curl_job(P_SIZE, "head", NULL, url);
        return;
    }
    case P_SIZE: {
        u.total = code == 0 ? last_length() : 0;
        publish();
        char asset[PATH_MAX];
        work_path(asset, sizeof asset, ASSET);
        release_url(u.target, ASSET);
        curl_job(P_ASSET, "file", asset, url);
        return;
    }
    case P_ASSET: {
        if (code != 0) {
            fail(curl_reason(code));
            return;
        }
        char asset[PATH_MAX], got[65], x[PATH_MAX];
        work_path(asset, sizeof asset, ASSET);
        struct stat st;
        if (stat(asset, &st) == 0) {
            u.done = (unsigned long long)st.st_size;
            if (!u.total) {
                u.total = u.done;
            }
        }
        set_state("verifying", "-");
        if (sha256_file(asset, got) != 0 || strcmp(got, u.want) != 0 || injected("checksum")) {
            fail("checksum");
            return;
        }
        work_path(x, sizeof x, "x");
        if (mkdir(x, 0700) != 0) {
            fail("disk");
            return;
        }
        char *tar = access("/usr/bin/tar", X_OK) == 0 ? "/usr/bin/tar" : "/bin/tar";
        char *args[] = {tar, "-xzf", asset, "-C", x, "--no-same-owner", NULL};
        start_job(P_EXTRACT, args);
        return;
    }
    case P_EXTRACT:
        if (code != 0) {
            fail("extract");
        } else {
            after_extract();
        }
        return;
    case P_SEALED:
        if (code != 0) {
            fail("modified");
        } else {
            become_ready();
        }
        return;
    case P_NONE:
        return;
    }
}

static void poll_job(void) {
    if (u.job <= 0) {
        return;
    }
    drain_job();
    if (u.phase == P_ASSET && u.work[0]) {
        char asset[PATH_MAX];
        struct stat st;
        work_path(asset, sizeof asset, ASSET);
        if (stat(asset, &st) == 0 && (unsigned long long)st.st_size != u.done) {
            u.done = (unsigned long long)st.st_size;
            publish();
        }
    }
    int status;
    pid_t done = waitpid(u.job, &status, WNOHANG);
    if (done == u.job) {
        drain_job();
        job_finished(WIFEXITED(status) ? WEXITSTATUS(status) : 128);
    }
}

// ---------------------------------------------------------------------------------------------
// Requests from the game
// ---------------------------------------------------------------------------------------------

static int busy(void) {
    return strcmp(u.state, "downloading") == 0 || strcmp(u.state, "verifying") == 0;
}

static void handle(const Request *r) {
    u.seq = r->seq;
    if (strcmp(r->verb, "check") == 0) {
        if (busy() || strcmp(u.state, "ready") == 0) {
            publish();
            return;
        }
        stop_job();
        u.done = u.total = 0;
        start_resolve(P_CHECK);
        set_state("checking", "-");
    } else if (strcmp(r->verb, "update") == 0) {
        if (strcmp(u.kind, "managed") != 0) {
            set_state("failed", u.kind);
            return;
        }
        if (busy() || (strcmp(u.state, "ready") == 0 && strcmp(u.available, r->tag) == 0)) {
            publish();
            return;
        }
        stop_job();
        drop_work();
        strcpy(u.approved, r->tag);
        strcpy(u.available, r->tag);
        u.done = u.total = 0;
        start_resolve(P_RESOLVE);
        set_state("downloading", "-");
    } else if (strcmp(r->verb, "cancel") == 0) {
        if (busy() || strcmp(u.state, "ready") == 0) {
            stop_job();
            drop_work();
            u.done = u.total = 0;
            set_state(u.available[0] ? "available" : "idle", "-");
        } else {
            publish();
        }
    } else if (strcmp(r->verb, "restart") == 0) {
        u.armed = strcmp(u.state, "ready") == 0 && strcmp(u.available, r->tag) == 0;
        publish();
    }
}

// ---------------------------------------------------------------------------------------------
// After the game exits
// ---------------------------------------------------------------------------------------------

static unsigned long long process_start(pid_t pid, int *zombie) {
    *zombie = 0;
#if defined(__APPLE__)
    struct kinfo_proc info;
    size_t size = sizeof info;
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, pid};
    if (sysctl(mib, 4, &info, &size, NULL, 0) != 0 || size == 0) {
        return 0;
    }
    *zombie = info.kp_proc.p_stat == SZOMB;
    return (unsigned long long)info.kp_proc.p_starttime.tv_sec * 1000000ull +
           (unsigned long long)info.kp_proc.p_starttime.tv_usec;
#else
    char path[64], buf[1024];
    snprintf(path, sizeof path, "/proc/%d/stat", (int)pid);
    ssize_t len = read_small(path, buf, sizeof buf);
    char *close_paren = len > 0 ? strrchr(buf, ')') : NULL;
    if (!close_paren) {
        return 0;
    }
    char state = close_paren[2];
    *zombie = state == 'Z' || state == 'X';
    char *p = close_paren + 2;
    for (int field = 3; field < 22 && p; ++field) {
        p = strchr(p, ' ');
        if (p) {
            ++p;
        }
    }
    return p ? strtoull(p, NULL, 10) : 0;
#endif
}

static int game_running(void) {
    int zombie;
    unsigned long long start = process_start(u.game, &zombie);
    return start != 0 && start == u.game_start && !zombie;
}

static void say(const char *what, const char *detail) {
    fprintf(stderr, "ramshoot-update: %s%s%s\n", what, detail ? " " : "", detail ? detail : "");
}

static void relaunch(void) {
    char launcher[PATH_MAX];
    if (join(launcher, sizeof launcher, u.install, LAUNCHER_REL) != 0) {
        _exit(1);
    }
    char **args = calloc((size_t)u.argc + 1, sizeof *args);
    if (!args) {
        _exit(1);
    }
    int n = 0;
    args[n++] = launcher;
    for (int i = 1; i < u.argc; ++i) {
        args[n++] = u.argv[i];
    }
    args[n] = NULL;
    execv(launcher, args);
    say("could not restart Ramshoot:", strerror(errno));
    _exit(1);
}

static void swap_and_restart(void) {
    remove_tree(u.channel);
    char tree[PATH_MAX], old[PATH_MAX];
    staged_tree(tree, sizeof tree);
    work_path(old, sizeof old, "old");
    if (!staged_layout_ok() || !install_unmodified()) {
        say("kept", u.installed);
        drop_work();
        relaunch();
    }
    if (rename(u.install, old) != 0) {
        say("kept", u.installed);
        drop_work();
        relaunch();
    }
    if (injected("swap") || rename(tree, u.install) != 0) {
        if (rename(old, u.install) != 0) {
            say("the update stopped halfway; your previous install is at", old);
            _exit(1);
        }
        say("kept", u.installed);
        drop_work();
        relaunch();
    }
    drop_work();
#if defined(__APPLE__)
    utimes(u.install, NULL);
    pid_t pid = fork();
    if (pid == 0) {
        int null = open("/dev/null", O_RDWR);
        dup2(null, 1);
        dup2(null, 2);
        execl("/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/"
              "Support/lsregister",
              "lsregister", "-f", u.install, (char *)NULL);
        _exit(127);
    }
    if (pid > 0) {
        waitpid(pid, NULL, 0);
    }
#endif
    say("updated to", u.target);
    relaunch();
}

static void helper(void) {
    signal(SIGPIPE, SIG_IGN);
    publish();
    for (;;) {
        if (!game_running()) {
            if (u.armed && strcmp(u.state, "ready") == 0) {
                swap_and_restart();
            }
            stop_job();
            drop_work();
            remove_tree(u.channel);
            _exit(0);
        }
        poll_job();
        Request r;
        if (read_request(&r) && r.seq > u.seq) {
            handle(&r);
        }
        struct pollfd pfd = {.fd = u.job_fd, .events = POLLIN};
        poll(&pfd, u.job_fd >= 0 ? 1 : 0, 200);
    }
}

// ---------------------------------------------------------------------------------------------
// Start
// ---------------------------------------------------------------------------------------------

static const char *classify(void) {
    char version[PATH_MAX];
    if (join(version, sizeof version, u.install, VERSION_REL) != 0) {
        return "dev";
    }
    read_tag_file(version, u.installed);
    if (!u.installed[0]) {
        return "dev";
    }
    const char *home = getenv("HOME");
    char expected[PATH_MAX], resolved[PATH_MAX];
    int managed = 0;
#if defined(__APPLE__)
    if (realpath("/Applications/Ramshoot.app", resolved) && strcmp(resolved, u.install) == 0) {
        managed = 1;
    }
    if (home && *home == '/' && snprintf(expected, sizeof expected, "%s/Applications/Ramshoot.app", home) < (int)sizeof expected &&
        realpath(expected, resolved) && strcmp(resolved, u.install) == 0) {
        managed = 1;
    }
#else
    const char *data = getenv("XDG_DATA_HOME");
    int n = data && *data ? snprintf(expected, sizeof expected, "%s/ramshoot", data)
            : home && *home ? snprintf(expected, sizeof expected, "%s/.local/share/ramshoot", home)
                            : -1;
    if (n > 0 && (size_t)n < sizeof expected && realpath(expected, resolved) && strcmp(resolved, u.install) == 0) {
        managed = 1;
    }
#endif
    if (!managed) {
        return "portable";
    }
    struct stat install_st, parent_st;
    if (access(u.parent, W_OK) != 0 || access(u.install, W_OK) != 0 || lstat(u.install, &install_st) != 0 ||
        stat(u.parent, &parent_st) != 0 || install_st.st_dev != parent_st.st_dev) {
        return "protected";
    }
    return "managed";
}

int ramshoot_update_start(const char *install, int argc, char **argv, char token[RAMSHOOT_UPDATE_TOKEN_LEN + 1]) {
    for (int i = 1; i < argc; ++i) {
        if (strcmp(argv[i], "--help") == 0 || strcmp(argv[i], "--headless") == 0 ||
            strncmp(argv[i], "--capture", 9) == 0 || strcmp(argv[i], "--update-channel") == 0) {
            return 0;
        }
    }
    memset(&u, 0, sizeof u);
    if (!realpath(install, u.install)) {
        return 0;
    }
    snprintf(u.parent, sizeof u.parent, "%s", u.install);
    char *slash = strrchr(u.parent, '/');
    if (!slash || slash == u.parent) {
        return 0;
    }
    *slash = '\0';

    unsigned char random[RAMSHOOT_UPDATE_TOKEN_LEN / 2];
    if (getentropy(random, sizeof random) != 0) {
        return 0;
    }
    for (size_t i = 0; i < sizeof random; ++i) {
        snprintf(token + 2 * i, 3, "%02x", random[i]);
    }
    if (snprintf(u.channel, sizeof u.channel, "/tmp/ramshoot-update-%s", token) >= (int)sizeof u.channel ||
        mkdir(u.channel, 0700) != 0) {
        return 0;
    }

    u.kind = classify();
    u.state = "idle";
    u.reason = "-";
    u.argc = argc;
    u.argv = argv;
    u.job = -1;
    u.job_fd = -1;
    u.game = getpid();
    int zombie;
    u.game_start = process_start(u.game, &zombie);
    if (!u.game_start) {
        remove_tree(u.channel);
        return 0;
    }
    publish();

    // Two forks leave the helper outside the game's process tree, so the launcher never waits on
    // it and stop signals to the game's process group never reach it.
    pid_t first = fork();
    if (first < 0) {
        remove_tree(u.channel);
        return 0;
    }
    if (first == 0) {
        setsid();
        pid_t second = fork();
        if (second != 0) {
            _exit(0);
        }
        int null = open("/dev/null", O_RDONLY);
        if (null >= 0) {
            dup2(null, 0);
            close(null);
        }
        helper();
    }
    waitpid(first, NULL, 0);
    return 1;
}
