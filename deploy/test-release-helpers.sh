#!/usr/bin/env bash
# Laws for the release helpers. The matrix tool uses locked packages. Publishing
# runs against stub gh and git commands.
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

# Only the live test listings require a populated package store.
if [[ ${1:-} == --workspace ]]; then
    HIRSEL=${HIRSEL:-hirsel}
    source "$root/deploy/qualify-release.sh"
    verify_workflow_matrix
    for def in client_audio@0/client_audio/law_category_slider_scales_only_its_own_sounds \
               client_app@0/main/law_settings_music_level_sets_the_music_bus_gain \
               game_rules@0/game_rules/law_wave_ballot_catalog; do
        if member_tests "${def%%@*}" --list --json --exact "ramshoot.ai/$def" > "$work/list" &&
           jq -e --arg def "ramshoot.ai/$def" '
               .exit == 0 and .outcome.kind == "Listed" and
               ([.result.tests[].definition] | unique) == [$def]
           ' "$work/list" >/dev/null; then
            pass "$def"
        else
            fail "$def"
            head -c 1000 "$work/list" >&2
        fi
    done
else

# The package-store action fetches every tracked lock from the checkout root.
git -C "$root" ls-files -z -- 'hirsel.lock' '*/hirsel.lock' > "$work/locks"
while IFS= read -r -d '' lock; do
    manifest=${lock%.lock}.hdata
    if (cd "$root" && "${HIRSEL:-hirsel}" config export "$manifest" --json) < /dev/null |
        jq -e '.exit == 0 and .result.root == "pkg_v1.Workspace"' >/dev/null; then
        pass "$lock has its own workspace"
    else
        fail "$lock needs a workspace at $manifest for locked fetches"
    fi
    # --workspace-root selects a Package. Build and run nested Workspaces from inside them.
    if [[ $lock == */hirsel.lock ]]; then
        tool=${lock%/hirsel.lock}
        if git -C "$root" grep -nF -e "hirsel build $tool " -e "hirsel run $tool " \
            -e "--workspace-root $tool" -- .github/workflows 'tools/*/README.md'; then
            fail "build and run $tool from its own workspace"
        fi
    fi
done < "$work/locks"

# --- 1. matrix guard -------------------------------------------------------------
workflow="$root/.github/workflows/build-client-artifact.yml"
if (cd "$root" && bash deploy/qualify-release.sh --verify-workflow .github/workflows/build-client-artifact.yml); then
    pass 'current workflow covers every workspace member'
else
    fail 'current workflow covers every workspace member'
fi
if HIRSEL=false bash "$root/deploy/qualify-release.sh" --verify-workflow "$workflow" 2>/dev/null; then
    fail 'the matrix cannot be verified when workspace discovery fails'
else
    pass 'failed workspace discovery stops matrix verification'
fi
grep -v '^ *specs: "fleet_control"$' "$workflow" > "$work/dropped.yml"
if ! cmp -s "$workflow" "$work/dropped.yml" &&
   ! (cd "$root" && bash deploy/qualify-release.sh --verify-workflow "$work/dropped.yml") 2>/dev/null; then
    pass 'a workflow without fleet_control is refused'
else
    fail 'a workflow without fleet_control is refused'
fi
for member in scene_shaders tools/scene_assets; do
    dropped="$work/missing-${member##*/}.yml"
    awk -v member="$member" '/^ *specs:/ { sub(member " ", "") } { print }' "$workflow" > "$dropped"
    if ! cmp -s "$workflow" "$dropped" &&
       ! (cd "$root" && bash deploy/qualify-release.sh --verify-workflow "$dropped") 2>/dev/null; then
        pass "a render shard missing $member is refused"
    else
        fail "a render shard missing $member is refused"
    fi
done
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
    "release view") [[ $STUB_EXISTING == true ]] ;;
    "release create") printf 'created\n' > "$STUB_CREATED" ;;
    "release upload") printf 'uploaded\n' > "$STUB_CREATED" ;;
    *) printf 'unexpected gh %s\n' "$*" >&2; exit 99 ;;
esac
SH
cat > "$work/bin/git" <<'SH'
#!/usr/bin/env bash
[[ $1 == ls-remote ]] || { printf 'unexpected git %s\n' "$*" >&2; exit 99; }
if [[ $STUB_EXISTING == true ]]; then printf '%s\t%s\n' "$STUB_SHA" "$3"; fi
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

