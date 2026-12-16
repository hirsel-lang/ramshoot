#!/usr/bin/env bash
# Laws for the launcher's built-in updater on Linux, against local release fixtures. Nothing
# here reaches GitHub: the test build reads its releases from a loopback server.
#
#   bash deploy/test-client-update.sh
#
# Each case installs a fixture release where the installer would put it, launches it through
# the real launcher shim, and drives the update channel from a stand-in game. The stand-in
# replaces libexec/hirsel, so it runs as the launched process, as the game does.
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# Where bubblewrap works, rerun over a read-only host with private /tmp, HOME, PIDs and loopback,
# so channel counts see only this run. The checkout is bound last so one under /tmp stays visible.
isolation=(--ro-bind / / --dev /dev --proc /proc --tmpfs /tmp --ro-bind "$root" "$root"
    --unshare-pid --unshare-net --die-with-parent --setenv TMPDIR /tmp --setenv HOME /tmp
    --setenv RAMSHOOT_TEST_ISOLATED 1)
if [[ -z ${RAMSHOOT_TEST_ISOLATED-} ]] && command -v bwrap >/dev/null 2>&1 &&
    bwrap "${isolation[@]}" -- true 2>/dev/null; then
    exec bwrap "${isolation[@]}" -- bash "$root/deploy/test-client-update.sh" "$@"
fi
printf 'isolation: %s\n' "$([[ -n ${RAMSHOOT_TEST_ISOLATED-} ]] && echo bwrap || echo none)"
work=$(mktemp -d)
server_pid=
cleanup() {
    if [[ -n $server_pid ]]; then
        kill "$server_pid" 2>/dev/null || true
        wait "$server_pid" 2>/dev/null || true
    fi
    chmod -R u+w "$work" 2>/dev/null || true
    rm -rf -- "$work"
}
trap cleanup EXIT
failures=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; failures=$((failures + 1)); }
check() { if eval "$2"; then pass "$1"; else fail "$1"; fi; }

mkdir -p "$work/bin" "$work/scripts" "$work/releases"
cc -O2 -Wall -Wextra -Werror -DRAMSHOOT_UPDATE_TESTING \
    "$root/deploy/linux-client.c" "$root/deploy/client-update.c" -o "$work/bin/ramshoot-client"

# settle PIDFILE -- PROGRAM ARGS...: runs PROGRAM as a child subreaper and exits once every
# descendant has exited. Helpers double-fork away from the game and exec into the games they
# restart, so a /proc scan can miss both sides of a handoff; orphans reparent here instead. After
# 30 s it names what is left, kills only its own children and exits 1.
cat > "$work/scripts/settle.c" <<'C'
#define _GNU_SOURCE
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static int own_child(pid_t pid, char comm[64]) {
    char path[64], line[256];
    snprintf(path, sizeof path, "/proc/%d/comm", (int)pid);
    FILE *f = fopen(path, "r");
    comm[0] = '\0';
    if (f) {
        if (fgets(comm, 64, f)) {
            comm[strcspn(comm, "\n")] = '\0';
        }
        fclose(f);
    }
    snprintf(path, sizeof path, "/proc/%d/status", (int)pid);
    f = fopen(path, "r");
    int ppid = -1;
    long uid = -1;
    while (f && fgets(line, sizeof line, f)) {
        sscanf(line, "PPid: %d", &ppid);
        sscanf(line, "Uid: %ld", &uid);
    }
    if (f) {
        fclose(f);
    }
    return comm[0] && ppid == getpid() && uid == (long)getuid();
}

static int stop_children(void) {
    char path[64];
    snprintf(path, sizeof path, "/proc/self/task/%d/children", (int)getpid());
    FILE *f = fopen(path, "r");
    if (!f) {
        perror("settle: list children");
        return 0;
    }
    int pid, found = 0;
    while (fscanf(f, "%d", &pid) == 1) {
        char comm[64];
        if (own_child(pid, comm)) {
            fprintf(stderr, "settle: still running %d %s\n", pid, comm);
            kill(pid, SIGKILL);
            found = 1;
        }
    }
    fclose(f);
    return found;
}

// Collects every exited child; true once none is left.
static int reap(void) {
    pid_t done;
    while ((done = waitpid(-1, NULL, WNOHANG)) > 0) {
    }
    return done < 0 && errno == ECHILD;
}

int main(int argc, char **argv) {
    if (argc < 4 || strcmp(argv[2], "--") != 0) {
        fprintf(stderr, "usage: settle PIDFILE -- PROGRAM ARGS...\n");
        return 2;
    }
    sigset_t chld;
    sigemptyset(&chld);
    sigaddset(&chld, SIGCHLD);
    sigprocmask(SIG_BLOCK, &chld, NULL);
    if (prctl(PR_SET_CHILD_SUBREAPER, 1) != 0) {
        perror("settle: become subreaper");
        return 2;
    }
    pid_t child = fork();
    if (child < 0) {
        perror("settle: fork");
        return 2;
    }
    if (child == 0) {
        sigprocmask(SIG_UNBLOCK, &chld, NULL);
        execv(argv[3], argv + 3);
        perror("settle: exec");
        _exit(127);
    }
    if (strcmp(argv[1], "-") != 0) {
        char tmp[4096];
        snprintf(tmp, sizeof tmp, "%s.tmp", argv[1]);
        FILE *f = fopen(tmp, "w");
        if (!f || fprintf(f, "%d\n", (int)child) < 0 || fclose(f) != 0 || rename(tmp, argv[1]) != 0) {
            perror("settle: pidfile");
        }
    }
    struct timespec now, end;
    clock_gettime(CLOCK_MONOTONIC, &end);
    end.tv_sec += 30;
    while (!reap()) {
        clock_gettime(CLOCK_MONOTONIC, &now);
        long long left = (end.tv_sec - now.tv_sec) * 1000000000LL + (end.tv_nsec - now.tv_nsec);
        if (left <= 0) {
            break;
        }
        struct timespec wait = {left / 1000000000LL, left % 1000000000LL};
        sigtimedwait(&chld, NULL, &wait);
    }
    if (reap()) {
        return 0;
    }
    fprintf(stderr, "settle: fixture processes still running after 30 s\n");
    for (int round = 0; round < 50 && stop_children(); ++round) {
        struct timespec pause = {0, 100000000};
        sigtimedwait(&chld, NULL, &pause);
        if (reap()) {
            break;
        }
    }
    return 1;
}
C
cc -O2 -Wall -Wextra -Werror "$work/scripts/settle.c" -o "$work/bin/settle"

