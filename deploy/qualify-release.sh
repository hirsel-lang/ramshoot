#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

LOOPBACK_SOAK="ramshoot.ai/server@0/server/law_3_254_bot_loopback_udp_soak"
JOBS=${QUALIFY_JOBS:-${HIRSEL_JOBS:-$(nproc 2>/dev/null || echo 2)}}
TEST_TIMEOUT=${QUALIFY_TEST_TIMEOUT:-360}
PACKAGE_STORE=${PACKAGE_STORE:-.store}

if [[ ! "$JOBS" =~ ^[1-9][0-9]*$ ]]; then
    printf 'QUALIFY_JOBS/HIRSEL_JOBS must be a positive integer, got %q\n' "$JOBS" >&2
    exit 2
fi
if [[ ! "$TEST_TIMEOUT" =~ ^[1-9][0-9]*$ ]]; then
    printf 'QUALIFY_TEST_TIMEOUT must be a positive integer, got %q\n' "$TEST_TIMEOUT" >&2
    exit 2
fi

# Every capability a member's tests declare, approved for all members: Hirsel ignores a grant
# the member does not declare. A Net grant must equal one member's declared rules in order.
loopback='127.0.0.1/32 0-65535'
COMMON_ARGS=(
    --all --frozen --package-store "$PACKAGE_STORE"
    --grant Clock --grant Random --grant Tasks --grant Telemetry
    --grant Stdout --grant Stderr --grant Fs
    --grant "Net=Listen $loopback;Connect $loopback"
    --grant "Net=UdpBind $loopback;UdpSend $loopback"
    --grant "Net=Listen $loopback;Connect $loopback;UdpBind $loopback;UdpSend $loopback"
    --grant "Net=UdpBind $loopback;UdpSend $loopback;Resolve 127.0.0.1;Listen $loopback;Connect $loopback"
    --grant Foreign=hirsel.ai/gfx@1/gfx/Gfx
    --grant Foreign=hirsel.ai/miniaudio@1/miniaudio/Audio
    --grant Foreign=hirsel.ai/opus_dnn@1/opus_dnn/Opus
    --grant Foreign=hirsel.ai/opus_native@1/opus_native/Opus
)

workspace_members() {
    "$HIRSEL" config export hirsel.hdata --json | jq -er '
        select(.v == 2 and .exit == 0 and .result.root == "pkg_v1.Workspace") |
        .result.value |
        select(.root_package.case == "None") |
        .members |
        select(type == "array" and length > 0 and length == (unique | length) and
               all(.[]; type == "string" and length > 0 and (test("[:\\r\\n]") | not))) |
        .[]
    '
}

member_tests() {
    local member=$1
    shift
    local args=(--member "$member" "${COMMON_ARGS[@]}")
    # The CI seed refuses fixtures with --workspace. client_app uses per-law directory grants.
    [[ $member != client_audio ]] || args+=(--fixture assets=assets)
    "$HIRSEL" test "${args[@]}" "$@"
}

# Both workflows verify the matrix before setup-hirsel-direct installs Hirsel.
preinstall_members() {
    awk '
        /members:[[:space:]]*\[/ { in_members = 1 }
        in_members {
            line = $0
            while (match(line, /"[^"]+"/)) {
                print substr(line, RSTART + 1, RLENGTH - 2)
                line = substr(line, RSTART + RLENGTH)
            }
            if ($0 ~ /\]/) exit
        }
    ' hirsel.hdata
}

