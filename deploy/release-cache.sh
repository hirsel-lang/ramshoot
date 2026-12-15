#!/usr/bin/env bash
# Signed compile cache for release qualify rows; see deploy/README.md.
#
#   release-cache.sh configure   reader config and Actions cache keys (CACHE_PUBLIC_KEY, CACHE_ROW)
#   release-cache.sh check       keep a restored depot only if its layout and size are sound
#   release-cache.sh sign        main writer: link-only build signed with CACHE_SIGNING_KEY_B64, export
#   release-cache.sh report      what this row received from the trusted builder, and timings
#
# Readers trust only the builder whose public key the repository variable names, never
# testers or checkers, and Hirsel verifies every received entry. Any cache fault turns
# the cache off for the row and leaves qualification to compile cold.
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

HIRSEL=$(command -v -- "${HIRSEL:-hirsel}")
ROOT=${RAMSHOOT_CACHE_ROOT:-$HOME/.ramshoot-compile-cache}
DEPOT=$ROOT/depot
READER=$ROOT/reader
MAX_BYTES=${RAMSHOOT_CACHE_MAX_BYTES:-1073741824}

output() { printf '%s=%s\n' "$1" "$2" >> "$GITHUB_OUTPUT"; }
warn() { printf '::warning title=Release compile cache::%s\n' "$1"; }

# write_config DIR SIGNING_KEY_VALUE
write_config() {
    mkdir -p "$1/hirsel"
    cat > "$1/hirsel/config.hcfg" <<EOF
user_v1.Config(
    routes: [],
    cache: Some(Remote(url: "file://$DEPOT", trusted: ["$CACHE_PUBLIC_KEY"],
        trusted_checkers: [],
        trusted_testers: [],
        signing_key: $2,
        verdict_epochs: [],
        settings: Some(RemoteSettings(record_bytes: Some(268435456),
            blob_bytes: Some(1073741824), work_bytes: Some(2147483648), drain_s: Some(300))))),
)
EOF
}

info() { XDG_CONFIG_HOME=$1 "$HIRSEL" cache info --json --release; }

# layout_fault DIR TRUSTED_IDS: prints why DIR is not an export of trusted builders, if so.
layout_fault() {
    local dir=$1 trusted=" $2 " type path size total=0 packs=0 hex='[0-9a-f]{64}'
    while read -r type size path; do
        case $type in
            d) [[ $path =~ ^(m|m/p|m/c|m/c/$hex)$ ]] || { printf 'unexpected directory %s\n' "$path"; return; } ;;
            f) if [[ $path =~ ^m/p/$hex$ ]]; then
                   packs=$((packs + 1))
               elif [[ $path =~ ^m/c/($hex)/$hex$ ]]; then
                   [[ $trusted == *" ${BASH_REMATCH[1]} "* ]] ||
                       { printf 'catalog from untrusted signer %s\n' "${BASH_REMATCH[1]}"; return; }
               else
                   printf 'unexpected file %s\n' "$path"; return
               fi
               total=$((total + size)) ;;
            *) printf 'unexpected %s entry %s\n' "$type" "$path"; return ;;
        esac
    done < <(find "$dir" -mindepth 1 -printf '%y %s %P\n')
    (( total <= MAX_BYTES )) || { printf '%d bytes exceed the %d byte bound\n' "$total" "$MAX_BYTES"; return; }
    (( packs > 0 )) || printf 'no packs\n'
}