# --- the stand-in game ---------------------------------------------------------------------
# Called as: hirsel launcher run <image> -- <game args>. It logs its version and arguments, then
# follows plans/<version>.plan, one command per line.
cat > "$work/scripts/game.sh" <<'SH'
#!/bin/sh
shift 4
version=$(cat VERSION 2>/dev/null || echo none)
printf '%s|%s\n' "$version" "$*" >> "$RAMSHOOT_TEST_LOG"
channel=
previous=
for arg in "$@"; do
    [ "$previous" = --update-channel ] && channel=/tmp/ramshoot-update-$arg
    previous=$arg
done
note() { printf '%s|%s\n' "$version" "$*" >> "$RAMSHOOT_TEST_LOG"; }
seq=0
# Like the game, say hello as soon as the channel opens and log the first status it gets.
if [ -n "$channel" ]; then
    seq=1
    printf '1 hello\n' > "$channel/.request"
    mv "$channel/.request" "$channel/request"
    tries=0
    while :; do
        status=$(cat "$channel/status" 2>/dev/null || true)
        [ "${status%% *}" = 1 ] && break
        tries=$((tries + 1))
        if [ $tries -gt 30 ]; then
            status=none
            break
        fi
        sleep 0.1
    done
    note "hello $status"
fi
plan="$RAMSHOOT_TEST_PLANS/$version.plan"
[ -f "$plan" ] || exit 0
# A plan runs once: a restarted copy of the same version only logs its arguments.
mv "$plan" "$plan.used"
plan="$plan.used"
trap 'note term; exit 0' TERM
while IFS= read -r line; do
    set -- $line
    case $1 in
        send)
            shift
            seq=$((seq + 1))
            printf '%s %s\n' "$seq" "$*" > "$channel/.request"
            mv "$channel/.request" "$channel/request"
            ;;
        await)
            tries=0
            while :; do
                status=$(cat "$channel/status" 2>/dev/null || true)
                set -- $line
                got_seq=${status%% *}
                rest=${status#* }
                got_state=${rest%% *}
                [ "$got_seq" = "$seq" ] && [ "$got_state" = "$2" ] && break
                tries=$((tries + 1))
                if [ $tries -gt 300 ]; then
                    note "timeout waiting for $2: $status"
                    exit 3
                fi
                sleep 0.1
            done
            note "status $status"
            ;;
        touch) mkdir -p "$(dirname "$2")"; : > "$2" ;;
        sh) eval "${line#sh }" ;;
        hold) while :; do sleep 0.1; done ;;
        exit) exit "$2" ;;
    esac
done < "$plan"
SH
chmod +x "$work/scripts/game.sh"
# A release whose game fails before it opens the update channel.
printf '#!/bin/sh\nprintf "broken|ran\\n" >> "$RAMSHOOT_TEST_LOG"\nexit 1\n' > "$work/scripts/broken.sh"
chmod +x "$work/scripts/broken.sh"

# --- the release server --------------------------------------------------------------------
cat > "$work/scripts/serve.py" <<'PY'
import http.server, os, sys, time
root = sys.argv[1]
class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass
    def reply(self, body):
        path = self.path
        if path == "/releases/latest":
            with open(os.path.join(root, "latest")) as f:
                tag = f.read().strip()
            self.send_response(302)
            self.send_header("Location", "http://%s/releases/tag/%s" % (self.headers["Host"], tag))
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        prefix = "/releases/download/"
        file = os.path.join(root, path[len(prefix):]) if path.startswith(prefix) else None
        if not file or ".." in path or not os.path.isfile(file):
            self.send_error(404)
            return
        data = open(file, "rb").read()
        self.send_response(200)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if not body:
            return
        slow = os.path.exists(os.path.join(root, "slow"))
        try:
            for i in range(0, len(data), 4096):
                self.wfile.write(data[i:i + 4096])
                if slow:
                    time.sleep(0.05)
        except (BrokenPipeError, ConnectionResetError):
            pass
    def do_GET(self):
        self.reply(True)
    def do_HEAD(self):
        self.reply(False)
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
with open(os.path.join(root, "port.tmp"), "w") as f:
    f.write(str(server.server_address[1]))
os.rename(os.path.join(root, "port.tmp"), os.path.join(root, "port"))
server.serve_forever()
PY
python3 -I "$work/scripts/serve.py" "$work/releases" &
server_pid=$!
for _ in $(seq 100); do [[ -f $work/releases/port ]] && break; sleep 0.05; done
export RAMSHOOT_UPDATE_TEST_RELEASES="http://127.0.0.1:$(cat "$work/releases/port")/releases"

# make_release TAG [VERSION-INSIDE [GAME]]: a bundle laid out as the release workflow packs it.
make_release() {
    local tag=$1 inside=${2:-$1} game=${3:-game.sh} stage="$work/stage/$1/ramshoot-linux-x86_64"
    rm -rf "$work/stage/$tag"
    mkdir -p "$stage/libexec" "$stage/assets/brand" "$work/releases/$tag"
    cp "$work/bin/ramshoot-client" "$stage/ramshoot-client"
    cp "$work/scripts/$game" "$stage/libexec/hirsel"
    printf 'image %s\n' "$tag" > "$stage/libexec/ramshoot-game"
    head -c 300000 /dev/urandom > "$stage/assets/music.rsopus"
    printf 'icon\n' > "$stage/assets/brand/app-icon-256.png"
    printf '%s\n' "$inside" > "$stage/VERSION"
    printf 'Run ./play-ramshoot.sh\n' > "$stage/RUN.txt"
    (cd "$stage" && find . -type f ! -name SHA256SUMS.txt | LC_ALL=C sort | sed 's|^\./||' |
        while IFS= read -r file; do sha256sum "$file"; done > SHA256SUMS.txt)
    tar -czf "$work/releases/$tag/ramshoot-linux-x86_64.tar.gz" -C "$work/stage/$tag" ramshoot-linux-x86_64
    (cd "$work/releases/$tag" && sha256sum ramshoot-linux-x86_64.tar.gz > SHA256SUMS.txt)
}

# install_release TAG [DEST]: what install.sh leaves behind.
install_release() {
    local dest=${2:-$HOME/.local/share/ramshoot}
    rm -rf "$dest"
    mkdir -p "$(dirname "$dest")"
    cp -a "$work/stage/$1/ramshoot-linux-x86_64" "$dest"
}