# publish <case> <jobs file> [publish arguments...]
publish() {
    local name=$1 jobs=$2
    shift 2
    if (( ! $# )); then set -- "$tag" 1; fi
    rm -f "$work/created"
    : > "$work/gh.log"
    PATH="$work/bin:$PATH" STUB_LOG="$work/gh.log" STUB_JOBS=$jobs STUB_SHA=$sha \
        STUB_EXISTING=${existing:-false} \
        STUB_WORKFLOW="$workflow" STUB_HELPERS="$work/helpers.sh" STUB_CREATED="$work/created" \
        bash "$root/deploy/publish-release.sh" "$@" > "$work/$name.out" 2>&1
}

expect_refused() {
    local name=$1 jobs=$2
    if ! publish "$name" "$jobs" "${@:3}" && [[ ! -e $work/created ]] &&
       ! grep -q '^run download' "$work/gh.log"; then
        pass "refused: $name"
    else
        fail "refused: $name"; cat "$work/$name.out" >&2
    fi
}

all_jobs > "$work/jobs-good"
if publish good "$work/jobs-good" && [[ -e $work/created ]] &&
   grep -q '^release create .* --latest ' "$work/gh.log" && ! grep -q -- '--prerelease' "$work/gh.log"; then
    pass 'published: every shard and both builds succeeded'
else
    fail 'published: every shard and both builds succeeded'; cat "$work/good.out" >&2
fi

notes="$work/playtest.md"
printf 'Playtest notes\n' > "$notes"
preview=(--prerelease "$tag" 1)
if publish preview "$work/jobs-good" "${preview[@]}" "$notes" &&
   grep -qx created "$work/created" &&
   grep -Fq -- "--target $sha --prerelease --latest=false --title Ramshoot $tag --notes-file $notes " "$work/gh.log" &&
   ! grep -qE ' --latest | --clobber ' "$work/gh.log"; then
    pass 'prerelease uses supplied notes without changing latest'
else
    fail 'prerelease uses supplied notes without changing latest'; cat "$work/preview.out" >&2
fi
expect_refused 'prerelease without notes' "$work/jobs-good" "${preview[@]}"
printf ' \n' > "$work/blank.md"
expect_refused 'prerelease with blank notes' "$work/jobs-good" "${preview[@]}" "$work/blank.md"
if ! existing=true publish collision "$work/jobs-good" "${preview[@]}" "$notes" &&
   grep -q 'Refusing to overwrite existing release' "$work/collision.out" &&
   ! grep -qE '^release (create|upload)' "$work/gh.log"; then
    pass 'prerelease refuses an existing release even at the same commit'
else
    fail 'prerelease refuses an existing release even at the same commit'
fi
if existing=true publish replace "$work/jobs-good" && grep -qx uploaded "$work/created" &&
   grep -q '^release upload .* --clobber ' "$work/gh.log"; then
    pass 'default mode still replaces assets at the same commit'
else
    fail 'default mode still replaces assets at the same commit'
fi

grep -v 'qualify (server-app-1)' "$work/jobs-good" > "$work/jobs-unnamed"
good_workflow=$workflow
workflow="$work/unnamed.yml"
expect_refused 'the workflow at the built commit has an unnamed shard' "$work/jobs-unnamed"
workflow=$good_workflow

grep -v 'qualify (fleet-control)' "$work/jobs-good" > "$work/jobs-missing"
expect_refused 'a qualify shard is absent' "$work/jobs-missing"
expect_refused 'a prerelease qualify shard is absent' "$work/jobs-missing" "${preview[@]}" "$notes"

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
    (cd "$root/tools/release_matrix" && "${HIRSEL:-hirsel}" run . --locked -- "$2") < "$1"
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

fi

# --- 4. law run -----------------------------------------------------------------------
# Any failure fails qualification after one run, and a law --fail-fast left unstarted is named.
qbin="$work/qbin"
mkdir -p "$qbin"
printf '%s\n' '#!/usr/bin/env bash' '[[ $* == "rev-parse HEAD" ]] && echo abc123' > "$qbin/git"
chmod +x "$qbin/git"
cat > "$qbin/hirsel" <<'SH'
#!/usr/bin/env bash
if [[ $* == 'config export hirsel.hdata --json' ]]; then
    kind=config
elif [[ " $* " == *" --list "* ]]; then kind=list; else kind=run; fi
printf '%s\n' "$kind" >> "$STUB_CALLS"
printf '%s\n' "$*" >> "$STUB_CALLS.argv"
n=$(grep -cx "$kind" "$STUB_CALLS")
[[ -e $STUB_REPLIES/$kind.$n ]] || { printf 'unexpected %s call %s\n' "$kind" "$n" >&2; exit 98; }
cat "$STUB_REPLIES/$kind.$n"
exit "$(cat "$STUB_REPLIES/$kind.$n.rc")"
SH
chmod +x "$qbin/hirsel"

listed='{"v":2,"exit":0,"outcome":{"kind":"Listed"},"result":{"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a"}]}}'
passed='{"v":2,"exit":0,"outcome":{"kind":"Passed"},"result":{"passed":true,"summary":{"passed":1,"failed":0,"timed_out":0,"incomplete":0,"cached":0,"not_run":0},"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a","passed":true,"source":"executed"}]}}'
# The --fail-fast report shape hirsel test prints when the first law fails and the second never starts.
fail_fast='{"v":2,"exit":1,"outcome":{"kind":"Refused"},"result":{"passed":false,"summary":{"passed":0,"failed":1,"timed_out":0,"incomplete":0,"cached":0,"not_run":1},"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a","passed":false,"source":"executed"},{"definition":"ramshoot.ai/client_core@0/client_core/law_b","passed":false,"engine":"direct","not_run":true}]}}'
law_failed='{"v":2,"exit":1,"outcome":{"kind":"Failed"},"result":{"passed":false,"summary":{"passed":0,"failed":1,"timed_out":0,"incomplete":0,"cached":0,"not_run":0},"tests":[{"definition":"ramshoot.ai/client_core@0/client_core/law_a","passed":false,"source":"executed"}]}}'

# qualify <case> <kind reply rc> ...: a config reply exercises default workspace discovery.
qualify() {
    local name=$1 dir="$work/q-$1" reply rc kind n
    shift
    local specs=(client_core)
    if [[ $1 == config ]]; then specs=(); fi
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
        STUB_REPLIES="$dir" QUALIFY_JOBS=4 bash deploy/qualify-release.sh "${specs[@]}") \
        > "$dir/out" 2>&1
}
calls() { paste -sd' ' "$work/q-$1/calls"; }

workspace='{"v":2,"exit":0,"result":{"root":"pkg_v1.Workspace","value":{"root_package":{"case":"None"},"members":["client_audio","client_app"]}}}'
pacing_workspace=$(jq '.result.value.members = ["client_app","server","client_core"]' <<< "$workspace")
soak=ramshoot.ai/server@0/server/law_3_254_bot_loopback_udp_soak
sample=ramshoot.ai/client_core@0/client_core/law_a
if qualify pacing config "$pacing_workspace" 0 \
    list "${listed//client_core/client_app}" 0 run "${passed//client_core/client_app}" 0 \
    list "${listed/$sample/$soak}" 0 run "${passed/$sample/$soak}" 0 \
    list "$listed" 0 run "$passed" 0 &&
   [[ $(calls pacing) == 'config list run list run list run' ]] &&
   grep -q '^test --member client_app .* --fail-fast -j 1 ' "$work/q-pacing/calls.argv" &&
   grep -q '^test --member server .* --fail-fast -j 1 ' "$work/q-pacing/calls.argv" &&
   grep -q '^test --member client_core .* --fail-fast -j 4 ' "$work/q-pacing/calls.argv"; then
    pass 'desktop pacing and the UDP soak run alone and the next member retains its parallelism'
else
    fail 'desktop pacing and the UDP soak run alone and the next member retains its parallelism'
    cat "$work/q-pacing/calls.argv" >&2
fi
if qualify discovery config "$workspace" 0 \
    list "${listed//client_core/client_audio}" 0 run "${passed//client_core/client_audio}" 0 \
    list "${listed//client_core/client_app}" 0 run "${passed//client_core/client_app}" 0 &&
   [[ $(calls discovery) == 'config list run list run' ]] &&
   [[ $(cut -d' ' -f3 "$work/q-discovery/calls.argv" | paste -sd' ') == 'hirsel.hdata client_audio client_audio client_app client_app' ]] &&
   [[ $(grep -c '^test --member client_audio .* --fixture assets=assets ' "$work/q-discovery/calls.argv") == 2 ]] &&
   [[ $(grep -c '^test --member client_app ' "$work/q-discovery/calls.argv") == 2 ]] &&
   ! grep -q '^test --member client_app .* --fixture ' "$work/q-discovery/calls.argv"; then
    pass 'discovery selects members in order and scopes fixtures to both list and run'
else
    fail 'discovery selects members in order and scopes fixtures to both list and run'
fi
for bad in "${workspace/client_app/client_audio}" "$(jq '.result.value.members = []' <<< "$workspace")" '{}'; do
    if qualify invalid config "$bad" 0 || [[ $(calls invalid) != config ]]; then
        fail 'invalid or empty discovery must fail before any test request'
    fi
done
if qualify refused config "$workspace" 1 || [[ $(calls refused) != config ]]; then
    fail 'failed discovery must not qualify even with partial output'
fi

if ! qualify law-failed list "$listed" 0 run "$law_failed" 1 && [[ $(calls law-failed) == 'list run' ]]; then
    pass 'a failing law fails qualification after one run'
else
    fail 'a failing law fails qualification after one run'
fi
for bad in "${passed/executed/cached}" "$(jq '.result.summary.cached = 1' <<< "$passed")" "${passed/law_a/law_other}"; do
    if qualify stale list "$listed" 0 run "$bad" 0 || [[ $(calls stale) != 'list run' ]]; then
        fail 'a cached or mismatched passing verdict must fail without retry'
    fi
done
law_flags=" $(tail -n 1 "$work/q-law-failed/calls.argv") "
if [[ $law_flags != *' --release '* && $law_flags == *' --frozen '* &&
      $law_flags != *' --rerun '* && $law_flags == *' --fail-fast '* ]]; then
    pass 'laws run frozen and fail-fast without forcing reruns or requesting a retired mode'
else
    fail 'laws run frozen and fail-fast without forcing reruns or requesting a retired mode'; printf '%s\n' "$law_flags" >&2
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
printf 'Release helper checks passed\n'