configure() {
    output enabled false
    if [[ ! $CACHE_PUBLIC_KEY =~ ^[0-9a-f]{64}$ ]]; then
        warn 'RAMSHOOT_CACHE_PUBLIC_KEY is not 64 lowercase hex digits; compiling cold'
        return
    fi
    [[ $DEPOT != *[\"\\]* ]] || { warn "unusable cache path $DEPOT; compiling cold"; return; }
    rm -rf -- "$ROOT"
    (umask 077 && mkdir -p "$DEPOT")
    write_config "$READER" None
    local json
    if ! json=$(info "$READER") ||
       ! jq -e '.result.export_key and .result.signer == null and (.result.trusted_builders | length == 1)' \
           >/dev/null <<< "$json"; then
        warn 'hirsel cache info refused the reader config; compiling cold'
        return
    fi
    local export_key restore_prefix trusted base
    export_key=$(jq -r .result.export_key <<< "$json")
    restore_prefix=$(jq -r .result.restore_prefix <<< "$json")
    trusted=$(jq -r '.result.trusted_builders | join(" ")' <<< "$json")
    base="ramshoot-hpack-1-$RUNNER_OS-$RUNNER_ARCH-$CACHE_ROW-${CACHE_PUBLIC_KEY:0:16}"
    output config-home "$READER"
    output export-key "$export_key"
    output trusted "$trusted"
    output key "$base-$export_key-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT"
    printf 'restore-keys<<RESTORE_KEYS\n%s\n%s\nRESTORE_KEYS\n' \
        "$base-$export_key-" "$base-$restore_prefix" >> "$GITHUB_OUTPUT"
    output enabled true
}

check() {
    local fault
    fault=$(layout_fault "$DEPOT" "$CACHE_TRUSTED")
    if [[ -z ${CACHE_MATCHED_KEY:-} ]]; then
        printf 'No compile cache entry for this row; compiling cold\n'
    elif [[ -n $fault ]]; then
        warn "discarded restored entry $CACHE_MATCHED_KEY: $fault"
    else
        printf 'Restored %s (%s bytes)\n' "$CACHE_MATCHED_KEY" "$(du -sb "$DEPOT" | cut -f1)"
        return
    fi
    rm -rf -- "$DEPOT"
    (umask 077 && mkdir -p "$DEPOT")
}

sign() {
    output saved false
    if [[ $GITHUB_REPOSITORY != hirsel-lang/ramshoot || $GITHUB_EVENT_NAME != workflow_dispatch ||
          $GITHUB_REF != refs/heads/main ]]; then
        printf 'Only a main workflow_dispatch of hirsel-lang/ramshoot signs the compile cache\n' >&2
        exit 1
    fi
    if [[ -z ${CACHE_SIGNING_KEY_B64:-} ]]; then
        unset CACHE_SIGNING_KEY_B64
        warn 'RAMSHOOT_CACHE_SIGNING_KEY_B64 is not set in ramshoot-cache-main; not writing'
        return
    fi
    WRITER=$(mktemp -d "${RUNNER_TEMP:-/tmp}/ramshoot-cache-writer.XXXXXX")
    trap 'rm -rf -- "$WRITER"' EXIT
    if ! (umask 077 && printf '%s' "$CACHE_SIGNING_KEY_B64" | base64 -d > "$WRITER/key.pk8" 2>/dev/null); then
        unset CACHE_SIGNING_KEY_B64
        warn 'RAMSHOOT_CACHE_SIGNING_KEY_B64 is not base64; not writing'
        return
    fi
    unset CACHE_SIGNING_KEY_B64
    write_config "$WRITER/config" "Some(\"$WRITER/key.pk8\")"
    local json
    if ! json=$(info "$WRITER/config" 2>/dev/null) ||
       ! jq -e --arg key "$CACHE_EXPORT_KEY" '
             .result.export_key == $key and .result.signer != null and
             (.result.signer as $s | .result.trusted_builders | index($s) != null)
         ' >/dev/null <<< "$json"; then
        warn 'the signing key does not load or is not the key RAMSHOOT_CACHE_PUBLIC_KEY names; not writing'
        return
    fi
    local start=$SECONDS
    read -r -a specs <<< "$QUALIFY_SPECS"
    if ! XDG_CONFIG_HOME=$WRITER/config HIRSEL_NO_RESIDENT=1 \
            bash deploy/qualify-release.sh --link-only "${specs[@]}"; then
        warn 'the signed link-only build failed; not writing, qualification reports the cause'
        return
    fi
    output link-seconds $((SECONDS - start))
    rm -rf -- "$ROOT/export"
    if ! XDG_CONFIG_HOME=$WRITER/config "$HIRSEL" cache export "$ROOT/export" --max-bytes "$MAX_BYTES"; then
        warn 'hirsel cache export failed; not writing'
        return
    fi
    rm -rf -- "$WRITER"
    local fault
    fault=$(layout_fault "$ROOT/export" "$CACHE_TRUSTED")
    if [[ -n $fault ]]; then
        warn "not saving the export: $fault"
        return
    fi
    rm -rf -- "$DEPOT"
    mv -- "$ROOT/export" "$DEPOT"
    output saved true
    output saved-bytes "$(du -sb "$DEPOT" | cut -f1)"
}

report() {
    local stats received restore=miss matched=${CACHE_MATCHED_KEY:-}
    if [[ -n $matched ]]; then
        restore=${matched%-*}
        restore="run ${restore##*-}"
        if [[ $matched == *"-$CACHE_EXPORT_KEY-"* ]]; then restore+=', same inputs'; else restore+=', older inputs'; fi
    fi
    stats=$("$HIRSEL" cache stats --json) || { warn 'hirsel cache stats failed'; return; }
    received=$(jq -r --arg ids "$CACHE_TRUSTED" '
        ($ids | split(" ")) as $ids |
        [.result.store.generations[]?.by_origin | to_entries[] | select(.key as $k | $ids | index($k) != null) | .value] |
        "\(map(.entries) | add // 0) entries, \(map(.bytes) | add // 0) bytes"
    ' <<< "$stats")
    {
        printf '### Release compile cache (%s)\n\n' "$CACHE_ROW"
        printf '| restore | received from trusted builder | signed export | link-only | qualify |\n'
        printf '| --- | --- | --- | --- | --- |\n'
        printf '| %s | %s | %s | %s | %s |\n' "$restore" "$received" \
            "${SAVED_BYTES:+$SAVED_BYTES bytes}" "${LINK_SECONDS:+${LINK_SECONDS}s}" "${QUALIFY_SECONDS:+${QUALIFY_SECONDS}s}"
    } >> "$GITHUB_STEP_SUMMARY"
    printf '::notice title=Release compile cache (%s)::restore %s; received %s; qualify %ss\n' \
        "$CACHE_ROW" "$restore" "$received" "${QUALIFY_SECONDS:-?}"
}

case ${1:-} in
    configure|check|sign|report) "$1" ;;
    *) printf 'usage: %s configure|check|sign|report\n' "$0" >&2; exit 2 ;;
esac
