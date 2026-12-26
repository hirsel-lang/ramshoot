#!/usr/bin/env bash
# Publish the bundles one "Build Ramshoot playtest artifact" run built as a GitHub release.
#
#   deploy/publish-release.sh <tag> <run-id> [notes.md]
#   deploy/publish-release.sh --prerelease <tag> <run-id> notes.md
#
# The run must have succeeded with build_macos on and version=<tag>, and every qualify
# shard named in the workflow at the built commit, plus both builds, must have run and
# passed: the builds run beside qualification, so a run whose shards were skipped or
# missing still reports success and is refused here. The release gets
# both tarballs, the macOS disk image and a SHA256SUMS.txt over all three, which
# deploy/site/install.sh and the site's download links read.
set -euo pipefail

repo=${RAMSHOOT_RELEASE_REPO:-hirsel-lang/ramshoot}
workflow='Build Ramshoot playtest artifact'

prerelease=false
release_flags=(--latest)
if [[ ${1:-} == --prerelease ]]; then
    prerelease=true
    release_flags=(--prerelease --latest=false)
    shift
fi
if [[ $# -lt 2 || $# -gt 3 ]]; then
    printf 'Usage: %s [--prerelease] <release-tag> <run-id> [notes.md]\n' "$0" >&2
    exit 2
fi
tag=$1
run=$2
notes=${3:-}
if [[ ! $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
    printf 'Release tags look like v0.5.8-alpha, not %s\n' "$tag" >&2
    exit 2
fi
if [[ -n $notes && ! -f $notes ]]; then
    printf 'No release notes file at %s\n' "$notes" >&2
    exit 2
fi
if [[ $prerelease == true ]] && { [[ -z $notes ]] || ! grep -q '[^[:space:]]' -- "$notes"; }; then
    printf 'A prerelease requires a nonempty release notes file.\n' >&2
    exit 2
fi

read -r run_name run_conclusion release_sha < <(
    gh run view "$run" --repo "$repo" --json workflowName,conclusion,headSha \
        --jq '[.workflowName, .conclusion, .headSha] | map(gsub(" "; "_")) | join(" ")')
if [[ $run_name != "${workflow// /_}" || $run_conclusion != success ]]; then
    printf 'Run %s is "%s" with conclusion %s; publish a successful "%s" run\n' \
        "$run" "${run_name//_/ }" "$run_conclusion" "$workflow" >&2
    exit 1
fi

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT

# Each job of the run's latest attempt must have succeeded, and the run must hold one
# job per qualify shard in the workflow at the built commit and both builds.
gh api -H 'Accept: application/vnd.github.raw' \
    "repos/$repo/contents/.github/workflows/build-client-artifact.yml?ref=$release_sha" \
    > "$stage/workflow.yml"
if ! shard_list=$(bash "$here/qualify-release.sh" --list-shards "$stage/workflow.yml"); then
    printf 'Cannot list the qualify shards in the workflow at %s\n' "$release_sha" >&2
    exit 1
fi
mapfile -t shards <<< "$shard_list"
if [[ -z $shard_list ]]; then
    printf 'No qualify shards found in the workflow at %s\n' "$release_sha" >&2
    exit 1
fi
required=("${shards[@]/#/qualify (}")
required=("${required[@]/%/)}" 'build (ubuntu-latest)' 'build (macos-26)')
job_rows=$(gh run view "$run" --repo "$repo" --json jobs --jq '.jobs[] | "\(.conclusion)\t\(.name)"')
if failed=$(awk -F '\t' '$1 != "success"' <<< "$job_rows") && [[ -n $failed ]]; then
    printf 'Run %s has jobs that did not succeed:\n%s\n' "$run" "$failed" >&2
    exit 1
fi
for job in "${required[@]}"; do
    if [[ $(awk -F '\t' -v job="$job" '$2 == job' <<< "$job_rows" | wc -l) != 1 ]]; then
        printf 'Run %s has no single successful "%s" job\n' "$run" "$job" >&2
        exit 1
    fi
done

# An existing tag, including an annotated tag, must point to the built source.
# gh release create ignores --target when the tag already exists.
tag_ref="refs/tags/$tag"
tag_refs=$(git ls-remote "https://github.com/$repo.git" "$tag_ref" "$tag_ref^{}")
tag_sha=$(awk -v ref="$tag_ref" '$2 == ref { tag = $1 } $2 == ref "^{}" { peeled = $1 }
    END { print (peeled ? peeled : tag) }' <<< "$tag_refs")
if [[ -n $tag_sha && $tag_sha != "$release_sha" ]]; then
    printf 'Release tag %s points to %s, but run %s built %s\n' "$tag" "$tag_sha" "$run" "$release_sha" >&2
    exit 1
fi

gh run download "$run" --repo "$repo" --dir "$stage/artifacts"

assets=(ramshoot-linux-x86_64.tar.gz ramshoot-macos-arm64.tar.gz ramshoot-macos-arm64.dmg)
for asset in "${assets[@]}"; do
    found=$(find "$stage/artifacts" -type f -name "$asset")
    if [[ $(wc -l <<< "$found") != 1 || -z $found ]]; then
        printf 'Run %s has no single %s; rerun it with build_macos enabled\n' "$run" "$asset" >&2
        exit 1
    fi
    mv -- "$found" "$stage/$asset"
done

# Each bundle names its release; the installer trusts that file for update checks.
check_version() {
    local archive=$1 member=$2 got
    got=$(tar -xzOf "$stage/$archive" "$member")
    if [[ $got != "$tag" ]]; then
        printf '%s carries version %s, not %s\n' "$archive" "$got" "$tag" >&2
        exit 1
    fi
}
check_version ramshoot-linux-x86_64.tar.gz ramshoot-linux-x86_64/VERSION
check_version ramshoot-macos-arm64.tar.gz ramshoot-macos-arm64/Ramshoot.app/Contents/Resources/VERSION

(cd -- "$stage" && sha256sum -- "${assets[@]}" > SHA256SUMS.txt)
cat "$stage/SHA256SUMS.txt"
files=("${assets[@]/#/$stage/}" "$stage/SHA256SUMS.txt")

if gh release view "$tag" --repo "$repo" >/dev/null 2>&1; then
    if [[ $prerelease == true ]]; then
        printf 'Refusing to overwrite existing release %s in prerelease mode.\n' "$tag" >&2
        exit 1
    fi
    if [[ $tag_sha != "$release_sha" ]]; then
        printf 'Existing release %s has no tag at %s\n' "$tag" "$release_sha" >&2
        exit 1
    fi
    gh release upload "$tag" --repo "$repo" --clobber "${files[@]}"
else
    notes_args=(--notes "Install or update: curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh")
    if [[ -n $notes ]]; then
        notes_args=(--notes-file "$notes")
    fi
    gh release create "$tag" --repo "$repo" --target "$release_sha" "${release_flags[@]}" --title "Ramshoot $tag" \
        "${notes_args[@]}" "${files[@]}"
fi
