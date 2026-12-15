#!/bin/sh
# Install or update Ramshoot from its latest GitHub release.
#
#   curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh
#
# Run the same command again to update in place. Options go after `sh -s --`:
#   --version vX.Y.Z[-pre]  install that release (or set RAMSHOOT_VERSION)
#   --force                 reinstall even when the installed version matches
#   --uninstall             remove what this script installed
#
# macOS (Apple Silicon, macOS 26+): Ramshoot.app in /Applications, or
# ~/Applications when /Applications is not writable.
# Linux (x86_64): ~/.local/share/ramshoot, an app launcher entry and icon.
# Both: a `ramshoot` command (`ramshoot --update`, `ramshoot --version`).
# No step uses sudo. Downloads are checked against the release's SHA256SUMS.txt.

set -eu

INSTALL_URL=https://ramshoot.hirsel.ai/install.sh
RELEASES=${RAMSHOOT_RELEASES:-https://github.com/hirsel-lang/ramshoot/releases}
WRAPPER_MARK='# ramshoot-installer-wrapper'

say() { printf 'ramshoot: %s\n' "$*"; }
die() { printf 'ramshoot: error: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
Usage: curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh -s -- [options]

Installs Ramshoot, or updates an existing install in place.
  --version TAG   install release TAG, such as v0.5.8-alpha (default: latest)
  --force         reinstall even when TAG is already installed
  --uninstall     remove the app, the `ramshoot` command and the launcher entry
EOF
}

# Release tags look like v0.5.8 or v0.5.8-alpha; anything else could escape a URL path.
valid_tag() {
    case $1 in
        v[0-9]*.[0-9]*.[0-9]*) ;;
        *) return 1 ;;
    esac
    case $1 in
        *[!0-9A-Za-z.-]*) return 1 ;;
    esac
}

# GitHub answers /releases/latest with a redirect to /releases/tag/<tag>.
# Reading the redirect needs no API call, so it has no API rate limit.
latest_tag() {
    location=$(curl -fsS -o /dev/null -w '%{redirect_url}' "$RELEASES/latest") ||
        die "could not reach $RELEASES/latest"
    case $location in
        */tag/*) printf '%s\n' "${location##*/tag/}" ;;
        *) die "$RELEASES/latest did not redirect to a release tag" ;;
    esac
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

# expected_sha256 SUMS_FILE NAME prints the digest listed for NAME.
expected_sha256() {
    awk -v name="$2" '{ file = $2; sub(/^\*/, "", file) } file == name { print $1; exit }' "$1"
}

download() {
    curl --proto-redir '=https' -fL --retry 3 --progress-bar -o "$2" "$1" ||
        die "download failed: $1"
}

on_path() {
    case ":$PATH:" in
        *":$1:"*) return 0 ;;
    esac
    return 1
}

# The command goes into the first of ~/.local/bin or /usr/local/bin (macOS)
# that is on PATH and writable; an earlier wrapper stays where it is.
pick_bin_dir() {
    candidates="$HOME/.local/bin"
    if [ "$os" = macos ]; then
        candidates="$candidates /usr/local/bin"
    fi
    for dir in $candidates; do
        if [ -f "$dir/ramshoot" ] && grep -qF "$WRAPPER_MARK" "$dir/ramshoot" 2>/dev/null; then
            printf '%s\n' "$dir"
            return
        fi
    done
    for dir in $candidates; do
        if on_path "$dir" && { [ -w "$dir" ] || { [ "$dir" = "$HOME/.local/bin" ] && [ ! -e "$dir" ]; }; }; then
            printf '%s\n' "$dir"
            return
        fi
    done
    printf '%s\n' "$HOME/.local/bin"
}

# sh_quote VALUE prints VALUE as one single-quoted shell word.
sh_quote() {
    printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}

