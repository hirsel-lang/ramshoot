#!/usr/bin/env bash
# Laws for the release helpers, run against stub gh and git commands. Nothing here
# reaches GitHub.
#
#   bash deploy/test-release-helpers.sh
#
# 1. The qualify matrix guard refuses a workflow that drops a workspace member, the
#    bug a shard split risks.
# 2. publish-release.sh publishes only when every qualify shard of the workflow at the
#    built commit and both builds ran and passed. The builds run beside qualification,
#    so GitHub reports a run successful even when its qualify jobs were skipped or absent.
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
failures=0

pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; failures=$((failures + 1)); }

# --- 1. matrix guard -------------------------------------------------------------
workflow="$root/.github/workflows/build-client-artifact.yml"
if (cd "$root" && bash deploy/qualify-release.sh --verify-workflow "$workflow") >/dev/null; then
    pass 'current workflow covers every workspace member'
else
    fail 'current workflow covers every workspace member'
fi
grep -v '^ *specs: "fleet_control"$' "$workflow" > "$work/dropped.yml"
if ! cmp -s "$workflow" "$work/dropped.yml" &&
   ! (cd "$root" && bash deploy/qualify-release.sh --verify-workflow "$work/dropped.yml") 2>/dev/null; then
    pass 'a workflow without fleet_control is refused'
else
    fail 'a workflow without fleet_control is refused'
fi

# --list-shards feeds the publish gate, so it must name every entry that has specs,
# and fail rather than omit one it cannot attribute.
list_shards() { bash "$root/deploy/qualify-release.sh" --list-shards "$1"; }
expected_shards=$(list_shards "$workflow")
awk '{ print } /^ *- name: server-app$/ { print "            # note"; print "" }' "$workflow" > "$work/spaced.yml"
if [[ $(grep -c '^ *specs:' "$workflow") == "$(wc -l <<< "$expected_shards")" ]] &&
   ! cmp -s "$workflow" "$work/spaced.yml" &&
   [[ $(list_shards "$work/spaced.yml") == "$expected_shards" ]]; then
    pass 'a comment or blank line between name and specs keeps the shard'
else
    fail 'a comment or blank line between name and specs keeps the shard'
fi
sed 's/^\( *\)- name: server-app$/\1- label: server-app/' "$workflow" > "$work/unnamed.yml"
if ! cmp -s "$workflow" "$work/unnamed.yml" && ! list_shards "$work/unnamed.yml" >/dev/null 2>&1; then
    pass 'specs without a shard name fail the listing'
else
    fail 'specs without a shard name fail the listing'
fi

# --- 2. publish gate ---------------------------------------------------------------
sha=0123456789abcdef0123456789abcdef01234567
tag=v9.9.9-test
mkdir -p "$work/bin"

# Two bundles carrying $tag and a disk image, as "gh run download" leaves them.
make_artifacts() {
    local out=$1 name
    for name in ramshoot-linux-x86_64 ramshoot-macos-arm64; do
        local src="$work/src/$name"
        rm -rf "$src"
        if [[ $name == ramshoot-linux-x86_64 ]]; then
            mkdir -p "$src/$name"
            printf '%s\n' "$tag" > "$src/$name/VERSION"
        else
            mkdir -p "$src/$name/Ramshoot.app/Contents/Resources"
            printf '%s\n' "$tag" > "$src/$name/Ramshoot.app/Contents/Resources/VERSION"
        fi
        mkdir -p "$out/$name"
        tar -czf "$out/$name/$name.tar.gz" -C "$src" "$name"
    done
    printf 'dmg' > "$out/ramshoot-macos-arm64/ramshoot-macos-arm64.dmg"
}

