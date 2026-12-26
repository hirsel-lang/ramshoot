#!/usr/bin/env bash
set -euo pipefail

# Build the small e53 runtime overlay used by Linux desktop releases. The overlay
# changes only the direct-shell Wayland queue and keeps the public bootstrap
# compiler and package closure immutable. Output is a self-contained runtime tree
# whose hirsel launcher can replace the setup-hirsel-direct launcher on PATH.

usage() {
    printf 'Usage: %s OUTPUT_DIR\n' "$0" >&2
    exit 2
}

[[ $# == 1 ]] || usage
out=$1
repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
seed_url=${HIRSEL_WAYLAND_SEED_URL:-https://github.com/hirsel-lang/hirsel/releases/download/bootstrap-e53f1099/hirsel-seed-x86_64-unknown-linux-gnu.tar.gz}
seed_sha=${HIRSEL_WAYLAND_SEED_SHA:-923385bab5cdf76405d241393de6a2aa6586e42a5abf4c587daec54620f95083}
hirsel_rev=${HIRSEL_WAYLAND_REV:-e53f109959f56bf63b107b903ac2c7a58beebdcf}
patch=$repo_root/deploy/wayland-e53f109959.patch
patch_sha=19654f3389f2582bdabfc4638feb1873facfb3e4f4a04425030b8a8eff5c510e
seed_root=${HIRSEL_WAYLAND_SEED_ROOT:-}
log=${HIRSEL_WAYLAND_LOG:-${RUNNER_TEMP:-/tmp}/ramshoot-wayland-hotfix.log}
mkdir -p "$(dirname -- "$log")"
: > "$log"

run_logged() {
    local label=$1
    shift
    printf '[wayland] %s\n' "$label" >> "$log"
    "$@" >> "$log" 2>&1
}

rm -rf -- "$out"
mkdir -p -- "$out"
d=$(mktemp -d "${TMPDIR:-/tmp}/ramshoot-wayland.XXXXXX")
trap 'rm -rf -- "$d"' EXIT

printf '%s  %s\n' "$patch_sha" "$patch" | sha256sum -c - >> "$log" 2>&1
if [[ -n "$seed_root" ]]; then
    K=$seed_root
else
    run_logged download curl -L --fail --retry 2 -o "$d/seed.tar.gz" "$seed_url"
    printf '%s  %s\n' "$seed_sha" "$d/seed.tar.gz" | sha256sum -c - >> "$log" 2>&1
    mkdir "$d/public"
    tar xzf "$d/seed.tar.gz" -C "$d/public"
    cp -a "$d/public" "$d/K"
    K=$d/K
fi
test "$(cat "$K/revision")" = "$hirsel_rev"

run_logged clone git clone --filter=blob:none --no-checkout --quiet https://github.com/hirsel-lang/hirsel.git "$d/hirsel-src"
run_logged fetch git -C "$d/hirsel-src" fetch --depth=1 --quiet origin "$hirsel_rev"
mkdir "$d/src"
git -C "$d/hirsel-src" archive "$hirsel_rev" | tar -xf - -C "$d/src"
git -C "$d/src" apply --check "$patch"
git -C "$d/src" apply "$patch"
mkdir -p "$d/src/build/compiler"
cp -R "$d/src/compiler/hirsel-runtime-build" "$d/src/compiler/hirsel-source" "$d/src/compiler/hirsel-macho-input" "$d/src/build/compiler/"
printf 'pkg_v1.Workspace(members: ["hirsel-runtime-build", "hirsel-source", "hirsel-macho-input"])\n' > "$d/src/build/compiler/hirsel.hdata"
(
    cd "$d/src/build/compiler"
    run_logged lock "$K/hirsel" lock hirsel-runtime-build --offline --package-store "$K/core-packages"
    run_logged runtime-build "$K/hirsel" build hirsel-runtime-build --frozen --package-store "$K/core-packages" -o rt-build
)
(
    cd "$d/src"
    run_logged compile-launcher awk 1 runtime/hirsel-native-tests/launcher.hirsel runtime/tests/native/{posix,linux}.hirsel
    awk 1 runtime/hirsel-native-tests/launcher.hirsel runtime/tests/native/{posix,linux}.hirsel \
        | "$d/src/build/compiler/rt-build" --runtime-build --emit=obj > build/launch.o 2>> "$log"
    run_logged link-launcher cc -Wl,-z,noexecstack,--defsym,main=hirsel_core_native_tests build/launch.o -o build/launch
    cp -R runtime/hirsel-native-tests build/laws
    cd build/laws
    run_logged lock-laws "$K/hirsel" lock . --offline --package-store "$K/core-packages"
    run_logged build-laws "$K/hirsel" build . --frozen --package-store "$K/core-packages" -o driver
)
mkdir -p "$d/src/target"
(
    cd "$d/src"
    run_logged direct-build build/launch build/laws/driver target direct-build "$d/src/target/direct" "$K/hirsel" x86_64
)
cp "$d/src/target/direct/sim.shell" "$d/src/tasks-shell"
chmod 644 "$d/src/tasks-shell"
(
    cd "$d/src"
    run_logged stage "$K/hirsel" self-host stage --out target/patched --no-refresh-units --tasks-shell tasks-shell
)
chmod u+w "$K/toolchain/tasks-shell" "$K/hirsel"
cp "$d/src/target/patched/toolchain/tasks-shell" "$K/toolchain/tasks-shell"
# The seed launcher can still have a resident child holding its inode open.
# Rename the completed replacement atomically instead of copying over it. This
# also leaves the staged directory in the same shape as setup-hirsel-direct.
mv -f "$d/src/target/patched/hirsel" "$K/hirsel"
chmod 500 "$K/hirsel"

cp -a "$K" "$out/runtime"
mkdir -p "$out/bin"
ln -sfn ../runtime/hirsel "$out/bin/hirsel"
ln -sfn hirsel "$out/runtime/hirsel-patched"

printf 'Wayland runtime ready\n'
printf 'revision=%s\n' "$hirsel_rev"
printf 'driver_digest=%s\n' "$("$out/runtime/hirsel" --version 2>/dev/null | sed -n 's/^compiler //p')"
printf 'tasks_shell_sha256=%s\n' "$(sha256sum "$out/runtime/toolchain/tasks-shell" | cut -d' ' -f1)"
printf 'wl_dispatch=%s\n' "$(nm -S "$out/runtime/toolchain/tasks-shell" | awk '$NF == "wl_dispatch" { print $1; exit }')"
printf 'patch_sha256=%s\n' "$patch_sha"
printf 'log=%s\n' "$log"
printf '%s\n' '--- tail ---'
tail -n 40 "$log"
