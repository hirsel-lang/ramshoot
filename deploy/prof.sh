#!/usr/bin/env bash
# Manual Linux combat profile. Keep the release UDP correctness gate independent.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
hirsel=${HIRSEL:-hirsel}
store=${PACKAGE_STORE:-.store}
mode=profile
if [[ ${1:-} == --soak ]]; then
    mode=soak
    shift
fi
if [[ $# != 1 || $1 == -* ]]; then
    echo "usage: deploy/prof.sh [--soak] NEW_OUTPUT_DIRECTORY" >&2
    exit 2
fi
out=$1
mkdir -- "$out"
args=(--bind 127.0.0.1:0 --bots 253 --tick-hz 120 --shards 8 --seed 14145 --max-ticks 2400)
{
    git rev-parse HEAD
    git status --short --untracked-files=no
    "$hirsel" --version
    uname -a
    grep Cpus_allowed_list /proc/self/status
    printf 'mode=%s\n' "$mode"
    printf 'shield=%s\n' "${SHIELD:-unverified}"
    printf 'server_app %s\n' "${args[*]}"
} > "$out/context.txt"

if [[ $mode == soak ]]; then
    "$hirsel" run server_app --frozen --package-store "$store" --release -- "${args[@]}" 2>&1 | tee "$out/run.log"
else
    "$hirsel" prof run server_app --package-store "$store" --release --set host.prof.stack_bytes=65408 \
        --out "$out/server.hprof" -- "${args[@]}" 2>&1 | tee "$out/run.log"
    "$hirsel" prof summary "$out/server.hprof" --json > "$out/summary.json"
    "$hirsel" prof top "$out/server.hprof" --by inclusive > "$out/inclusive.txt"
fi

# Each status row covers one second. Never average those p99s into a run percentile.
awk '
    /^tick=/ {
        for (i = 1; i <= NF; i++) {
            split($i, f, "=")
            value[f[1]] = f[2] + 0
        }
        samples += value["samples"]
        if (value["bots"] != 253 || value["tick"] != samples || value["samples"] != 120) bad = 1
        misses += value["overruns"]
        if (value["max_lateness_ns"] > late) late = value["max_lateness_ns"]
        carves = value["carves"]
        delete value
    }
    END {
        printf "ticks=%d overruns=%d max_lateness_ns=%.0f carves=%d\n", samples, misses, late, carves
        if (bad || samples != 2400 || !carves) {
            print "Incomplete combat workload. Inspect run.log." > "/dev/stderr"
            exit 1
        }
    }
' "$out/run.log" | tee "$out/workload.txt"
if [[ $mode == profile ]] && ! jq -e '.result.quality.verdict == "healthy"' "$out/summary.json" >/dev/null; then
    echo "Profile quality check failed. Inspect $out/summary.json before comparing." >&2
    exit 1
fi