cat > "$work/bin/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$STUB_LOG"
case "$1 $2" in
    "run view")
        if [[ " $* " == *" --json jobs "* ]]; then
            cat "$STUB_JOBS"
        else
            printf 'Build_Ramshoot_playtest_artifact success %s\n' "$STUB_SHA"
        fi ;;
    "api -H") cat "$STUB_WORKFLOW" ;;
    "run download")
        dir=${*: -1}
        [[ $dir == /* && ${*: -2:1} == --dir ]] || { printf 'unexpected gh %s\n' "$*" >&2; exit 99; }
        bash -c 'source "$1"; make_artifacts "$2"' _ "$STUB_HELPERS" "$dir" ;;
    "release view") exit 1 ;;
    "release create") printf 'created\n' > "$STUB_CREATED" ;;
    *) printf 'unexpected gh %s\n' "$*" >&2; exit 99 ;;
esac
SH
cat > "$work/bin/git" <<'SH'
#!/usr/bin/env bash
[[ $1 == ls-remote ]] || { printf 'unexpected git %s\n' "$*" >&2; exit 99; }
SH
chmod +x "$work/bin/gh" "$work/bin/git"
declare -f make_artifacts > "$work/helpers.sh"
printf 'tag=%q\nwork=%q\n' "$tag" "$work" >> "$work/helpers.sh"

# Jobs as "gh run view --json jobs --jq" prints them: conclusion<TAB>name.
all_jobs() {
    bash "$root/deploy/qualify-release.sh" --list-shards "$workflow" |
        while IFS= read -r shard; do printf 'success\tqualify (%s)\n' "$shard"; done
    printf 'success\tbuild (ubuntu-latest)\nsuccess\tbuild (macos-26)\n'
}

# publish <case> <jobs file>: exit status of publish-release.sh against the stubs.
publish() {
    rm -f "$work/created"
    : > "$work/gh.log"
    PATH="$work/bin:$PATH" STUB_LOG="$work/gh.log" STUB_JOBS=$2 STUB_SHA=$sha \
        STUB_WORKFLOW="$workflow" STUB_HELPERS="$work/helpers.sh" STUB_CREATED="$work/created" \
        bash "$root/deploy/publish-release.sh" "$tag" 1 > "$work/$1.out" 2>&1
}

expect_refused() {
    local name=$1 jobs=$2
    if ! publish "$name" "$jobs" && [[ ! -e $work/created ]] &&
       ! grep -q '^run download' "$work/gh.log"; then
        pass "refused: $name"
    else
        fail "refused: $name"; cat "$work/$name.out" >&2
    fi
}

all_jobs > "$work/jobs-good"
if publish good "$work/jobs-good" && [[ -e $work/created ]]; then
    pass 'published: every shard and both builds succeeded'
else
    fail 'published: every shard and both builds succeeded'; cat "$work/good.out" >&2
fi

grep -v 'qualify (server-app)' "$work/jobs-good" > "$work/jobs-unnamed"
good_workflow=$workflow
workflow="$work/unnamed.yml"
expect_refused 'the workflow at the built commit has an unnamed shard' "$work/jobs-unnamed"
workflow=$good_workflow

grep -v 'qualify (fleet-control)' "$work/jobs-good" > "$work/jobs-missing"
expect_refused 'a qualify shard is absent' "$work/jobs-missing"

sed 's/^success\tqualify (server-app)$/skipped\tqualify (server-app)/' "$work/jobs-good" > "$work/jobs-skipped"
expect_refused 'a qualify shard was skipped' "$work/jobs-skipped"

# --- 3. release matrix -------------------------------------------------------------
# GitHub's fail-fast cancels running and queued jobs only within one matrix, so the shards
# and builds share a matrix. Expanded with GitHub's include rules for both build_macos
# values, it must give exactly the jobs the publish gate requires, under fail-fast.
matrix_jobs() {
    python3 - "$1" "$2" <<'PY'
import json, re, sys, yaml

workflow = yaml.safe_load(open(sys.argv[1]))
inputs = {"build_macos": sys.argv[2] == "true"}
jobs = []
for job in workflow["jobs"].values():
    strategy = job.get("strategy", {})
    matrix = dict(strategy.get("matrix", {}))
    include = matrix.pop("include", [])
    assert "exclude" not in matrix, "exclude is not modelled"
    assert strategy.get("fail-fast", True) is True, "fail-fast is off"
    assert "continue-on-error" not in job, "continue-on-error hides failures"
    def value(v):
        if isinstance(v, list):
            return v
        m = re.fullmatch(r"\$\{\{ fromJSON\(inputs\.(\w+) && '([^']*)' \|\| '([^']*)'\) \}\}", v)
        assert m, f"unmodelled matrix value {v!r}"
        return json.loads(m[2] if inputs[m[1]] else m[3])
    combos = [{}]
    for key, values in matrix.items():
        combos = [dict(c, **{key: v}) for c in combos for v in value(values)]
    originals = [dict(c) for c in combos]
    for row in include:
        targets = [i for i, o in enumerate(originals)
                   if all(o.get(k, v) == v for k, v in row.items())]
        if targets:
            for i in targets:
                combos[i].update(row)
        else:
            combos.append(dict(row))
    for combo in combos:
        name = re.sub(r"\$\{\{ matrix\.(\w+) \}\}", lambda m: str(combo.get(m[1], "")),
                      job.get("name", ""))
        assert "${{" not in name, f"unmodelled job name {name!r}"
        jobs.append(name)
print("\n".join(sorted(jobs)))
PY
}
required_jobs() {
    { list_shards "$workflow" | sed 's/.*/qualify (&)/'; printf 'build (ubuntu-latest)\n'
      [[ $1 == true ]] && printf 'build (macos-26)\n'; } | LC_ALL=C sort
}
for macos in true false; do
    if got=$(matrix_jobs "$workflow" "$macos") && [[ $got == "$(required_jobs "$macos")" ]]; then
        pass "build_macos=$macos expands to every shard and build in one fail-fast matrix"
    else
        fail "build_macos=$macos expands to every shard and build in one fail-fast matrix"
    fi