tree_digest() { (cd "$1" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum); }

# run_case NAME: fresh HOME, plans in $plans, then launch and wait until every process exits.
new_case() {
    export HOME="$work/case/$1/home"
    unset XDG_DATA_HOME
    plans="$work/case/$1/plans"
    export RAMSHOOT_TEST_PLANS=$plans RAMSHOOT_TEST_LOG="$work/case/$1/log"
    mkdir -p "$HOME/.config/ramshoot" "$plans"
    printf 'name=Fixture\n' > "$HOME/.config/ramshoot/settings"
    : > "$RAMSHOOT_TEST_LOG"
    printf 'v0.7.0\n' > "$work/releases/latest"
    rm -f "$work/releases/slow"
}

# launch ARGS...: runs the installed launcher and returns once it and everything it started,
# restarted games and their helpers included, have exited.
launch() {
    local install=${INSTALL:-$HOME/.local/share/ramshoot}
    (cd / && exec "$work/bin/settle" - -- "$install/ramshoot-client" "$@")
}

log_has() { grep -qxF -- "$1" "$RAMSHOOT_TEST_LOG"; }
leftovers() { find "$(dirname "${INSTALL:-$HOME/.local/share/ramshoot}")" -maxdepth 1 -name '.ramshoot-update.*' | wc -l; }
channels_before=$(find /tmp -maxdepth 1 -name 'ramshoot-update-*' 2>/dev/null | wc -l)

make_release v0.6.0
make_release v0.7.0
make_release v0.8.0
make_release v0.7.1 v0.6.5
make_release v0.9.0 v0.9.0 broken.sh

# --- 1. check, update and restart ----------------------------------------------------------
new_case restart
install_release v0.6.0
cat > "$plans/v0.6.0.plan" <<'EOF'
send check
await available
send update v0.7.0
await ready
send restart v0.7.0
await ready
exit 0
EOF
launch --solo --bots 3 'two words'
check 'check reports the newer release for a managed install' \
    'log_has "v0.6.0|status 2 available managed v0.6.0 v0.7.0 0 0 -"'
check 'the verified download is staged and ready' \
    "grep -q '^v0.6.0|status 3 ready managed v0.6.0 v0.7.0 [1-9][0-9]* [1-9][0-9]* -$' \"\$RAMSHOOT_TEST_LOG\""
check 'restart runs the new release with the original arguments' \
    "grep -q '^v0.7.0|--solo --bots 3 two words --update-channel [0-9a-f]\{32\}$' \"\$RAMSHOOT_TEST_LOG\""
check 'the install now holds the new release exactly' \
    '[[ $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.7.0 ]] &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.7.0/ramshoot-linux-x86_64") ]]'
check 'settings outside the install are untouched and no staging is left' \
    '[[ $(cat "$HOME/.config/ramshoot/settings") == name=Fixture ]] && [[ $(leftovers) == 0 ]]'

# --- 2. nothing newer ----------------------------------------------------------------------
new_case current
install_release v0.7.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
cat > "$plans/v0.7.0.plan" <<'EOF'
send check
await current
send update v0.7.0
await current
exit 0
EOF
launch
check 'the latest release installed reports current and downloads nothing' \
    'log_has "v0.7.0|status 2 current managed v0.7.0 v0.7.0 0 0 -" &&
     log_has "v0.7.0|status 3 current managed v0.7.0 v0.7.0 0 0 -" &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]]'

new_case downgrade
install_release v0.8.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
cat > "$plans/v0.8.0.plan" <<'EOF'
send check
await current
send update v0.7.0
await current
send restart v0.7.0
await current
exit 0
EOF
launch
check 'an older latest release is never installed' \
    'log_has "v0.8.0|status 2 current managed v0.8.0 v0.7.0 0 0 ahead" &&
     log_has "v0.8.0|status 3 current managed v0.8.0 v0.7.0 0 0 -" &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] &&
     [[ $(grep -c "^v0.8.0|--update-channel" "$RAMSHOOT_TEST_LOG") == 1 ]]'

# Semantic version precedence, from the SemVer 2.0.0 rules.
new_case precedence
ordered=0
for pair in 'v0.6.0-alpha v0.6.0' 'v0.6.0-alpha.2 v0.6.0-alpha.10' 'v0.9.9 v0.10.0' \
            'v0.6.0-alpha v0.6.0-alpha.1' 'v0.6.0-alpha.1 v0.6.0-alpha.beta' 'v0.6.0-beta.11 v0.6.0-rc.1'; do
    read -r old new <<< "$pair"
    install_release v0.6.0
    printf '%s\n' "$old" > "$HOME/.local/share/ramshoot/VERSION"
    printf '%s\n' "$new" > "$work/releases/latest"
    printf 'send check\nawait available\nexit 0\n' > "$plans/$old.plan"
    launch
    log_has "$old|status 2 available managed $old $new 0 0 -" && ordered=$((ordered + 1))
    printf '%s\n' "$old" > "$work/releases/latest"
    printf '%s\n' "$new" > "$HOME/.local/share/ramshoot/VERSION"
    printf 'send check\nawait current\nexit 0\n' > "$plans/$new.plan"
    launch
    log_has "$new|status 2 current managed $new $old 0 0 ahead" && ordered=$((ordered + 1))
done
check 'prereleases and numeric parts order as SemVer' '[[ $ordered == 12 ]]'

