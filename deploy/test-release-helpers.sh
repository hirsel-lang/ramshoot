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
for shard_spec in server_app:1/2 server_app:2/2; do
    slug=${shard_spec//[:\/]/-}
    grep -v "^ *specs: \"$shard_spec\"\$" "$workflow" > "$work/missing-$slug.yml"
    if ! cmp -s "$workflow" "$work/missing-$slug.yml" &&
       ! (cd "$root" && bash deploy/qualify-release.sh --verify-workflow "$work/missing-$slug.yml") 2>/dev/null; then
        pass "a workflow missing $shard_spec is refused"
    else
        fail "a workflow missing $shard_spec is refused"
    fi
done
awk '{ print } /^ *specs: "server_app:1\/2"$/ { print "            kind: qualify"; print "          - name: server-app-dup"; print "            specs: \"server_app:1/2\"" }' "$workflow" > "$work/dup-spec.yml"
if ! cmp -s "$workflow" "$work/dup-spec.yml" &&
   ! (cd "$root" && bash deploy/qualify-release.sh --verify-workflow "$work/dup-spec.yml") 2>/dev/null; then
    pass 'a workflow with a duplicate server_app shard spec is refused'
else
    fail 'a workflow with a duplicate server_app shard spec is refused'
fi

# --list-shards feeds the publish gate, so it must name every entry that has specs,
# and fail rather than omit one it cannot attribute.
list_shards() { bash "$root/deploy/qualify-release.sh" --list-shards "$1"; }
expected_shards=$(list_shards "$workflow")
awk '{ print } /^ *- name: server-app-1$/ { print "            # note"; print "" }' "$workflow" > "$work/spaced.yml"
if [[ $(grep -c '^ *specs:' "$workflow") == "$(wc -l <<< "$expected_shards")" ]] &&
   ! cmp -s "$workflow" "$work/spaced.yml" &&
   [[ $(list_shards "$work/spaced.yml") == "$expected_shards" ]]; then
    pass 'a comment or blank line between name and specs keeps the shard'
else
    fail 'a comment or blank line between name and specs keeps the shard'
fi
sed 's/^\( *\)- name: server-app-1$/\1- label: server-app-1/' "$workflow" > "$work/unnamed.yml"
if ! cmp -s "$workflow" "$work/unnamed.yml" && ! list_shards "$work/unnamed.yml" >/dev/null 2>&1; then
    pass 'specs without a shard name fail the listing'
else
    fail 'specs without a shard name fail the listing'
fi
sed 's/^\( *\)- name: server-app-2$/\1- name: server-app-1/' "$workflow" > "$work/dup-name.yml"
if ! cmp -s "$workflow" "$work/dup-name.yml" && ! list_shards "$work/dup-name.yml" >/dev/null 2>&1; then
    pass 'duplicate shard names fail the listing'
else
    fail 'duplicate shard names fail the listing'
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

grep -v 'qualify (server-app-1)' "$work/jobs-good" > "$work/jobs-unnamed"
good_workflow=$workflow
workflow="$work/unnamed.yml"
expect_refused 'the workflow at the built commit has an unnamed shard' "$work/jobs-unnamed"
workflow=$good_workflow

grep -v 'qualify (fleet-control)' "$work/jobs-good" > "$work/jobs-missing"
expect_refused 'a qualify shard is absent' "$work/jobs-missing"

for shard in server-app-1 server-app-2; do
    grep -v "qualify ($shard)" "$work/jobs-good" > "$work/jobs-missing-$shard"
    if ! cmp -s "$work/jobs-good" "$work/jobs-missing-$shard"; then
        expect_refused "$shard shard is absent" "$work/jobs-missing-$shard"
    else
        fail "$shard shard present in jobs-good"
    fi
done

{ cat "$work/jobs-good"; printf 'success\tqualify (server-app-1)\n'; } > "$work/jobs-dup"
expect_refused 'a qualify shard is duplicated' "$work/jobs-dup"

sed 's/^success\tqualify (server-app-1)$/skipped\tqualify (server-app-1)/' "$work/jobs-good" > "$work/jobs-skipped"
if ! cmp -s "$work/jobs-good" "$work/jobs-skipped"; then
    expect_refused 'a qualify shard was skipped' "$work/jobs-skipped"
else
    fail 'server-app-1 shard present in jobs-good for skipped test'
fi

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

# --- 5. signed compile cache ---------------------------------------------------------
# Only main's writer signs, the key never reaches argv or outlives the step, a key that is
# not the named builder writes nothing, readers trust that builder alone, and a restored
# depot that is not a bounded export of it is discarded before Hirsel reads it.
cbin="$work/cbin"
mkdir -p "$cbin"
cat > "$cbin/hirsel" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$STUB_ARGV"
cfg="$XDG_CONFIG_HOME/hirsel/config.hcfg"
id=$(printf 'b%.0s' {1..64})
case "$1 $2" in
    "cache info")
        grep -qF "trusted: [\"$STUB_PUB\"]" "$cfg" || id=$(printf 'c%.0s' {1..64})
        signer=null
        if key=$(sed -n 's/.*signing_key: Some("\(.*\)").*/\1/p' "$cfg") && [[ -n $key ]]; then
            [[ $(cat "$key") == good-key ]] && signer="\"$id\"" || signer="\"$(printf 'd%.0s' {1..64})\""
        fi
        printf '{"v":2,"exit":0,"result":{"export_key":"hirsel-hpack-53-c0-k1","restore_prefix":"hirsel-hpack-53-c0-","signer":%s,"trusted_builders":["%s"]}}\n' "$signer" "$id" ;;
    "cache export")
        [[ $STUB_EXPORT == empty ]] && exit 0
        mkdir -p "$3/m/p" "$3/m/c/$id"
        printf pack > "$3/m/p/$(printf 'e%.0s' {1..64})"
        printf cat > "$3/m/c/$id/$(printf 'f%.0s' {1..64})" ;;
    "test "*) printf '{"v":2,"exit":0,"outcome":{"kind":"Linked"}}\n' ;;
    *) exit 97 ;;