done

# --- 4. listing after a registry rate limit ------------------------------------------
# A shard that drew HTTP 429 from the package registry while listing (nothing executed)
# lists once more after a bounded pause. Nothing else is retried, and laws run once.
qbin="$work/qbin"
mkdir -p "$qbin"
cat > "$qbin/hirsel" <<'SH'
#!/usr/bin/env bash
if [[ " $* " == *" --list "* ]]; then kind=list; else kind=run; fi
printf '%s\n' "$kind" >> "$STUB_CALLS"
[[ $kind == run ]] && printf '%s\n' "$*" >> "$STUB_CALLS.argv"
n=$(grep -cx "$kind" "$STUB_CALLS")
[[ -e $STUB_REPLIES/$kind.$n ]] || { printf 'unexpected %s call %s\n' "$kind" "$n" >&2; exit 98; }
cat "$STUB_REPLIES/$kind.$n"
exit "$(cat "$STUB_REPLIES/$kind.$n.rc")"
SH
cat > "$qbin/sleep" <<'SH'
#!/usr/bin/env bash
printf 'sleep %s\n' "$*" >> "$STUB_CALLS"
SH
chmod +x "$qbin/hirsel" "$qbin/sleep"

# The refusal run 49623076048 printed for client_core.
rate_limited='{"v":2,"command":"test","contract":"execute","exit":2,"exit_class":"invalid","outcome":{"kind":"Invalid","effect":"none"},"result":null,"diagnostics":[{"severity":"error","kind":"input","code":"invalid_input","message":"fetching https://pkg.hirsel.ai/c/77037e65b0bf095eeb855b3bfd626804955f98942ec193c8ba220acd574753b3.zst: HTTP 429","field":"arguments"}],"error":{"code":"invalid_input","exit_class":"invalid","message":"fetching https://pkg.hirsel.ai/c/77037e65b0bf095eeb855b3bfd626804955f98942ec193c8ba220acd574753b3.zst: HTTP 429","retry":{"kind":"none"},"field":"arguments"},"next":[]}'
listed='{"v":2,"exit":0,"outcome":{"kind":"Listed"},"result":{"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a"}]}}'
passed='{"v":2,"exit":0,"outcome":{"kind":"Passed"},"result":{"passed":true,"summary":{"passed":1,"failed":0,"timed_out":0,"cached":0,"not_run":0},"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a","passed":true,"source":"executed"}]}}'
# The --fail-fast report shape 19b2b163 prints when the first law fails and the second never starts.
fail_fast='{"v":2,"exit":1,"outcome":{"kind":"Refused"},"result":{"passed":false,"summary":{"passed":0,"failed":1,"timed_out":0,"cached":0,"not_run":1},"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a","passed":false,"source":"executed"},{"definition":"ramshoot.ai/client_core@0/client_core/law_b","engine":"vm","passed":false,"not_run":true,"source":null}]}}'
law_failed='{"v":2,"exit":1,"outcome":{"kind":"Failed"},"result":{"passed":false,"summary":{"passed":0,"failed":1,"timed_out":0,"cached":0,"not_run":0},"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a","passed":false,"source":"executed"}]}}'
with_message() { jq -c --arg m "$2" '.error.message = $m | .diagnostics[0].message = $m' <<< "$1"; }
rate_message=$(jq -r .error.message <<< "$rate_limited")

