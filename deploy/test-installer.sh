#!/usr/bin/env bash
# Run on Linux. Only local archives, a fake curl and recording launchers are used.
set -euo pipefail

if [[ $(uname -s) != Linux || -e /usr/local/bin/ramshoot ]]; then
    echo 'Run on Linux without a system-wide ramshoot command.' >&2
    exit 1
fi

export install_script
install_script=$(cd -- "$(dirname -- "$0")" && pwd)/site/install.sh
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
trap 'printf "FAIL at line %s\n" "$LINENO" >&2' ERR
export fixture HOME="$fixture/home" XDG_DATA_HOME="$fixture/Sam's games"
export PATH="$fixture/bin:$HOME/.local/bin:/usr/bin:/bin"
unset RAMSHOOT_VERSION RAMSHOOT_RELEASES
mkdir -p "$fixture/bin" "$HOME/.local/bin"
command_file=$HOME/.local/bin/ramshoot
dest=$XDG_DATA_HOME/ramshoot
bundle=ramshoot-linux-x86_64
site=https://ramshoot.hirsel.ai/install.sh
export latest=v0.12.0-alpha

# Any unexpected network lookup or legacy launch is visible, even on failure.
cat > "$fixture/bin/curl" <<'EOF'
#!/bin/bash
set -eu
url=${@: -1}
echo "$url" >> "$fixture/curl"
case $url in
    https://ramshoot.hirsel.ai/install.sh) cat "$install_script" ;;
    */latest) echo "${url%/latest}/tag/$latest" ;;
    */download/*) cp "$fixture/releases/${url#*/download/}" "${@: -2:1}" ;;
    *) exit 99 ;;
esac
EOF
cat > "$fixture/native" <<'EOF'
#!/bin/sh
set -eu
printf '%s %s %s\n' "$0" "$#" "$*" >> "$fixture/runs"
[ "$#" = 1 ] && [ "$1" = --update ] || exit 91
[ ! -f "$fixture/fail" ] || exit 73
if [ -f "$fixture/next" ]; then
    cp "$fixture/next" "${0%/*}/VERSION"
fi
EOF
cat > "$fixture/legacy" <<'EOF'
#!/bin/sh
echo legacy >> "$fixture/runs"
exit 92
EOF
# Every manual swap must hold both locks. Opening each again must fail.
cat > "$fixture/bin/mv" <<'EOF'
#!/bin/sh
if [ "$1" = "$XDG_DATA_HOME/ramshoot" ]; then
    if flock -n "$XDG_DATA_HOME" true || flock -n "$XDG_DATA_HOME/.ramshoot-install.lock" true; then
        exit 93
    fi
fi
exec /usr/bin/mv "$@"
EOF
chmod +x "$fixture/bin/"* "$fixture/native" "$fixture/legacy"
for tag in v0.10.0-alpha v0.11.0-alpha "$latest"; do
    out=$fixture/releases/$tag
    mkdir -p "$out/$bundle"
    (
        cd "$out/$bundle"
        echo "$tag" > VERSION
        if [[ $tag == "$latest" ]]; then
            cp "$fixture/native" ramshoot-client
            echo 1 > UPDATE_PROTOCOL
        else
            cp "$fixture/legacy" ramshoot-client
        fi
        sha256sum -- * > SHA256SUMS.txt
        cd ..
        tar -czf "$bundle.tar.gz" "$bundle"
        sha256sum "$bundle.tar.gz" > SHA256SUMS.txt
    )
done

expect_status() {
    local expected=$1 status=0
    shift
    "$@" || status=$?
    [[ $status == "$expected" ]]
}

sh "$install_script"
[[ $("$command_file" --version) == "$latest" && ! -s $fixture/runs ]]
expect_status 91 "$command_file" --solo "two words"
grep -Fxq "$dest/ramshoot-client 2 --solo two words" "$fixture/runs"
: > "$fixture/runs"
echo mine > "$dest/notes"
"$command_file" --update --uninstall
[[ ! -e $command_file && ! -e $dest/ramshoot-client && $(cat "$dest/notes") == mine ]]
/usr/bin/mv "$dest" "$fixture/uninstalled"
echo 'ok   a clean install forwards game arguments and uninstall keeps player files'

# The public v0.10 and v0.11 commands had this identical --update arm.
for tag in v0.10.0-alpha v0.11.0-alpha; do
    sh "$install_script" --version "$tag"
    cat > "$command_file" <<'EOF'
#!/bin/sh
# ramshoot-installer-wrapper
case "${1-}" in
    --update) shift; exec /bin/sh -c 'curl -fsSL "$0" | sh -s -- "$@"' 'https://ramshoot.hirsel.ai/install.sh' "$@" ;;