# --- 3. refusals that leave the install as it was ------------------------------------------
refusal() {
    local name=$1 want=$2
    install_release v0.6.0
    before=$(tree_digest "$HOME/.local/share/ramshoot")
    printf 'send update v0.7.0\nawait failed\nsend restart v0.7.0\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
    launch
    check "$name" "grep -q '^v0.6.0|status 2 failed managed v0.6.0 [^ ]* [0-9]* [0-9]* $want\$' \"\$RAMSHOOT_TEST_LOG\" &&
        [[ \$(tree_digest \"\$HOME/.local/share/ramshoot\") == \"\$before\" ]] && [[ \$(leftovers) == 0 ]] &&
        [[ \$(grep -c '^v0.6.0|--update-channel' \"\$RAMSHOOT_TEST_LOG\") == 1 ]]"
}

new_case checksum
good=$(cat "$work/releases/v0.7.0/SHA256SUMS.txt")
printf '%064d  ramshoot-linux-x86_64.tar.gz\n' 0 > "$work/releases/v0.7.0/SHA256SUMS.txt"
refusal 'a checksum mismatch is refused' checksum
printf '%s\n' "${good/ramshoot-linux-x86_64.tar.gz/ramshoot-macos-arm64.tar.gz}" > "$work/releases/v0.7.0/SHA256SUMS.txt"
new_case no-asset
refusal 'a release whose checksums omit this platform is refused' no-asset
printf '%s\n' "$good" > "$work/releases/v0.7.0/SHA256SUMS.txt"

new_case layout
printf 'v0.7.1\n' > "$work/releases/latest"
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.1\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
launch
check 'a verified archive holding another version is refused' \
    'log_has "v0.6.0|status 2 failed managed v0.6.0 - 0 0 layout" ||
     grep -q "^v0.6.0|status 2 failed managed v0.6.0 [^ ]* [0-9]* [0-9]* layout$" "$RAMSHOOT_TEST_LOG"'
check 'the refused archive left no staging and the install unchanged' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]]'

new_case modified
install_release v0.6.0
mkdir -p "$HOME/.local/share/ramshoot/shots"
printf 'mine\n' > "$HOME/.local/share/ramshoot/shots/frame.png"
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.0\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
launch
check 'a file the player added to the install stops the update and stays' \
    'grep -q "^v0.6.0|status 2 failed managed v0.6.0 [^ ]* [0-9]* [0-9]* modified$" "$RAMSHOOT_TEST_LOG" &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]]'

for change in 'printf "my notes\n" >> RUN.txt' 'rm assets/brand/app-icon-256.png'; do
    new_case edited
    install_release v0.6.0
    (cd "$HOME/.local/share/ramshoot" && eval "$change")
    before=$(tree_digest "$HOME/.local/share/ramshoot")
    printf 'send update v0.7.0\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
    launch
    check "a shipped file the player changed ($change) stops the update and stays" \
        'grep -q "^v0.6.0|status 2 failed managed v0.6.0 [^ ]* [0-9]* [0-9]* modified$" "$RAMSHOOT_TEST_LOG" &&
         [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]]'
done

new_case edited-later
install_release v0.6.0
cat > "$plans/v0.6.0.plan" <<'EOF2'
send update v0.7.0
await ready
sh printf 'my notes\n' >> RUN.txt
send restart v0.7.0
await ready
exit 0
EOF2
launch
check 'a shipped file changed after staging keeps the old install and says why on restart' \
    '[[ $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.6.0 ]] &&
     [[ $(tail -n 1 "$HOME/.local/share/ramshoot/RUN.txt") == "my notes" ]] && [[ $(leftovers) == 0 ]] &&
     log_has "v0.6.0|hello 1 failed managed v0.6.0 v0.7.0 0 0 modified"'

new_case added-later
install_release v0.6.0
cat > "$plans/v0.6.0.plan" <<'EOF'
send update v0.7.0
await ready
touch shots/late.png
send restart v0.7.0
await ready
exit 0
EOF
launch
check 'a file added after staging keeps the old install and restarts it' \
    '[[ $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.6.0 ]] &&
     [[ -f "$HOME/.local/share/ramshoot/shots/late.png" ]] && [[ $(leftovers) == 0 ]] &&
     [[ $(grep -c "^v0.6.0|--update-channel" "$RAMSHOOT_TEST_LOG") == 2 ]] &&
     log_has "v0.6.0|hello 1 failed managed v0.6.0 v0.7.0 0 0 modified"'

new_case replaced-later
install_release v0.6.0
cat > "$plans/v0.6.0.plan" <<EOF2
send update v0.7.0
await ready
sh rm -rf "$HOME/.local/share/ramshoot" && cp -a "$work/stage/v0.8.0/ramshoot-linux-x86_64" "$HOME/.local/share/ramshoot"
send restart v0.7.0
await ready
exit 0
EOF2
launch
check 'a newer install that replaced this one after staging is kept and started instead' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.8.0/ramshoot-linux-x86_64") ]] &&
     ! grep -q "^v0.7.0|" "$RAMSHOOT_TEST_LOG" && [[ $(leftovers) == 0 ]] &&
     log_has "v0.8.0|hello 1 failed managed v0.8.0 v0.7.0 0 0 changed"'

new_case changed
install_release v0.6.0
printf 'v0.8.0\n' > "$work/releases/latest"
printf 'send update v0.7.0\nawait available\nexit 0\n' > "$plans/v0.6.0.plan"
launch
check 'a release newer than the one approved is offered again, not installed' \
    'log_has "v0.6.0|status 2 available managed v0.6.0 v0.8.0 0 0 changed" && [[ $(leftovers) == 0 ]] &&
     [[ $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.6.0 ]]'

new_case offline
install_release v0.6.0
saved=$RAMSHOOT_UPDATE_TEST_RELEASES
export RAMSHOOT_UPDATE_TEST_RELEASES=http://127.0.0.1:9/releases
printf 'send check\nawait failed\nsend update v0.7.0\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
launch
export RAMSHOOT_UPDATE_TEST_RELEASES=$saved
check 'no network reports offline for both check and update' \
    'log_has "v0.6.0|status 2 failed managed v0.6.0 - 0 0 offline" &&
     log_has "v0.6.0|status 3 failed managed v0.6.0 v0.7.0 0 0 offline" && [[ $(leftovers) == 0 ]]'

# --- 4. installs the updater does not replace ----------------------------------------------
new_case portable
INSTALL="$work/case/portable/Downloads/ramshoot-linux-x86_64"
install_release v0.6.0 "$INSTALL"
printf 'send check\nawait available\nsend update v0.7.0\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
launch
check 'an extracted copy elsewhere is portable: it may check, never swap' \
    'log_has "v0.6.0|status 2 available portable v0.6.0 v0.7.0 0 0 -" &&
     log_has "v0.6.0|status 3 failed portable v0.6.0 v0.7.0 0 0 portable" &&
     [[ $(cat "$INSTALL/VERSION") == v0.6.0 ]] && [[ $(leftovers) == 0 ]]'
unset INSTALL

new_case protected
install_release v0.6.0
chmod 555 "$HOME/.local/share"
printf 'send update v0.7.0\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
launch
chmod 755 "$HOME/.local/share"
check 'an install whose folder is not writable is protected and kept' \
    'log_has "v0.6.0|status 2 failed protected v0.6.0 - 0 0 protected" &&
     [[ $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.6.0 ]]'

new_case dev
install_release v0.6.0
rm "$HOME/.local/share/ramshoot/VERSION"
printf 'send update v0.7.0\nawait failed\nexit 0\n' > "$plans/none.plan"
launch
check 'a bundle without a release VERSION is a dev build and is kept' \
    'log_has "none|status 2 failed dev - - 0 0 dev"'

# --- 5. failures after the player chose to restart -----------------------------------------
new_case rollback
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.0\nawait ready\nsend restart v0.7.0\nawait ready\nexit 0\n' > "$plans/v0.6.0.plan"
RAMSHOOT_UPDATE_TEST_FAIL=swap launch --solo
check 'a failed swap keeps the old install and restarts it with its arguments, saying why' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]] &&
     [[ $(grep -c "^v0.6.0|--solo --update-channel" "$RAMSHOOT_TEST_LOG") == 2 ]] &&
     [[ $(cat "$HOME/.config/ramshoot/settings") == name=Fixture ]] &&
     log_has "v0.6.0|hello 1 failed managed v0.6.0 v0.7.0 0 0 swap"'

new_case no-exchange
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.0\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
RAMSHOOT_UPDATE_TEST_FAIL=probe launch
check 'a folder that cannot swap in one step is never staged as ready' \
    'grep -q "^v0.6.0|status 2 failed managed v0.6.0 v0.7.0 [0-9]* [0-9]* swap$" "$RAMSHOOT_TEST_LOG" &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]]'

new_case no-process
install_release v0.6.0
printf 'send check\nawait failed\nexit 0\n' > "$plans/v0.6.0.plan"
RAMSHOOT_UPDATE_TEST_FAIL=job launch
check 'a check the system cannot start ends as a failure, not a check that never ends' \
    'log_has "v0.6.0|status 2 failed managed v0.6.0 - 0 0 system"'

new_case handoff
printf 'v0.9.0\n' > "$work/releases/latest"
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.9.0\nawait ready\nsend restart v0.9.0\nawait ready\nexit 0\n' > "$plans/v0.6.0.plan"
launch --solo
check 'a new version that fails before its game starts is swapped back and the old one restarts' \
    'log_has "broken|ran" && [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] &&
     [[ $(leftovers) == 0 ]] && [[ $(grep -c "^v0.6.0|--solo --update-channel" "$RAMSHOOT_TEST_LOG") == 2 ]] &&
     log_has "v0.6.0|hello 1 failed managed v0.6.0 v0.9.0 0 0 handoff"'

new_case crash-before-swap
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.0\nawait ready\nsend restart v0.7.0\nawait ready\nexit 0\n' > "$plans/v0.6.0.plan"
RAMSHOOT_UPDATE_TEST_FAIL=crash-before-swap launch
launch
check 'an updater stopped before the swap leaves the install whole and the next launch says so' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]] &&
     log_has "v0.6.0|hello 1 failed managed v0.6.0 v0.7.0 0 0 stopped"'