verify_workflow_matrix() {
    local workflow=${1:-.github/workflows/build-client-artifact.yml}
    local expected_members actual_specs
    expected_members=$(preinstall_members | LC_ALL=C sort)
    actual_specs=$(awk '
        /^[[:space:]]*specs:[[:space:]]*"/ {
            line = $0
            sub(/^[[:space:]]*specs:[[:space:]]*"/, "", line)
            sub(/"[[:space:]]*$/, "", line)
            n = split(line, parts, /[[:space:]]+/)
            for (i = 1; i <= n; i++) {
                if (parts[i] != "") print parts[i]
            }
        }
    ' "$workflow")

    if [[ -z "$actual_specs" ]]; then
        printf 'No qualify specs found in %s\n' "$workflow" >&2
        return 1
    fi

    # Verify every shard family (member:idx/total) covers 1..total without duplicates
    # or mixing whole-member and sharded specs, and that the member set equals hirsel.hdata.
    awk -v expected="$expected_members" '
        BEGIN {
            n_exp = split(expected, exp_arr, "\n")
            for (i = 1; i <= n_exp; i++) {
                if (exp_arr[i] != "") exp_set[exp_arr[i]] = 1
            }
        }
        {
            spec = $0
            if (spec ~ /:/) {
                split(spec, a, ":")
                m = a[1]
                if (split(a[2], b, "/") != 2 || b[1] !~ /^[1-9][0-9]*$/ || b[2] !~ /^[1-9][0-9]*$/) {
                    printf "Invalid shard spec: %s\n", spec > "/dev/stderr"
                    bad = 1; next
                }
                idx = b[1] + 0; tot = b[2] + 0
                if (idx < 1 || idx > tot) {
                    printf "Shard index out of range: %s\n", spec > "/dev/stderr"
                    bad = 1; next
                }
                if (whole[m]) {
                    printf "Member %s listed both whole and sharded\n", m > "/dev/stderr"
                    bad = 1; next
                }
                if ((m in total) && total[m] != tot) {
                    printf "Inconsistent shard total for %s (%d vs %d)\n", m, total[m], tot > "/dev/stderr"
                    bad = 1; next
                }
                total[m] = tot
                if (seen_shard[m SUBSEP idx]++) {
                    printf "Duplicate shard %s\n", spec > "/dev/stderr"
                    bad = 1; next
                }
                seen[m] = 1
            } else {
                m = spec
                if (m in total) {
                    printf "Member %s listed both sharded and whole\n", m > "/dev/stderr"
                    bad = 1; next
                }
                if (whole[m]++) {
                    printf "Duplicate member %s\n", m > "/dev/stderr"
                    bad = 1; next
                }
                seen[m] = 1
            }
        }
        END {
            for (m in total) {
                for (i = 1; i <= total[m]; i++) {
                    if (!seen_shard[m SUBSEP i]) {
                        printf "Missing shard %s:%d/%d\n", m, i, total[m] > "/dev/stderr"
                        bad = 1
                    }
                }
            }
            for (m in exp_set) {
                if (!seen[m]) {
                    printf "Workspace member %s missing from qualify matrix\n", m > "/dev/stderr"
                    bad = 1
                }
            }
            for (m in seen) {
                if (!exp_set[m]) {
                    printf "Unknown member %s in qualify matrix\n", m > "/dev/stderr"
                    bad = 1
                }
            }
            if (bad) exit 1
        }
    ' <<< "$actual_specs"
    printf 'Verified qualify matrix covers all %d workspace members\n' \
        "$(wc -l <<< "$expected_members")"
}

# The qualify matrix entry names, one per line. Each "specs:" line must follow its entry's
# "- name: <plain-name>" line, with only blank or comment lines between; anything else
# fails, because deploy/publish-release.sh requires a "qualify (<name>)" job for each
# listed name and an omitted shard would go unchecked.
list_workflow_shards() {
    local workflow=${1:-.github/workflows/build-client-artifact.yml}
    awk '
        /^[[:space:]]*(#|$)/ { next }
        /^[[:space:]]*- name:/ {
            name = $0
            sub(/^[[:space:]]*- name:[[:space:]]*/, "", name)
            sub(/[[:space:]]*$/, "", name)
            next
        }
        /^[[:space:]]*(- )?specs:/ {
            if (name !~ /^[A-Za-z0-9][A-Za-z0-9._-]*$/) {
                printf "%s:%d: specs without a plain shard name before it\n", FILENAME, FNR > "/dev/stderr"
                bad = 1
            } else if (listed[name]++) {
                printf "%s:%d: duplicate shard name %s\n", FILENAME, FNR, name > "/dev/stderr"
                bad = 1
            } else {
                print name
            }
        }
        { name = "" }
        END { exit bad }
    ' "$workflow"
}

[[ ${BASH_SOURCE[0]} == "$0" ]] || return 0

if [[ "${1:-}" == "--list-shards" ]]; then
    list_workflow_shards "${2:-.github/workflows/build-client-artifact.yml}"
    exit
fi

if [[ "${1:-}" == "--verify-workflow" ]]; then
    verify_workflow_matrix "${2:-.github/workflows/build-client-artifact.yml}"
    exit 0
fi

HIRSEL=$(command -v -- "${HIRSEL:-hirsel}")

run_member_laws() {
    local spec=$1
    local member=$spec shard_idx="" shard_total=""
    if [[ "$spec" == *:* ]]; then
        member=${spec%%:*}
        local frac=${spec#*:}
        shard_idx=${frac%%/*}
        shard_total=${frac#*/}
        if [[ "$frac" != */* || ! "$shard_idx" =~ ^[1-9][0-9]*$ || ! "$shard_total" =~ ^[1-9][0-9]*$ ]] ||
           (( shard_idx < 1 || shard_idx > shard_total )); then
            printf 'Invalid shard specification: %s (expected <member>:<1..N>/<N>)\n' "$spec" >&2
            return 1
        fi
    fi

    local list_json list_status=0
    list_json=$(member_tests "$member" --list --json) || list_status=$?
    if (( list_status != 0 )); then
        printf '%s\n' "$list_json" >&2
        printf '%s qualification failed while listing tests\n' "$spec" >&2
        return 1
    fi

    local all_defs
    mapfile -t all_defs < <(
        jq -er '
            select(.v == 2 and .exit == 0 and .outcome.kind == "Listed") |
            [.result.tests[].definition] | unique | sort | .[]
        ' <<< "$list_json"
    )
    local total_defs=${#all_defs[@]}
    if (( total_defs == 0 )); then
        printf '%s qualification requires at least one test definition\n' "$spec" >&2
        return 1
    fi

    if [[ "$member" == "server" ]]; then
        if ! printf '%s\n' "${all_defs[@]}" | grep -Fxq "$LOOPBACK_SOAK"; then
            printf 'server test suite is missing required loopback soak %s\n' "$LOOPBACK_SOAK" >&2
            return 1
        fi
    fi

    local selected_defs=()
    local exact_args=()
    if [[ -n "$shard_idx" ]]; then
        local start=$(( (shard_idx - 1) * total_defs / shard_total ))
        local end=$(( shard_idx * total_defs / shard_total ))
        local i
        for (( i = start; i < end; i++ )); do
            selected_defs+=("${all_defs[i]}")
            exact_args+=(--exact "${all_defs[i]}")
        done
        if (( ${#selected_defs[@]} == 0 )); then
            printf '%s produced an empty shard (%d definitions / %d shards)\n' \
                "$spec" "$total_defs" "$shard_total" >&2
            return 1
        fi
    else
        selected_defs=("${all_defs[@]}")
    fi

    local require_soak=false
    if [[ "$member" == "server" ]] && printf '%s\n' "${selected_defs[@]}" | grep -Fxq "$LOOPBACK_SOAK"; then
        require_soak=true
    fi

    local expected_json
    expected_json=$(printf '%s\n' "${selected_defs[@]}" | jq -R . | jq -s .)

    local start_ts elapsed
    start_ts=$SECONDS
    printf '[%s] Qualifying %s (%d definitions, -j %s, --test-timeout %s)...\n' \
        "$(date -u +%H:%M:%S)" "$spec" "${#selected_defs[@]}" "$JOBS" "$TEST_TIMEOUT"

    local report result=0
    report=$(member_tests "$member" "${exact_args[@]}" \
        --release --rerun --fail-fast -j "$JOBS" --test-timeout "$TEST_TIMEOUT" --json) || result=$?
    elapsed=$(( SECONDS - start_ts ))

    local summary_line
    if (( result != 0 )) || ! summary_line=$(
        jq -er \
            --arg spec "$spec" \
            --argjson expected "$expected_json" \
            --argjson require_soak "$require_soak" \
            --arg soak "$LOOPBACK_SOAK" '
            select(.v == 2 and .exit == 0 and .outcome.kind == "Passed") |
            .result |
            select(
                .passed == true and
                (.tests | length) >= ($expected | length) and
                .summary == {passed: (.tests | length), failed: 0, timed_out: 0, incomplete: 0, cached: 0, not_run: 0} and
                all(.tests[]; .passed == true and .source == "executed")
            ) |
            ([.tests[].definition] | unique) as $ran |
            select(all($expected[]; . as $def | ($ran | index($def)) != null)) |
            select(($require_soak | not) or (($ran | index($soak)) != null)) |
            "\($spec) qualification: \(.summary.passed) fresh passing cases"
        ' <<< "$report"
    ); then
        if jq -e '.result.tests' >/dev/null 2>&1 <<< "$report"; then
            jq -r '
                .result.tests[] |
                select(.passed != true or .source != "executed") |
                if .not_run == true then "NOT RUN \(.definition): --fail-fast after an earlier failure"
                else "FAIL \(.definition) passed=\(.passed) source=\(.source) timed_out=\(.timed_out // false)"
                end
            ' <<< "$report" >&2
        fi
        printf '%s\n' "$report" >&2
        printf '[%s] %s qualification FAILED after %ds (requires fresh passing test verdicts)\n' \
            "$(date -u +%H:%M:%S)" "$spec" "$elapsed" >&2
        return 1
    fi

    printf '[%s] %s (%ds)\n' "$(date -u +%H:%M:%S)" "$summary_line" "$elapsed"
}

specs=("$@")
if (( ${#specs[@]} == 0 )); then
    members=$(workspace_members) || {
        printf 'Cannot discover a nonempty workspace of distinct member directories in hirsel.hdata\n' >&2
        exit 1
    }
    mapfile -t specs <<< "$members"
fi

release_sha=$(git rev-parse HEAD)
printf 'Qualifying release source %s (%d target(s), -j %s, --test-timeout %s)\n' \
    "$release_sha" "${#specs[@]}" "$JOBS" "$TEST_TIMEOUT"

status=0
for spec in "${specs[@]}"; do
    run_member_laws "$spec" || status=1
done
exit "$status"
