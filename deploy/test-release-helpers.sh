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

if (( failures )); then
    printf '%d release helper law(s) failed\n' "$failures" >&2
    exit 1
fi
printf 'All release helper laws passed\n'