crash_after_swap() {
    new_case "crash-after-swap-$1"
    printf '%s\n' "$1" > "$work/releases/latest"
    install_release v0.6.0
    before=$(tree_digest "$HOME/.local/share/ramshoot")
    printf 'send update %s\nawait ready\nsend restart %s\nawait ready\nexit 0\n' "$1" "$1" > "$plans/v0.6.0.plan"
    RAMSHOOT_UPDATE_TEST_FAIL=crash-after-swap launch
    launch
}
crash_after_swap v0.7.0
check 'an updater stopped after the swap keeps the new version once its game starts' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.7.0/ramshoot-linux-x86_64") ]] &&
     log_has "v0.7.0|hello 1 idle managed v0.7.0 - 0 0 -" && [[ $(leftovers) == 0 ]]'
crash_after_swap v0.9.0
check 'an updater stopped after the swap undoes it when the new version cannot start' \
    'log_has "broken|ran" && [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] &&
     [[ $(leftovers) == 0 ]] && log_has "v0.6.0|hello 1 failed managed v0.6.0 v0.9.0 0 0 handoff"'

new_case quit
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.0\nawait ready\nexit 0\n' > "$plans/v0.6.0.plan"
launch
check 'quitting without Update & restart discards the staged update' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]] &&
     [[ $(grep -c "^v0.6.0|--update-channel" "$RAMSHOOT_TEST_LOG") == 1 ]]'

new_case withdrawn
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
cat > "$plans/v0.6.0.plan" <<'EOF2'
send update v0.7.0
await ready
send restart v0.7.0
await ready
send cancel
await available
send update v0.7.0
await ready
exit 0
EOF2
launch
check 'a restart the player took back does not carry over to the next download' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]] &&
     ! grep -q "^v0.7.0|" "$RAMSHOOT_TEST_LOG"'

new_case quit-after-cancel
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.0\nawait ready\nsend restart v0.7.0\nawait ready\nsend cancel\nexit 0\n' > "$plans/v0.6.0.plan"
launch
check 'quitting right after taking back the restart replaces nothing' \
    '[[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(leftovers) == 0 ]] &&
     ! grep -q "^v0.7.0|" "$RAMSHOOT_TEST_LOG"'

new_case cancel
install_release v0.6.0
: > "$work/releases/slow"
printf 'send update v0.7.0\nawait downloading\nsend cancel\nawait available\nexit 0\n' > "$plans/v0.6.0.plan"
launch
check 'cancel stops the download and removes the staging' \
    'log_has "v0.6.0|status 3 available managed v0.6.0 - 0 0 -" ||
     grep -q "^v0.6.0|status 3 available managed v0.6.0 [^ ]* 0 0 -$" "$RAMSHOOT_TEST_LOG"'
check 'a cancelled download leaves the install unchanged' \
    '[[ $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.6.0 ]] && [[ $(leftovers) == 0 ]]'

new_case signal
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
printf 'send update v0.7.0\nawait downloading\nhold\n' > "$plans/v0.6.0.plan"
: > "$work/releases/slow"
(cd / && exec "$work/bin/settle" "$work/case/signal/game.pid" -- "$HOME/.local/share/ramshoot/ramshoot-client") &
settling=$!
for _ in $(seq 100); do grep -q 'status 2 downloading' "$RAMSHOOT_TEST_LOG" && break; sleep 0.1; done
game=$(cat "$work/case/signal/game.pid")
# Only the recorded settle child, now the stand-in game, and only while it is still that process.
[[ $(ps -o ppid=,uid=,comm= -p "$game") =~ ^\ *$settling\ +$(id -u)\ +hirsel$ ]] && kill -TERM "$game"
settled=0
wait "$settling" || settled=$?
check 'a stop signal reaches the game, and its helper stops the download and cleans up' \
    'log_has "v0.6.0|term" && [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] &&
     [[ $(leftovers) == 0 ]] && [[ $settled == 0 ]]'

