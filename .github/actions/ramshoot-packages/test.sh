#!/usr/bin/env bash
# shellcheck disable=SC2016 # prestate snippets expand in the case's own shell
# Laws for packages.sh against a stub hirsel: a closure the toolchain refuses, a hit
# that restored nothing, an unrecognised envelope or a used store must fail the step,
# never fall through to a "hit" or a silent miss.
#
#   bash .github/actions/ramshoot-packages/test.sh
set -euo pipefail

script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/packages.sh"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
failures=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; failures=$((failures + 1)); }

commit=19b2b163ce151f8ee016996a9c7e10975ac8b31d
vkey=996d3d86732006ec640152e0e8469d0ae44eb326b26dd391f354aa30d6316b9f
mkdir -p "$work/bin"
printf '{"version":"0.0.0-dev","commit":"%s"}\n' "$commit" > "$work/bin/hirsel-build.json"
cat > "$work/bin/hirsel" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
    "vendor info") printf '%s\n' "$STUB_INFO" ;;
    "vendor import")
        [[ -n ${STUB_IMPORT_RC:-} && $STUB_IMPORT_RC != 0 ]] && exit "$STUB_IMPORT_RC"
        store=${@: -1}; mkdir -p "$store/ab"; : > "$store/ab/entry" ;;
    vendor*) printf 'closure' > "$4"; printf '%s\n' "$STUB_EXPORT" ;;
    *) exit 2 ;;
esac
EOF
chmod +x "$work/bin/hirsel"

info() { printf '{"v":2,"command":"vendor info","exit":0,"error":null,"result":%s}' "$1"; }
good_info=$(info "{\"schema\":1,\"key\":\"$vkey\",\"skip\":null}")
good_export="{\"exit\":0,\"result\":{\"key\":\"$vkey\"}}"
key="ramshoot-packages-1-$commit-$vkey"

# run NAME STEP ARGS...: a fresh HOME and GITHUB_OUTPUT per case; sets rc and out.
run() {
    local case=$work/$1; shift
    rm -rf "$case"; mkdir -p "$case/home"
    : > "$case/out"
    home=$case/home
    [[ -z ${PRE:-} ]] || HOME=$home bash -c "$PRE"
    rc=0
    env -u XDG_CACHE_HOME HOME="$home" PATH="$work/bin:$PATH" GITHUB_OUTPUT="$case/out" \
        STUB_INFO="${STUB_INFO:-$good_info}" STUB_IMPORT_RC="${STUB_IMPORT_RC:-0}" \
        STUB_EXPORT="${STUB_EXPORT:-$good_export}" \
        bash "$script" "$@" 2>/dev/null || rc=$?
    out=$(cat "$case/out")
}
has() { grep -qxF -- "$1" <<< "$out"; }

run key key restore .
if (( rc == 0 )) && has "key=$key" && has "skip=false" && has "store=$home/.cache/hirsel/packages"; then
    pass 'key names the toolchain commit and vendor key; store is the default under HOME'
else fail 'key names the toolchain commit and vendor key; store is the default under HOME'; fi

for bad in \
    "$(info "{\"schema\":2,\"key\":\"$vkey\",\"skip\":null}")" \
    "$(info "{\"schema\":1,\"key\":\"${vkey:1}\",\"skip\":null}")" \
    "$(info "{\"schema\":1,\"key\":\"$vkey\",\"skip\":\"no-lock\"}")" \
    "$(info '{"schema":1,"key":null,"skip":"stale"}')" \
    'not json'; do
    STUB_INFO=$bad run bad key restore .
    if (( rc != 0 )) && ! grep -q '^key=' <<< "$out"; then pass "refuses envelope ${bad:0:70}"
    else fail "refuses envelope ${bad:0:70}"; fi
done

STUB_INFO=$(info '{"schema":1,"key":null,"skip":"no-lock"}') run skip key restore .
if (( rc == 0 )) && has 'skip=true' && has 'key='; then pass 'a skip reason restores nothing'
else fail 'a skip reason restores nothing'; fi

for pre in 'mkdir -p "$HOME/.cache/hirsel/packages/ab"; : > "$HOME/.cache/hirsel/packages/ab/x"' \
           'mkdir -p "$HOME/.ramshoot-packages"'; do
    PRE=$pre run used key restore .
    if (( rc != 0 )) && ! grep -q '^key=' <<< "$out"; then pass "restore refuses prior state: ${pre:0:40}"
    else fail "restore refuses prior state: ${pre:0:40}"; fi
done

stage='mkdir -p "$HOME/.ramshoot-packages"; printf x > "$HOME/.ramshoot-packages/closure.hca"'
store_of() { printf '%s/.cache/hirsel/packages' "$home"; }

PRE=$stage run hit import . "$work/hit/home/.cache/hirsel/packages" "$key" true
if (( rc == 0 )) && has 'status=hit' && [[ -e $(store_of)/ab/entry && ! -e $home/.ramshoot-packages ]]; then
    pass 'a verified hit installs the store and removes the archive'
else fail 'a verified hit installs the store and removes the archive'; fi

for code in 65 66 2; do
    STUB_IMPORT_RC=$code PRE=$stage run refused import . "$work/refused/home/.cache/hirsel/packages" "$key" true
    if (( rc != 0 )) && ! has 'status=hit' && [[ ! -e $(store_of) ]]; then pass "import exit $code fails the step"
    else fail "import exit $code fails the step"; fi
done

run nofile import . "$work/nofile/home/.cache/hirsel/packages" "$key" true
if (( rc != 0 )) && [[ -z $out ]]; then pass 'a hit that restored no archive fails'
else fail 'a hit that restored no archive fails'; fi

run miss import . "$work/miss/home/.cache/hirsel/packages" "$key" ''
if (( rc == 0 )) && has 'status=miss' && [[ ! -e $(store_of) ]]; then pass 'a miss installs nothing'
else fail 'a miss installs nothing'; fi

PRE=$stage run stray import . "$work/stray/home/.cache/hirsel/packages" "$key" false
if (( rc != 0 )) && [[ -z $out ]]; then pass 'a miss beside a stray archive fails'
else fail 'a miss beside a stray archive fails'; fi

run export export . "$key"
if (( rc == 0 )) && has 'status=saved' && [[ -s $home/.ramshoot-packages/closure.hca ]]; then
    pass 'export writes the archive it checked'
else fail 'export writes the archive it checked'; fi

STUB_EXPORT='{"exit":0,"result":{"key":"'"${vkey/9/8}"'"}}' run wrongkey export . "$key"
if (( rc != 0 )) && [[ -z $out ]]; then pass 'export refuses an archive under another key'
else fail 'export refuses an archive under another key'; fi

STUB_IMPORT_RC=65 run noimport export . "$key"
if (( rc != 0 )) && [[ -z $out ]]; then pass 'export refuses an archive that does not import'
else fail 'export refuses an archive that does not import'; fi

if (( failures )); then printf '%d failure(s)\n' "$failures" >&2; exit 1; fi