esac
SH
chmod +x "$cbin/hirsel"
pub=$(printf 'a%.0s' {1..64})
builder=$(printf 'b%.0s' {1..64})
good_b64=$(printf good-key | base64)
# cache <case> <command> [VAR=value...]: runs release-cache.sh like its workflow step.
cache() {
    local name=$1 cmd=$2 dir="$work/c-$1"
    shift 2
    mkdir -p "$dir/tmp"
    : > "$dir/argv"
    touch "$dir/out" "$dir/summary"
    (cd "$root" && env HIRSEL="$cbin/hirsel" STUB_ARGV="$dir/argv" STUB_PUB="$pub" STUB_EXPORT=full \
        RAMSHOOT_CACHE_ROOT="$dir/root" RUNNER_TEMP="$dir/tmp" GITHUB_OUTPUT="$dir/out" \
        GITHUB_STEP_SUMMARY="$dir/summary" RUNNER_OS=Linux RUNNER_ARCH=X64 GITHUB_RUN_ID=7 \
        GITHUB_RUN_ATTEMPT=1 GITHUB_REPOSITORY=hirsel-lang/ramshoot GITHUB_EVENT_NAME=workflow_dispatch \
        GITHUB_REF=refs/heads/main CACHE_ROW=fleet-control CACHE_PUBLIC_KEY="$pub" CACHE_TRUSTED="$builder" \
        CACHE_EXPORT_KEY=hirsel-hpack-53-c0-k1 QUALIFY_SPECS=fleet_control CACHE_MATCHED_KEY=restored \
        "$@" bash deploy/release-cache.sh "$cmd") > "$dir/log" 2>&1
}
out() { sed -n "s/^$2=//p" "$work/c-$1/out" | tail -1; }

if cache reader configure && [[ $(out reader enabled) == true ]] &&
   grep -qF "trusted: [\"$pub\"]," "$work/c-reader/root/reader/hirsel/config.hcfg" &&
   grep -qxF '        signing_key: None,' "$work/c-reader/root/reader/hirsel/config.hcfg" &&
   grep -qxF '        trusted_testers: [],' "$work/c-reader/root/reader/hirsel/config.hcfg" &&
   grep -qxF '        trusted_checkers: [],' "$work/c-reader/root/reader/hirsel/config.hcfg"; then
    pass 'readers trust only the named builder and hold no signing key'