# --- 6. runs without an updater ------------------------------------------------------------
new_case no-helper
install_release v0.6.0
launch --headless --frames 1
launch --capture-ui shots
check 'headless and capture runs start no updater and pass no channel' \
    'log_has "v0.6.0|--headless --frames 1" && log_has "v0.6.0|--capture-ui shots"'

# --- 7. the site installer beside the updater ----------------------------------------------
# install.sh runs against the same fixture releases and install as the helper. A stand-in mv
# first on PATH holds or fails its renames of the install, so a case can act inside them.
real_mv=$(command -v mv)
mkdir -p "$work/mvbin"
cat > "$work/mvbin/mv" <<SH
#!/bin/sh
dest=\$HOME/.local/share/ramshoot
case \${RAMSHOOT_TEST_MV-}:\$1:\$2 in
    hold:"\$dest":*)
        : > "\$RAMSHOOT_TEST_GATE/at-mv"
        while [ ! -e "\$RAMSHOOT_TEST_GATE/go-mv" ]; do sleep 0.05; done ;;
    fail-new:*/x/ramshoot-linux-x86_64:"\$dest" | fail-into:*:"\$dest" | appear-restore:*/x/ramshoot-linux-x86_64:"\$dest") exit 1 ;;
    appear-new:*/x/ramshoot-linux-x86_64:"\$dest" | appear-restore:*/old:"\$dest")
        mkdir "\$dest" && printf 'theirs\n' > "\$dest/theirs.txt" ;;
    term-new:*/x/ramshoot-linux-x86_64:"\$dest")
        installer=\$(cat "\$RAMSHOOT_TEST_INSTALLER_PID")
        [ "\$installer" = "\$PPID" ] && [ "\$(ps -o uid=,comm= -p "\$installer" | tr -s ' ')" = " \$(id -u) sh" ] &&
            kill -TERM "\$installer" && : > "\$RAMSHOOT_TEST_INSTALLER_PID.termed"
        exit 1 ;;
esac
exec $real_mv "\$@"
SH
chmod +x "$work/mvbin/mv"

# A PATH holding what install.sh needs on Linux, with or without perl, and never flock.
for tools in perl none; do
    mkdir -p "$work/tools-$tools"
    for tool in curl tar gzip sha256sum awk cut mkdir mktemp dirname rm rmdir ls find cat grep sed chmod cp sleep uname \
        $([[ $tools == perl ]] && echo perl); do
        ln -s "$(command -v "$tool")" "$work/tools-$tools/$tool"
    done
done

# run_installer ARGS...: install.sh into this case's HOME, exit code in $installed_with.
run_installer() {
    installed_with=0
    (cd / && printf '%s\n' "$BASHPID" > "$case_dir/installer.pid" &&
        RAMSHOOT_TEST_INSTALLER_PID="$case_dir/installer.pid" PATH="$work/mvbin:${TOOLS:-$PATH}" \
        RAMSHOOT_RELEASES=$RAMSHOOT_UPDATE_TEST_RELEASES exec /bin/sh "$root/deploy/site/install.sh" "$@") \
        > "$case_dir/installer.out" 2>&1 || installed_with=$?
}
await_file() { for _ in $(seq 300); do [[ -e $1 ]] && return 0; sleep 0.1; done; return 1; }
await_line() { for _ in $(seq 300); do grep -q -- "$1" "$2" 2>/dev/null && return 0; sleep 0.1; done; return 1; }
installing() { find "$HOME/.local/share" -maxdepth 1 -name '.ramshoot-install.*' | wc -l; }