write_wrapper() {
    bin_dir=$(pick_bin_dir)
    mkdir -p "$bin_dir"
    if [ -e "$bin_dir/ramshoot" ] && ! grep -qF "$WRAPPER_MARK" "$bin_dir/ramshoot" 2>/dev/null; then
        say "left $bin_dir/ramshoot alone: it was not written by this installer"
        return
    fi
    tmp_wrapper="$bin_dir/.ramshoot.$$"
    # shellcheck disable=SC2016 # the wrapper expands these, not this script
    {
        printf '#!/bin/sh\n%s\n' "$WRAPPER_MARK"
        printf 'case "${1-}" in\n'
        printf '    --update) shift; exec /bin/sh -c '\''curl -fsSL "$0" | sh -s -- "$@"'\'' %s "$@" ;;\n' \
            "$(sh_quote "$INSTALL_URL")"
        printf '    --version) cat %s 2>/dev/null || echo unknown; exit ;;\n' "$(sh_quote "$version_file")"
        printf 'esac\n'
        printf 'exec %s "$@"\n' "$(sh_quote "$launcher")"
    } > "$tmp_wrapper"
    chmod 755 "$tmp_wrapper"
    # A new inode: a running `ramshoot --update` keeps reading the old file.
    mv -f "$tmp_wrapper" "$bin_dir/ramshoot"
    if ! on_path "$bin_dir"; then
        say "add $bin_dir to your PATH to run \`ramshoot\` from a terminal"
    fi
}