# qualify <case> <reply rc> ...: replies in order, list replies before run replies.
qualify() {
    local name=$1 dir="$work/q-$1" reply rc kind n
    shift
    rm -rf "$dir"
    mkdir -p "$dir"
    while (( $# )); do
        kind=$1 reply=$2 rc=$3
        shift 3
        n=$(( $(find "$dir" -name "$kind.*.rc" | wc -l) + 1 ))
        printf '%s\n' "$reply" > "$dir/$kind.$n"
        printf '%s\n' "$rc" > "$dir/$kind.$n.rc"
    done
    : > "$dir/calls"
    (cd "$root" && HIRSEL="$qbin/hirsel" PATH="$qbin:$PATH" STUB_CALLS="$dir/calls" \
        STUB_REPLIES="$dir" QUALIFY_JOBS=1 bash deploy/qualify-release.sh client_core) \
        > "$dir/out" 2>&1
}
calls() { paste -sd' ' "$work/q-$1/calls"; }

if qualify retried list "$rate_limited" 2 list "$listed" 0 run "$passed" 0 &&
   [[ $(calls retried) =~ ^list\ sleep\ (1[0-9]|20)\ list\ run$ ]]; then
    pass 'a registry 429 while listing is listed once more after a short pause'
else
    fail 'a registry 429 while listing is listed once more after a short pause'; cat "$work/q-retried/out" >&2
fi
if ! qualify exhausted list "$rate_limited" 2 list "$rate_limited" 2 &&
   [[ $(calls exhausted) =~ ^list\ sleep\ [0-9]+\ list$ ]]; then
    pass 'a second registry 429 fails qualification without running laws'
else
    fail 'a second registry 429 fails qualification without running laws'
fi
asked=$(jq -c '.error.retry = {kind: "after", after_seconds: 45}' <<< "$rate_limited")
if qualify asked list "$asked" 2 list "$listed" 0 run "$passed" 0 &&
   [[ $(calls asked) == 'list sleep 45 list run' ]]; then
    pass 'a registry retry delay up to 60 s is honored'
else
    fail 'a registry retry delay up to 60 s is honored'
fi
not_retried=(
    "too-long:$(jq -c '.error.retry = {kind: "after", after_seconds: 3600}' <<< "$rate_limited")"
    "other-host:$(with_message "$rate_limited" "${rate_message/pkg.hirsel.ai/pkg.example.invalid}")"
    "other-path:$(with_message "$rate_limited" "${rate_message/\/c\//\/i\/}")"
    "other-status:$(with_message "$rate_limited" "${rate_message/HTTP 429/HTTP 503}")"
    "forbidden:$(with_message "$rate_limited" "${rate_message/HTTP 429/HTTP 403}")"
    "suffix:$(with_message "$rate_limited" "$rate_message (after 3 attempts)")"
    "effect:$(jq -c '.outcome.effect = "partial"' <<< "$rate_limited")"
    "second-diagnostic:$(jq -c '.diagnostics += .diagnostics' <<< "$rate_limited")"
    "two-reports:$rate_limited$rate_limited"
    'not-json:Killed'
)
for variant in "${not_retried[@]}"; do
    label=${variant%%:*}
    if ! qualify "$label" list "${variant#*:}" 2 list "$listed" 0 run "$passed" 0 &&
       [[ $(calls "$label") == list ]]; then
        pass "listing is not retried: $label"
    else
        fail "listing is not retried: $label"
    fi
done
if ! qualify law-failed list "$listed" 0 run "$law_failed" 1 && [[ $(calls law-failed) == 'list run' ]]; then
    pass 'a failing law fails qualification after one run'
else
    fail 'a failing law fails qualification after one run'
fi
law_flags=" $(cat "$work/q-law-failed/calls.argv") "
if [[ $law_flags == *' --release '* && $law_flags == *' --locked '* &&
      $law_flags == *' --rerun '* && $law_flags == *' --fail-fast '* ]]; then
    pass 'laws run released, locked, rerun and fail-fast'
else
    fail 'laws run released, locked, rerun and fail-fast'; printf '%s\n' "$law_flags" >&2
fi
if ! qualify fail-fast list "$listed" 0 run "$fail_fast" 1 && [[ $(calls fail-fast) == 'list run' ]] &&
   grep -qx 'NOT RUN ramshoot.ai/client_core@0/client_core/law_b: --fail-fast after an earlier failure' \
       "$work/q-fail-fast/out"; then
    pass 'a law left unstarted by --fail-fast is named and fails qualification after one run'
else
    fail 'a law left unstarted by --fail-fast is named and fails qualification after one run'
    cat "$work/q-fail-fast/out" >&2
fi

if (( failures )); then
    printf '%d release helper law(s) failed\n' "$failures" >&2
    exit 1
fi
printf 'All release helper laws passed\n'