for TOOLS in '' "$work/tools-perl"; do
    tool=${TOOLS:+perl}; tool=${tool:-flock}
    name=installer-waits-$tool
    new_case "$name"
    case_dir="$work/case/$name"
    gate="$case_dir/gate"
    mkdir -p "$gate"
    install_release v0.6.0
    printf 'send update v0.7.0\nawait ready\nsend restart v0.7.0\nawait ready\nexit 0\n' > "$plans/v0.6.0.plan"
    RAMSHOOT_UPDATE_TEST_PAUSE=recheck RAMSHOOT_UPDATE_TEST_GATE=$gate launch &
    game=$!
    await_file "$gate/at-recheck"
    before_inode=$(stat -c %i "$HOME/.local/share/ramshoot")
    run_installer --version v0.8.0 &
    installer=$!
    waited=0
    await_line 'waiting for' "$case_dir/installer.out" && waited=1
    held=0
    [[ $(stat -c %i "$HOME/.local/share/ramshoot") == "$before_inode" &&
        $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.6.0 ]] && held=1
    : > "$gate/go-recheck"
    wait "$installer" || true
    wait "$game" || true
    check "a manual update waits while the game's updater replaces the install ($tool)" \
        '[[ $waited == 1 && $held == 1 ]]'
    check "the manual update then replaces the finished update and nothing is left behind ($tool)" \
        'log_has "v0.7.0|hello 1 idle managed v0.7.0 - 0 0 -" &&
         [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.8.0/ramshoot-linux-x86_64") ]] &&
         [[ $(leftovers) == 0 && $(installing) == 0 ]] && [[ $(cat "$HOME/.config/ramshoot/settings") == name=Fixture ]]'
done
unset TOOLS

for TOOLS in '' "$work/tools-perl"; do
    tool=${TOOLS:+perl}; tool=${tool:-flock}
    name=updater-waits-$tool
    new_case "$name"
    case_dir="$work/case/$name"
    gate="$case_dir/gate"
    mkdir -p "$gate"
    install_release v0.6.0
    cat > "$plans/v0.6.0.plan" <<EOF2
send update v0.7.0
await ready
sh while [ ! -e "$gate/at-mv" ]; do sleep 0.05; done
send restart v0.7.0
await ready
touch $gate/quit
exit 0
EOF2
    (RAMSHOOT_TEST_MV=hold RAMSHOOT_TEST_GATE=$gate run_installer --version v0.8.0) &
    installer=$!
    launch &
    game=$!
    await_file "$gate/at-mv"
    locked=0
    flock -n "$HOME/.local/share" true || locked=1
    await_file "$gate/quit"
    : > "$gate/go-mv"
    wait "$installer" || true
    wait "$game" || true
    check "the game's updater waits while a manual update replaces the install, then keeps it ($tool)" \
        '[[ $locked == 1 ]] &&
         [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.8.0/ramshoot-linux-x86_64") ]] &&
         ! grep -q "^v0.7.0|" "$RAMSHOOT_TEST_LOG" && log_has "v0.8.0|hello 1 failed managed v0.8.0 v0.7.0 0 0 changed" &&
         [[ $(leftovers) == 0 && $(installing) == 0 ]]'
done
unset TOOLS

for args in '--version v0.8.0' '--uninstall'; do
    new_case "installer-unsettled${args%% *}"
    case_dir="$work/case/installer-unsettled${args%% *}"
    install_release v0.6.0
    printf 'send update v0.7.0\nawait ready\nsend restart v0.7.0\nawait ready\nexit 0\n' > "$plans/v0.6.0.plan"
    RAMSHOOT_UPDATE_TEST_FAIL=crash-after-swap launch
    journal=$(cat "$HOME/.local/share/.ramshoot-update.journal")
    # shellcheck disable=SC2086
    run_installer $args
    check "a manual $args refuses an install whose swap the game has not settled" \
        '[[ $installed_with != 0 ]] && grep -q "not finished" "$case_dir/installer.out" &&
         [[ $(cat "$HOME/.local/share/.ramshoot-update.journal") == "$journal" ]] && [[ $(installing) == 0 ]] &&
         [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.7.0/ramshoot-linux-x86_64") ]] &&
         [[ $(tree_digest "$HOME/.local/share/${journal%% *}/x/ramshoot-linux-x86_64") == $(tree_digest "$work/stage/v0.6.0/ramshoot-linux-x86_64") ]]'
done

new_case installer-no-lock
case_dir="$work/case/installer-no-lock"
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
TOOLS="$work/tools-none" run_installer --version v0.8.0
check 'a manual update that cannot take the lock refuses and keeps the install' \
    '[[ $installed_with != 0 ]] && [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(installing) == 0 ]]'

for mode in fail-new term-new; do
    new_case "installer-$mode"
    case_dir="$work/case/installer-$mode"
    install_release v0.6.0
    before=$(tree_digest "$HOME/.local/share/ramshoot")
    RAMSHOOT_TEST_MV=$mode run_installer --version v0.8.0
    check "a manual update stopped at its last rename ($mode) puts the previous install back" \
        '[[ $installed_with != 0 ]] && [[ $(tree_digest "$HOME/.local/share/ramshoot") == "$before" ]] && [[ $(installing) == 0 ]] &&
         { [[ $mode != term-new ]] || [[ -e $case_dir/installer.pid.termed ]]; }'
done

new_case installer-fail-into
case_dir="$work/case/installer-fail-into"
install_release v0.6.0
before=$(tree_digest "$HOME/.local/share/ramshoot")
RAMSHOOT_TEST_MV=fail-into run_installer --version v0.8.0
kept=$(find "$HOME/.local/share" -maxdepth 2 -path '*/.ramshoot-install.*/old')
check 'a manual update that can put back neither version keeps the previous install and names it' \
    '[[ $installed_with != 0 ]] && [[ -n $kept ]] && [[ $(tree_digest "$kept") == "$before" ]] &&
     grep -qF -- "$kept" "$case_dir/installer.out"'

# behind_game_update TARGET ARGS...: install.sh ARGS while the game's updater, paused after its
# locked recheck, replaces v0.6.0 with TARGET. $waited and $held say install.sh waited for it
# without touching the install; LATEST_DURING becomes the latest release once the game is paused.
behind_game_update() {
    local target=$1 gate="$case_dir/gate" before_inode game installer
    shift
    mkdir -p "$gate"
    install_release v0.6.0
    printf 'send update %s\nawait ready\nsend restart %s\nawait ready\nexit 0\n' "$target" "$target" > "$plans/v0.6.0.plan"
    RAMSHOOT_UPDATE_TEST_PAUSE=recheck RAMSHOOT_UPDATE_TEST_GATE=$gate launch &
    game=$!
    await_file "$gate/at-recheck"
    if [[ -n ${LATEST_DURING-} ]]; then
        printf '%s\n' "$LATEST_DURING" > "$work/releases/latest"
    fi
    before_inode=$(stat -c %i "$HOME/.local/share/ramshoot")
    (run_installer "$@"; exit "$installed_with") &
    installer=$!
    waited=0
    held=0
    await_line 'waiting for' "$case_dir/installer.out" && waited=1
    [[ $(stat -c %i "$HOME/.local/share/ramshoot") == "$before_inode" &&
        $(cat "$HOME/.local/share/ramshoot/VERSION") == v0.6.0 ]] && held=1
    : > "$gate/go-recheck"
    installed_with=0
    wait "$installer" || installed_with=$?
    wait "$game" || true
}

new_case installer-stale-latest
case_dir="$work/case/installer-stale-latest"
printf 'v0.8.0\n' > "$work/releases/latest"
LATEST_DURING=v0.7.0 behind_game_update v0.8.0
check "a latest-release update that waited behind the game's newer update keeps the newer one" \
    '[[ $waited == 1 && $held == 1 && $installed_with == 0 ]] && grep -q "newer than the latest release v0.7.0" "$case_dir/installer.out" &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.8.0/ramshoot-linux-x86_64") ]] &&
     log_has "v0.8.0|hello 1 idle managed v0.8.0 - 0 0 -" && [[ $(leftovers) == 0 && $(installing) == 0 ]]'

new_case installer-named-changed
case_dir="$work/case/installer-named-changed"
printf 'v0.8.0\n' > "$work/releases/latest"
behind_game_update v0.8.0 --version v0.7.0
check "a named release that waited behind the game's newer update refuses to replace it" \
    '[[ $waited == 1 && $held == 1 && $installed_with != 0 ]] && grep -q "while this waited" "$case_dir/installer.out" &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.8.0/ramshoot-linux-x86_64") ]] &&
     [[ $(leftovers) == 0 && $(installing) == 0 ]]'

new_case installer-older
case_dir="$work/case/installer-older"
install_release v0.8.0
run_installer
latest_kept=$installed_with:$(tree_digest "$HOME/.local/share/ramshoot")
run_installer --version v0.6.0
check 'an older latest release never replaces a newer install, an older release asked for by name does' \
    '[[ $latest_kept == "0:$(tree_digest "$work/stage/v0.8.0/ramshoot-linux-x86_64")" && $installed_with == 0 ]] &&
     [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/v0.6.0/ramshoot-linux-x86_64") ]] &&
     [[ $(installing) == 0 ]]'

new_case installer-uninstall-waits
case_dir="$work/case/installer-uninstall-waits"
behind_game_update v0.7.0 --uninstall
check "an uninstall waits while the game's updater replaces the install, then removes the finished update" \
    '[[ $waited == 1 && $held == 1 && $installed_with == 0 ]] && log_has "v0.7.0|hello 1 idle managed v0.7.0 - 0 0 -" &&
     [[ ! -e $HOME/.local/share/ramshoot ]] && [[ $(leftovers) == 0 && $(installing) == 0 ]] &&
     [[ $(cat "$HOME/.config/ramshoot/settings") == name=Fixture ]]'

# own_files DIR: what a player adds to and changes in an install.
own_files() {
    mkdir -p "$1/shots"
    printf 'mine\n' > "$1/shots/frame.png"
    printf 'my notes\n' >> "$1/RUN.txt"
}
expect_own() {
    mkdir -p "$case_dir/own"
    cp "$work/stage/v0.6.0/ramshoot-linux-x86_64/RUN.txt" "$case_dir/own/RUN.txt"
    own_files "$case_dir/own"
}

for args in '--version v0.8.0' '--force --version v0.6.0'; do
    target=${args##* }
    new_case "installer-own-${target}"
    case_dir="$work/case/installer-own-${target}"
    expect_own
    install_release v0.6.0
    own_files "$HOME/.local/share/ramshoot"
    # shellcheck disable=SC2086
    run_installer $args
    kept=$(find "$HOME/.local/share" -mindepth 2 -maxdepth 2 -path '*/ramshoot-kept-files.*/ramshoot')
    check "a manual update ($args) installs the release whole and keeps the files the player added or changed" \
        '[[ $installed_with == 0 ]] &&
         [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$work/stage/$target/ramshoot-linux-x86_64") ]] &&
         [[ -n $kept ]] && [[ $(tree_digest "$kept") == $(tree_digest "$case_dir/own") ]] &&
         grep -qF -- "$kept" "$case_dir/installer.out" && [[ $(installing) == 0 ]]'
done

new_case installer-uninstall-own
case_dir="$work/case/installer-uninstall-own"
expect_own
install_release v0.6.0
own_files "$HOME/.local/share/ramshoot"
run_installer --uninstall
check 'an uninstall removes only what the release shipped and keeps what the player added or changed' \
    '[[ $installed_with == 0 ]] && [[ $(tree_digest "$HOME/.local/share/ramshoot") == $(tree_digest "$case_dir/own") ]] &&
     [[ -z $(find "$HOME/.local/share/ramshoot" -type d -empty) ]]'

for mode in appear-new appear-restore; do
    new_case "installer-$mode"
    case_dir="$work/case/installer-$mode"
    install_release v0.6.0
    before=$(tree_digest "$HOME/.local/share/ramshoot")
    RAMSHOOT_TEST_MV=$mode run_installer --version v0.8.0
    kept=$(find "$HOME/.local/share" -maxdepth 2 -path '*/.ramshoot-install.*/old')
    theirs=$(cd "$HOME/.local/share/ramshoot" && find . | LC_ALL=C sort | tr '\n' ' ')
    check "a folder that appears at the install during the swap ($mode) is left alone and the previous install is kept" \
        '[[ $installed_with != 0 ]] && [[ $theirs == ". ./theirs.txt " ]] &&
         [[ $(cat "$HOME/.local/share/ramshoot/theirs.txt") == theirs ]] && [[ -n $kept ]] && [[ $(tree_digest "$kept") == "$before" ]] && grep -qF -- "$kept" "$case_dir/installer.out"'
done

for args in '--version v0.8.0' '--uninstall'; do
    new_case "installer-symlink${args%% *}"
    case_dir="$work/case/installer-symlink${args%% *}"
    install_release v0.6.0 "$HOME/games/ramshoot"
    mkdir -p "$HOME/.local/share"
    before=$(tree_digest "$HOME/games/ramshoot")
    ln -s "$HOME/games/ramshoot" "$HOME/.local/share/ramshoot"
    # shellcheck disable=SC2086
    run_installer $args
    check "an install reached through a symbolic link is refused ($args) and both stay as they were" \
        '[[ $installed_with != 0 ]] && grep -q "symbolic link" "$case_dir/installer.out" &&
         [[ $(readlink "$HOME/.local/share/ramshoot") == "$HOME/games/ramshoot" ]] &&
         [[ $(tree_digest "$HOME/games/ramshoot") == "$before" ]] && [[ $(installing) == 0 ]]'
done

# The game drops a status line whose reason it does not know, so every reason the helper can
# publish must be one the lobby maps.
reasons=$( {
    grep -oE '(fail|refuse|note_outcome)\("[a-z-]+"' "$root/deploy/client-update.c" | grep -oE '"[a-z-]+"'
    grep -oE 'set_state\("[a-z]+", "[a-z-]+"' "$root/deploy/client-update.c" | grep -oE '"[a-z-]+"$'
    grep -oE 'u\.reason = "[a-z-]+"' "$root/deploy/client-update.c" | grep -oE '"[a-z-]+"'
    sed -n '/^static const char \*curl_reason/,/^}/p' "$root/deploy/client-update.c" | grep -oE '"[a-z-]+"'
    sed -n '/^static void take_outcome/,/^}/p' "$root/deploy/client-update.c" | grep -oE '\{"[a-z", -]+\}' | grep -oE '"[a-z-]+"'
} | sort -u)
unmapped=0
mapping=$(sed -n '/^fn update_problem/,/^}/p' "$root/client_app/updates.hirsel")
for reason in $reasons; do
    grep -qF -- "$reason" <<< "$mapping" || { printf 'unmapped reason %s\n' "$reason" >&2; unmapped=$((unmapped + 1)); }
done
check 'every reason the helper publishes is one the lobby shows' '[[ $unmapped == 0 && -n $reasons ]]'

check 'every channel directory was removed' \
    '[[ $(find /tmp -maxdepth 1 -name "ramshoot-update-*" 2>/dev/null | wc -l) == "$channels_before" ]]'

if (( failures > 0 )); then
    printf '%d client update law(s) failed\n' "$failures" >&2
    exit 1
fi
printf 'all client update laws passed\n'