# desktop_exec PATH quotes PATH for a .desktop Exec key.
desktop_exec() {
    printf '"%s"' "$(printf '%s' "$1" | sed 's/[\\"`$]/\\\\&/g')"
}

refresh_linux_caches() {
    if [ -d "$data_home/icons/hicolor" ]; then
        if command -v gtk-update-icon-cache >/dev/null 2>&1; then
            gtk-update-icon-cache -q -f -t "$data_home/icons/hicolor" >/dev/null 2>&1 || true
        elif command -v gtk4-update-icon-cache >/dev/null 2>&1; then
            gtk4-update-icon-cache -q -f -t "$data_home/icons/hicolor" >/dev/null 2>&1 || true
        fi
    fi
    if [ -d "$data_home/applications" ] && command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database -q "$data_home/applications" >/dev/null 2>&1 || true
    fi
}

write_desktop_entry() {
    apps="$data_home/applications"
    hicolor="$data_home/icons/hicolor"
    installed_icon=0

    icon_256=
    if [ -f "$dest/assets/brand/app-icon-256.png" ]; then
        icon_256="$dest/assets/brand/app-icon-256.png"
    elif [ -f "$dest/assets/brand/icon-256.png" ]; then
        icon_256="$dest/assets/brand/icon-256.png"
    fi
    if [ -n "$icon_256" ]; then
        mkdir -p "$hicolor/256x256/apps"
        cp "$icon_256" "$hicolor/256x256/apps/ramshoot.png"
        installed_icon=1
    fi

    icon_512=
    if [ -f "$dest/assets/brand/app-icon-512.png" ]; then
        icon_512="$dest/assets/brand/app-icon-512.png"
    elif [ -f "$dest/assets/brand/icon-512.png" ]; then
        icon_512="$dest/assets/brand/icon-512.png"
    fi
    if [ -n "$icon_512" ]; then
        mkdir -p "$hicolor/512x512/apps"
        cp "$icon_512" "$hicolor/512x512/apps/ramshoot.png"
        installed_icon=1
    fi

    if [ -f "$dest/assets/brand/app-icon.svg" ]; then
        mkdir -p "$hicolor/scalable/apps"
        cp "$dest/assets/brand/app-icon.svg" "$hicolor/scalable/apps/ramshoot.svg"
        installed_icon=1
    fi

    if [ "$installed_icon" = 1 ]; then
        icon=ramshoot
    else
        icon=applications-games
    fi

    mkdir -p "$apps"
    # StartupWMClass matches the Wayland app_id emitted by hirsel.ai/gfx
    # (`xdg_toplevel_set_app_id("ai.hirsel.gfx")`) so docks and bars bind
    # the running game window to this launcher entry and icon.
    cat > "$apps/ramshoot.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Ramshoot
GenericName=Voxel FPS
Comment=254-player conquest in a destructible voxel battlefield
Exec=$(desktop_exec "$launcher")
Icon=$icon
StartupWMClass=ai.hirsel.gfx
Terminal=false
Categories=Game;ActionGame;
Keywords=fps;shooter;voxel;multiplayer;
EOF
    refresh_linux_caches
}

detect_platform() {
    kernel=$(uname -s)
    arch=$(uname -m)
    case $kernel/$arch in
        Darwin/arm64) ;;
        Darwin/x86_64)
            # A Rosetta shell on Apple Silicon reports x86_64.
            if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" != 1 ]; then
                die "Ramshoot for macOS requires Apple Silicon (arm64, macOS 26+); see https://github.com/hirsel-lang/ramshoot/releases/latest"
            fi
            ;;
        Linux/x86_64 | Linux/amd64) ;;
        *) die "no native Ramshoot build for $kernel $arch yet (requires Linux x86_64 or macOS Apple Silicon 26+); see https://github.com/hirsel-lang/ramshoot/releases/latest" ;;
    esac
    case $kernel in
        Darwin)
            os=macos
            bundle=ramshoot-macos-arm64
            major=$(sw_vers -productVersion 2>/dev/null | cut -d. -f1)
            if [ -n "$major" ] && [ "$major" -lt 26 ] 2>/dev/null; then
                die "Ramshoot needs macOS 26 (Tahoe) or newer; this Mac runs $(sw_vers -productVersion)"
            fi
            if [ -d /Applications/Ramshoot.app ] || { [ ! -d "$HOME/Applications/Ramshoot.app" ] && [ -w /Applications ]; }; then
                dest=/Applications/Ramshoot.app
            else
                dest=$HOME/Applications/Ramshoot.app
            fi
            launcher=$dest/Contents/MacOS/Ramshoot
            version_file=$dest/Contents/Resources/VERSION
            ;;
        Linux)
            os=linux
            bundle=ramshoot-linux-x86_64
            data_home=${XDG_DATA_HOME:-$HOME/.local/share}
            dest=$data_home/ramshoot
            launcher=$dest/ramshoot-client
            version_file=$dest/VERSION
            ;;
    esac
}

uninstall() {
    if [ -d "$dest" ]; then
        [ -e "$launcher" ] || die "$dest does not look like a Ramshoot install; remove it by hand"
        rm -rf "$dest"
        say "removed $dest"
    fi
    for dir in "$HOME/.local/bin" /usr/local/bin; do
        if [ -f "$dir/ramshoot" ] && grep -qF "$WRAPPER_MARK" "$dir/ramshoot" 2>/dev/null; then
            rm -f "$dir/ramshoot"
            say "removed $dir/ramshoot"
        fi
    done
    if [ "$os" = linux ]; then
        rm -f \
            "$data_home/applications/ramshoot.desktop" \
            "$data_home/icons/hicolor/256x256/apps/ramshoot.png" \
            "$data_home/icons/hicolor/512x512/apps/ramshoot.png" \
            "$data_home/icons/hicolor/scalable/apps/ramshoot.svg"
        refresh_linux_caches
    fi
}

# The game's built-in updater replaces the install only while it holds flock(2) on the install's
# parent directory. Holding the same lock on fd 9 keeps the two from replacing it at once.
lock_parent() {
    exec 9<"$parent" || die "could not open $parent"
    if command -v flock >/dev/null 2>&1; then
        flock -n 9 && return
        say "waiting for the game to finish updating $dest"
        flock -w 300 9 && return
    elif command -v perl >/dev/null 2>&1; then
        perl -MFcntl=:flock -e '
            $| = 1;
            open(my $fh, "<&=", 9) or exit 2;
            for my $i (0 .. 300) {
                exit 0 if flock($fh, LOCK_EX | LOCK_NB);
                print "ramshoot: waiting for the game to finish updating $ARGV[0]\n" if $i == 0;
                sleep 1;
            }
            exit 1;' "$dest" && return
    elif [ ! -e "$dest" ]; then
        return
    else
        die "updating $dest needs flock or perl to wait for the game's own updater"
    fi
    die "the game is still updating $dest; run this again once it has finished"
}

# On any exit before the new version is in place, the previous install goes back.
finish_install() {
    if [ -d "$work/old" ] && [ ! -e "$dest" ] && ! mv "$work/old" "$dest"; then
        printf 'ramshoot: error: your previous install is kept at %s; move it back to %s\n' "$work/old" "$dest" >&2
        return
    fi
    rm -rf "$work"
}

main() {
    tag=${RAMSHOOT_VERSION:-}
    force=0
    action=install
    while [ $# -gt 0 ]; do
        case $1 in
            --version) [ $# -ge 2 ] || die "--version needs a tag such as v0.5.8-alpha"; tag=$2; shift ;;
            --version=*) tag=${1#--version=} ;;
            --force) force=1 ;;
            --uninstall) action=uninstall ;;
            -h | --help) usage; exit 0 ;;
            *) die "unknown option $1 (see --help)" ;;
        esac
        shift
    done

    detect_platform
    if [ "$action" = uninstall ]; then
        uninstall
        return
    fi
    command -v curl >/dev/null 2>&1 || die "curl is required"
    command -v tar >/dev/null 2>&1 || die "tar is required"

    if [ -z "$tag" ]; then
        tag=$(latest_tag)
    fi
    valid_tag "$tag" || die "not a release tag: $tag"

    current=
    if [ -e "$launcher" ]; then
        current=$(cat "$version_file" 2>/dev/null || echo unknown)
    fi
    if [ "$current" = "$tag" ] && [ "$force" = 0 ]; then
        say "Ramshoot $tag is already installed at $dest"
    else
        if [ -n "$current" ]; then
            say "updating Ramshoot $current -> $tag"
        else
            say "installing Ramshoot $tag"
        fi
        if [ -e "$dest" ] && [ ! -e "$launcher" ]; then
            die "$dest exists but is not a Ramshoot install; move it away first"
        fi
        parent=$(dirname -- "$dest")
        mkdir -p "$parent"
        # Stage next to the destination so the final swap is a rename.
        work=$(mktemp -d "$parent/.ramshoot-install.XXXXXX")
        trap finish_install EXIT
        trap 'exit 130' INT TERM

        asset=$bundle.tar.gz
        download "$RELEASES/download/$tag/SHA256SUMS.txt" "$work/SHA256SUMS.txt"
        want=$(expected_sha256 "$work/SHA256SUMS.txt" "$asset")
        [ -n "$want" ] || die "$tag has no $asset entry in SHA256SUMS.txt"
        download "$RELEASES/download/$tag/$asset" "$work/$asset"
        got=$(sha256_of "$work/$asset")
        [ "$got" = "$want" ] || die "checksum mismatch for $asset: expected $want, got $got"
        say "verified SHA-256 $got"

        mkdir "$work/x"
        tar -xzf "$work/$asset" -C "$work/x"
        rm -f "$work/$asset"
        if [ "$os" = macos ]; then
            new=$work/x/$bundle/Ramshoot.app
        else
            new=$work/x/$bundle
        fi
        [ -d "$new" ] || die "$asset does not contain the expected $bundle layout"
        if [ "$os" = macos ]; then
            # curl does not quarantine downloads, so Gatekeeper never sees this
            # ad-hoc signed app; clearing the attribute covers any copy that has it.
            xattr -dr com.apple.quarantine "$new" 2>/dev/null || true
        fi
        lock_parent
        if [ -e "$parent/.ramshoot-update.journal" ]; then
            die "the game's last update of $dest is not finished: start Ramshoot once, then run this again"
        fi
        if [ -e "$dest" ] && [ ! -e "$launcher" ]; then
            die "$dest exists but is not a Ramshoot install; move it away first"
        fi
        current=
        if [ -e "$launcher" ]; then
            current=$(cat "$version_file" 2>/dev/null || echo unknown)
        fi
        if [ "$current" = "$tag" ] && [ "$force" = 0 ]; then
            say "Ramshoot $tag is already installed at $dest"
        else
            if [ -e "$dest" ]; then
                mv "$dest" "$work/old"
            fi
            mv "$new" "$dest" || die "could not move Ramshoot $tag into $dest"
        fi
        finish_install
        trap - EXIT
        exec 9<&-
    fi

    write_wrapper
    if [ "$os" = linux ]; then
        write_desktop_entry
        say "Ramshoot $tag is ready: open it from your app launcher or run \`ramshoot\`"
    else
        touch "$dest" 2>/dev/null || true
        lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
        if [ -x "$lsregister" ]; then
            "$lsregister" -f "$dest" 2>/dev/null || true
        fi
        say "Ramshoot $tag is ready: open it from Spotlight or Launchpad or run \`ramshoot\`"
    fi
    say "update anytime with \`ramshoot --update\` or by re-running the install command"
}

main "$@"