esac
EOF
    echo "$tag" > "$dest/notes"
    : > "$fixture/curl"
    "$command_file" --update
    [[ $(head -n 1 "$fixture/curl") == "$site" && $("$command_file" --version) == "$latest" ]]
    grep -Fxq "$tag" "$XDG_DATA_HOME"/ramshoot-kept-files.*/ramshoot/notes
    [[ ! -s $fixture/runs ]]
    echo "ok   $tag upgrades through the site without probing the game and keeps added files"
done

# One native invocation per request, including a no-op check. No shell release
# lookup, installer fetch or second download, even if the native update fails.
: > "$fixture/curl"
echo v0.13.0-alpha > "$fixture/next"
"$command_file" --update
[[ $("$command_file" --version) == v0.13.0-alpha ]]
rm "$fixture/next"
sh "$install_script"
touch "$fixture/fail"
expect_status 73 "$command_file" --update
expect_status 73 sh "$install_script"
rm "$fixture/fail"
[[ ! -s $fixture/curl && $(wc -l < "$fixture/runs") == 4 ]]
[[ $(grep -Fxc "$dest/ramshoot-client 1 --update" "$fixture/runs") == 4 ]]
echo 'ok   ordinary and repeated updates use the native launcher and preserve its failure status'

: > "$fixture/runs"
for rel in VERSION UPDATE_PROTOCOL ramshoot-client .; do
    path=$dest/$rel
    if [[ $rel == . ]]; then path=$dest; fi
    /usr/bin/mv "$path" "$fixture/moved"
    ln -s "$fixture/moved" "$path"
    expect_status 1 "$command_file" --update
    expect_status 1 sh "$install_script"
    unlink "$path"
    /usr/bin/mv "$fixture/moved" "$path"
done
echo unsupported > "$dest/UPDATE_PROTOCOL"
expect_status 1 sh "$install_script"
echo 1 > "$dest/UPDATE_PROTOCOL"
printf 'invalid\n%s\n' "$latest" > "$dest/VERSION"
expect_status 1 "$command_file" --update
echo "$latest" > "$dest/VERSION"
[[ ! -s $fixture/runs && ! -s $fixture/curl ]]
echo 'ok   unknown and symlinked installs never run a launcher or fall back to a download'

echo manual > "$dest/extra"
archive=$fixture/releases/$latest/$bundle.tar.gz
cp "$archive" "$fixture/original"
echo broken >> "$archive"
expect_status 1 "$command_file" --update --force
[[ -f $dest/extra && -x $dest/ramshoot-client ]]
cp "$fixture/original" "$archive"
echo pending > "$XDG_DATA_HOME/.ramshoot-update.journal"
expect_status 1 "$command_file" --update --force
expect_status 1 sh "$install_script" --uninstall
[[ -f $dest/extra && -x $command_file ]]
rm "$XDG_DATA_HOME/.ramshoot-update.journal"
"$command_file" --update --force
[[ ! -e $dest/extra ]]
grep -Fxq manual "$XDG_DATA_HOME"/ramshoot-kept-files.*/ramshoot/extra
"$command_file" --update --version v0.10.0-alpha
[[ $("$command_file" --version) == v0.10.0-alpha ]]
RAMSHOOT_VERSION=v0.11.0-alpha "$command_file" --update
[[ $("$command_file" --version) == v0.11.0-alpha ]]
"$command_file" --update
[[ $("$command_file" --version) == "$latest" ]]
RAMSHOOT_RELEASES=https://example.invalid/releases "$command_file" --update
grep -Fxq https://example.invalid/releases/latest "$fixture/curl"
[[ ! -s $fixture/runs ]]
echo 'ok   pinned releases, custom feeds, legacy upgrades and forced repairs respect recovery and both locks'

# Exercise the macOS paths on Linux without binding or touching a real app.
if [[ $(uname -s) == Linux && ! -e /Applications/Ramshoot.app ]]; then
    cat > "$fixture/bin/uname" <<'EOF'
#!/bin/sh
if [ "$1" = -s ]; then echo Darwin; else echo arm64; fi
EOF
    printf '#!/bin/sh\necho 26.0\n' > "$fixture/bin/sw_vers"
    chmod +x "$fixture/bin/uname" "$fixture/bin/sw_vers"
    app=$HOME/Applications/Ramshoot.app/Contents
    mkdir -p "$app/Resources" "$app/MacOS"
    cp "$fixture/native" "$app/MacOS/Ramshoot"
    echo "$latest" > "$app/Resources/VERSION"
    echo 1 > "$app/Resources/UPDATE_PROTOCOL"
    : > "$fixture/curl"
    sh "$install_script"
    "$command_file" --update
    [[ ! -s $fixture/curl && $(grep -Fxc "$app/MacOS/Ramshoot 1 --update" "$fixture/runs") == 2 ]]
    echo 'ok   the site and command select the macOS launcher beside the marked Resources directory'
fi