else
    fail 'readers trust only the named builder and hold no signing key'; cat "$work/c-reader/log" >&2
fi
if cache injected configure CACHE_PUBLIC_KEY="$pub\"], trusted_testers: [\"$pub" &&
   [[ $(out injected enabled) == false && ! -e $work/c-injected/root/reader ]]; then
    pass 'a malformed public key turns the cache off'
else
    fail 'a malformed public key turns the cache off'
fi
for ref in refs/heads/feature refs/pull/1/merge; do
    if ! cache "ref-${ref//\//-}" sign CACHE_SIGNING_KEY_B64="$good_b64" GITHUB_REF="$ref" &&
       [[ ! -s $work/c-ref-${ref//\//-}/argv ]]; then
        pass "$ref cannot sign the compile cache"
    else
        fail "$ref cannot sign the compile cache"
    fi
done
if cache signed sign CACHE_SIGNING_KEY_B64="$good_b64" && [[ $(out signed saved) == true ]] &&
   grep -q -- '--link-only' "$work/c-signed/argv" &&
   ! grep -qF -e "$good_b64" -e good-key "$work/c-signed/argv" &&
   [[ -z $(ls -A "$work/c-signed/tmp") ]]; then
    pass 'main signs a link-only build without the key in argv or on disk afterwards'
else
    fail 'main signs a link-only build without the key in argv or on disk afterwards'; cat "$work/c-signed/log" >&2
fi
if cache impostor sign CACHE_SIGNING_KEY_B64="$(printf other-key | base64)" &&
   [[ $(out impostor saved) == false ]] && ! grep -q -- '--link-only' "$work/c-impostor/argv" &&
   [[ -z $(ls -A "$work/c-impostor/tmp") ]]; then
    pass 'a key that is not the named builder writes nothing'
else
    fail 'a key that is not the named builder writes nothing'
fi
if cache unbounded sign CACHE_SIGNING_KEY_B64="$good_b64" STUB_EXPORT=empty &&
   [[ $(out unbounded saved) == false ]]; then
    pass 'an export the byte bound left empty is not saved'
else
    fail 'an export the byte bound left empty is not saved'
fi

# restored <case> [VAR=value...] < setup: a sound export, altered by the setup commands.
restored() {
    local name=$1 depot="$work/c-$1/root/depot"
    shift
    mkdir -p "$depot/m/p" "$depot/m/c/$builder"
    printf pack > "$depot/m/p/$(printf 'e%.0s' {1..64})"
    printf cat > "$depot/m/c/$builder/$(printf 'f%.0s' {1..64})"
    (cd "$depot" && bash -e)
    cache "$name" check "$@"
}
if restored sound <<< ':' && [[ -n $(ls -A "$work/c-sound/root/depot") ]]; then
    pass 'a sound restored depot is kept'
else
    fail 'a sound restored depot is kept'
fi
discarded=(
    "stray:printf x > m/p/notes"
    "untrusted:mkdir m/c/$(printf 'c%.0s' {1..64}) && printf cat > m/c/$(printf 'c%.0s' {1..64})/$(printf 'f%.0s' {1..64})"
    "symlink:ln -s /etc/passwd m/p/$(printf '0%.0s' {1..64})"
    "packless:rm m/p/*"
)
for variant in "${discarded[@]}"; do
    label=${variant%%:*}
    if restored "$label" <<< "${variant#*:}" && [[ -z $(ls -A "$work/c-$label/root/depot") ]]; then
        pass "a restored depot is discarded: $label"
    else
        fail "a restored depot is discarded: $label"
    fi
done
if restored oversized RAMSHOOT_CACHE_MAX_BYTES=4 <<< ':' && [[ -z $(ls -A "$work/c-oversized/root/depot") ]]; then
    pass 'a restored depot is discarded: oversized'
else
    fail 'a restored depot is discarded: oversized'
fi

if (( failures )); then
    printf '%d release helper law(s) failed\n' "$failures" >&2
    exit 1
fi
printf 'All release helper laws passed\n'
