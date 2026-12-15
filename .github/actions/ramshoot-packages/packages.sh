#!/usr/bin/env bash
# Steps of the ramshoot-packages action. Each writes its outputs to $GITHUB_OUTPUT.
#
#   packages.sh key      MODE WORKSPACE
#   packages.sh import   WORKSPACE STORE KEY CACHE_HIT
#   packages.sh export   WORKSPACE KEY
#
# The archive lives at $HOME/.ramshoot-packages/closure.hca, the path action.yml gives
# actions/cache as ~/.ramshoot-packages/closure.hca so Linux and macOS share one entry.
set -euo pipefail

HIRSEL=${HIRSEL:-hirsel}
archive_dir="$HOME/.ramshoot-packages"
archive="$archive_dir/closure.hca"

die() { printf 'ramshoot-packages: %s\n' "$*" >&2; exit 1; }
output() { printf '%s=%s\n' "$1" "$2" >> "$GITHUB_OUTPUT"; }

# The source commit in the toolchain's build record. It is the same on every host, so
# one seeded entry serves Linux and macOS; vendor import still checks every byte.
toolchain_commit() {
    local bin record commit
    bin=$(command -v "$HIRSEL") || die "$HIRSEL is not on PATH"
    record="$(dirname -- "$bin")/hirsel-build.json"
    commit=$(jq -r '.commit' "$record") || die "cannot read $record"
    [[ $commit =~ ^[0-9a-f]{40}$ ]] || die "$record names no source commit"
    printf '%s\n' "$commit"
}

default_store() {
    local base
    if [[ ${XDG_CACHE_HOME:-} == /* ]]; then base=$XDG_CACHE_HOME
    elif [[ ${HOME:-} == /* ]]; then base=$HOME/.cache
    else die 'neither XDG_CACHE_HOME nor HOME is absolute'
    fi
    printf '%s/hirsel/packages\n' "$base"
}

empty_or_absent() { [[ ! -e $1 ]] || { [[ -d $1 && ! -L $1 ]] && [[ -z $(ls -A -- "$1") ]]; }; }

cmd_key() {
    local mode=$1 workspace=$2 info toolchain store
    case $mode in restore|save) ;; *) die "mode must be restore or save, got '$mode'" ;; esac
    store=$(default_store)
    if [[ $mode == restore ]]; then
        empty_or_absent "$store" || die "package store $store already holds content; restore installs only into a fresh store"
        [[ ! -e $archive_dir ]] || die "$archive_dir already exists before restore"
    fi
    info=$("$HIRSEL" vendor info "$workspace" --json) || die "hirsel vendor info failed"
    jq -e '
        .v == 2 and .command == "vendor info" and .exit == 0 and .error == null
        and (.result | type == "object") and .result.schema == 1
        and (
            ((.result.key | type == "string" and test("^[0-9a-f]{64}$")) and .result.skip == null)
            or (.result.key == null and (.result.skip == "no-lock" or .result.skip == "no-workspace"))
        )' <<< "$info" >/dev/null || die "unrecognised vendor info envelope: $info"
    output store "$store"
    if [[ $(jq -r '.result.skip' <<< "$info") != null ]]; then
        printf 'ramshoot-packages: skip (%s)\n' "$(jq -r '.result.skip' <<< "$info")"
        output skip true
        output key ''
        return
    fi
    toolchain=$(toolchain_commit)
    output skip false
    output key "ramshoot-packages-1-$toolchain-$(jq -r '.result.key' <<< "$info")"
}

cmd_import() {
    local workspace=$1 store=$2 key=$3 hit=$4 rc=0
    if [[ $hit != true ]]; then
        [[ ! -e $archive_dir ]] || die "no cache hit for $key, but $archive_dir exists"
        printf 'ramshoot-packages: miss for %s; packages are fetched under --locked\n' "$key"
        output status miss
        return
    fi
    [[ -f $archive && ! -L $archive ]] || die "cache hit for $key restored no archive at $archive"
    mkdir -p -- "$(dirname -- "$store")"
    "$HIRSEL" vendor import "$workspace" --archive "$archive" --package-store "$store" || rc=$?
    if (( rc != 0 )); then
        die "hirsel vendor import refused cache entry $key (exit $rc); delete that entry and rerun"
    fi
    rm -rf -- "$archive_dir"
    printf 'ramshoot-packages: hit for %s; verified closure installed at %s\n' "$key" "$store"
    output status hit
}

cmd_export() {
    local workspace=$1 key=$2 envelope check
    [[ ! -e $archive_dir ]] || die "$archive_dir already exists before export"
    mkdir -p -- "$archive_dir"
    envelope=$("$HIRSEL" vendor "$workspace" --archive "$archive") || die "hirsel vendor --archive failed"
    jq -e --arg key "${key##*-}" '.exit == 0 and .result.key == $key' <<< "$envelope" >/dev/null ||
        die "exported archive does not carry key ${key##*-}: $envelope"
    check=$(mktemp -d)
    "$HIRSEL" vendor import "$workspace" --archive "$archive" --package-store "$check/store" >/dev/null ||
        die "the exported archive does not import against hirsel.lock"
    rm -rf -- "$check"
    printf 'ramshoot-packages: exported %s (%s bytes)\n' "$key" "$(wc -c < "$archive" | tr -d ' ')"
    output status saved
}

command=${1:-}
shift || true
case $command in
    key) cmd_key "$@" ;;
    import) cmd_import "$@" ;;
    export) cmd_export "$@" ;;
    *) die "usage: packages.sh key|import|export ..." ;;
esac
