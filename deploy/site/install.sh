#!/bin/sh
# Install or update Ramshoot from its latest GitHub release.
#
#   curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh
#
# Run the same command again to update without starting the game. Options go after `sh -s --`:
#   --version vX.Y.Z[-pre]  install that release (or set RAMSHOOT_VERSION)
#   --force                 reinstall even when the installed version matches
#   --uninstall             remove what this script installed
#
# Manual replacements keep files you add or change beside the install.
# The native updater refuses a modified install. Uninstall leaves those files in place.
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

Installs or updates Ramshoot without starting the game. Run `ramshoot` to play.
  --version TAG   install release TAG, such as v0.5.8-alpha (default: latest)
  --force         reinstall even when TAG is already installed
  --uninstall     remove the app, the `ramshoot` command and the launcher entry
Manual replacements keep files you added or changed beside the install.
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

# The installer and the command on PATH share this script. A marker beside
# VERSION advertises --update. Never try the option on a legacy game to find out.
launcher_script() {
    printf 'launcher=%s\nversion_file=%s\n' "$(sh_quote "$launcher")" "$(sh_quote "$version_file")"
    printf 'protocol=%s\n' "$(sh_quote "$protocol")"
    if [ "$1" = wrapper ]; then
        printf 'installer=%s\n' "$(sh_quote "$INSTALL_URL")"
        cat <<'EOF'
case "${1-}" in
    --version) cat "$version_file" 2>/dev/null || echo unknown; exit ;;
    --update) shift ;;
    *) exec "$launcher" "$@" ;;
esac
if [ "$#" != 0 ] || [ -n "${RAMSHOOT_VERSION:-}${RAMSHOOT_RELEASES:-}" ] ||
    { [ ! -e "$protocol" ] && [ ! -L "$protocol" ]; }; then
    script=$(curl -fsSL "$installer") || exit $?
    printf '%s\n' "$script" | /bin/sh -s -- "$@"
    exit $?
fi
EOF
    fi
    cat <<'EOF'
for file in "$launcher" "$version_file" "$protocol"; do
    dir=${file%/*}
    if [ ! -f "$file" ] || [ -L "$file" ] || [ "$(CDPATH='' cd -P "$dir" && pwd -P)" != "$dir" ]; then
        printf 'ramshoot: cannot update an incomplete or symlinked install at %s\n' "$file" >&2
        exit 1
    fi
done
if [ ! -x "$launcher" ] || [ "$(cat "$protocol")" != 1 ] ||
    ! LC_ALL=C awk 'END { exit !(NR == 1 && /^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$/) }' "$version_file"; then
    printf 'ramshoot: cannot recognize this launcher or version. Run the installer with --force to repair.\n' >&2
    exit 1
fi
exec "$launcher" --update
EOF
}

write_wrapper() {
    bin_dir=$(pick_bin_dir)
    mkdir -p "$bin_dir"
    if [ -e "$bin_dir/ramshoot" ] && ! grep -qF "$WRAPPER_MARK" "$bin_dir/ramshoot" 2>/dev/null; then
        say "left $bin_dir/ramshoot alone: it was not written by this installer"
        return
    fi
    tmp_wrapper="$bin_dir/.ramshoot.$$"
    {
        printf '#!/bin/sh\n%s\n' "$WRAPPER_MARK"
        launcher_script wrapper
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
            kept_prefix='Ramshoot kept files'
            kept_name=Ramshoot
            ;;
        Linux)
            os=linux
            bundle=ramshoot-linux-x86_64
            data_home=${XDG_DATA_HOME:-$HOME/.local/share}
            dest=$data_home/ramshoot
            launcher=$dest/ramshoot-client
            version_file=$dest/VERSION
            kept_prefix=ramshoot-kept-files
            kept_name=ramshoot
            ;;
    esac
    protocol=${version_file%/*}/UPDATE_PROTOCOL
}

# A symbolic link could put the install and its lock in different directories.
check_dest() {
    if [ -L "$dest" ]; then
        die "$dest is a symbolic link; put the folder it points to in its place, then run this again"
    fi
    if [ -e "$dest" ] && [ ! -e "$launcher" ]; then
        die "$dest exists but is not a Ramshoot install; move it away first"
    fi
}

installed_version() {
    if [ -e "$launcher" ]; then
        cat "$version_file" 2>/dev/null || echo unknown
    fi
}

# newer A B: whether release tag A takes precedence over tag B under SemVer 2.0.0.
newer() {
    LC_ALL=C awk -v a="$1" -v b="$2" '
        function parse(t, core, pre,    i) {
            if (t !~ /^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$/)
                return 0
            t = substr(t, 2)
            i = index(t, "-")
            split(i ? substr(t, 1, i - 1) : t, core, ".")
            return 1 + (i ? split(substr(t, i + 1), pre, ".") : 0)
        }
        function digits(x) { return x ~ /^[0-9]+$/ }
        function cmp(x, y) {
            if (digits(x) && digits(y) && length(x) != length(y))
                return length(x) < length(y) ? -1 : 1
            if (digits(x) != digits(y))
                return digits(x) ? -1 : 1
            return x < y ? -1 : (x > y)
        }
        BEGIN {
            na = parse(a, ac, ap)
            nb = parse(b, bc, bp)
            if (!na || !nb)
                exit 1
            for (k = 1; k <= 3; k++)
                if ((c = cmp(ac[k], bc[k])) != 0)
                    exit (c > 0 ? 0 : 1)
            if (na == 1 || nb == 1)
                exit (na == 1 && nb > 1 ? 0 : 1)
            for (k = 1; k < na && k < nb; k++)
                if ((c = cmp(ap[k], bp[k])) != 0)
                    exit (c > 0 ? 0 : 1)
            exit (na > nb ? 0 : 1)
        }'
}

# Whether to leave the install at version $1 as it is, saying why. Only a release asked for by
# name may replace a newer one.
leave_installed() {
    if [ "$1" = "$tag" ] && [ "$force" = 0 ]; then
        say "Ramshoot $tag is already installed at $dest"
    elif [ "$explicit" = 0 ] && [ -n "$1" ] && newer "$1" "$tag"; then
        say "Ramshoot $1 at $dest is newer than the latest release $tag, so it stays; choose a release with --version"
    else
        return 1
    fi
}

inode_of() {
    # shellcheck disable=SC2012 # only the leading inode number is read
    ls -di "$1" 2>/dev/null | awk '{ print $1 }'
}

# move_exactly FROM TO renames FROM to the path TO, never into a directory that took TO's place.
move_exactly() {
    if [ -e "$2" ] || [ -L "$2" ]; then
        return 1
    fi
    moving=$(inode_of "$1")
    [ -n "$moving" ] || return 1
    mv "$1" "$2" || return 1
    [ "$(inode_of "$2")" = "$moving" ] && return 0
    if [ "$(inode_of "$2/${1##*/}")" = "$moving" ] && ! mv "$2/${1##*/}" "$1"; then
        printf 'ramshoot: error: %s went into %s/%s, which appeared meanwhile\n' "$1" "$2" "${1##*/}" >&2
    fi
    return 1
}

# drop_shipped DIR removes from the install at DIR what its release shipped, and nothing else:
# on Linux each file its SHA256SUMS.txt lists that still holds the listed bytes, on macOS the
# whole app while its code signature seal verifies. Succeeds when that leaves nothing.
drop_shipped() {
    if [ "$os" = macos ]; then
        if /usr/bin/codesign --verify --deep --strict "$1" >/dev/null 2>&1; then
            rm -rf "${1:?}"
        fi
        [ ! -e "$1" ]
        return
    fi
    sums=$1/SHA256SUMS.txt
    { [ -f "$sums" ] && [ ! -L "$sums" ]; } || return 1
    LC_ALL=C awk 'length($0) < 67 || substr($0, 65, 2) != "  " || substr($0, 1, 64) !~ /^[0-9a-f]+$/ { bad = 1 }
        END { exit bad || NR == 0 }' "$sums" || return 1
    if command -v sha256sum >/dev/null 2>&1; then
        hash=sha256sum
    else
        hash='shasum -a 256'
    fi
    # shellcheck disable=SC2086 # $hash is a command with its options
    (cd "$1" && find . -type f ! -path ./SHA256SUMS.txt -exec $hash {} +) |
        LC_ALL=C awk -v sums="$sums" '
            BEGIN { while ((getline line < sums) > 0) want[substr(line, 67)] = substr(line, 1, 64) }
            substr($0, 65, 2) ~ /^ [ *]$/ && substr($0, 67, 2) == "./" {
                path = substr($0, 69)
                if (want[path] == substr($0, 1, 64)) print path
            }' |
        while IFS= read -r rel; do
            rm -f "${1:?}/$rel"
            while case $rel in */*) ;; *) false ;; esac; do
                rel=${rel%/*}
                rmdir "$1/$rel" 2>/dev/null || break
            done
        done
    rm -f "${sums:?}"
    rmdir "$1" 2>/dev/null
}

uninstall() {
    if [ -e "$dest" ]; then
        parent=$(dirname -- "$dest")
        lock_install
        check_dest
        if drop_shipped "$dest"; then
            say "removed $dest"
        elif [ -e "$launcher" ]; then
            say "left $dest in place: it holds files that did not come with Ramshoot; remove it by hand once yours are saved"
        else
            say "removed Ramshoot from $dest and kept the files you added or changed there"
        fi
        exec 8<&- 9<&-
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

# Manual replacements and uninstall coordinate with both generations. The old
# updater locks the parent. The native launcher locks a persistent sibling file.
lock_install() {
    exec 9<"$parent" || die "could not open $parent"
    lock_fd 9
    lock=$parent/.ramshoot-install.lock
    if [ -L "$lock" ] || { [ -e "$lock" ] && [ ! -f "$lock" ]; }; then
        die "$lock must be a regular file"
    fi
    exec 8<>"$lock" || die "could not open $lock"
    lock_fd 8
    journal=$parent/.ramshoot-update.journal
    if [ -e "$journal" ] || [ -L "$journal" ]; then
        die "the game's last update of $dest is not finished: start Ramshoot once, then run this again"
    fi
}

lock_fd() {
    if command -v flock >/dev/null 2>&1; then
        flock -n "$1" && return
        say "waiting for the game to finish updating $dest"
        flock -w 300 "$1" && return
    elif command -v perl >/dev/null 2>&1; then
        perl -MFcntl=:flock -e '
            $| = 1;
            open(my $fh, "<&=", $ARGV[1]) or exit 2;
            for my $i (0 .. 300) {
                exit 0 if flock($fh, LOCK_EX | LOCK_NB);
                print "ramshoot: waiting for the game to finish updating $ARGV[0]\n" if $i == 0;
                sleep 1;
            }
            exit 1;' "$dest" "$1" && return
    elif [ ! -e "$dest" ]; then
        return
    else
        die "updating $dest needs flock or perl to wait for the game's own updater"
    fi
    die "the game is still updating $dest; run this again once it has finished"
}

# What the previous install held beyond its release stays, beside the new one.
keep_previous() {
    if drop_shipped "$work/old"; then
        return
    fi
    kept=$(mktemp -d "$parent/$kept_prefix.XXXXXX") || return 0
    if move_exactly "$work/old" "$kept/$kept_name"; then
        say "kept the files you added to or changed in your previous install at $kept/$kept_name"
    else
        rmdir "$kept" 2>/dev/null || true
    fi
}

# On any exit the previous install is back in place, or replaced by the new version, or kept
# and named. The work folder goes only once nothing else is in it.
finish_install() {
    rm -rf "${work:?}/x" "${work:?}/${bundle:?}.tar.gz" "${work:?}/SHA256SUMS.txt"
    if [ "$swapped" = 0 ] && [ -e "$work/old" ]; then
        move_exactly "$work/old" "$dest" || true
    fi
    if [ -e "$work/old" ]; then
        if [ "$swapped" = 0 ]; then
            printf 'ramshoot: error: your previous install is kept at %s; move it back to %s\n' "$work/old" "$dest" >&2
        else
            printf 'ramshoot: your previous install is kept at %s\n' "$work/old" >&2
        fi
    fi
    rmdir "$work" 2>/dev/null || true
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
    check_dest
    if [ "$action" = uninstall ]; then
        uninstall
        return
    fi

    # Hand off before resolving a release or taking the launcher's own lock.
    # A failed native update must never turn into a manual replacement.
    if [ "$force" = 0 ] && [ -z "$tag${RAMSHOOT_RELEASES:-}" ] &&
        { [ -e "$protocol" ] || [ -L "$protocol" ]; }; then
        /bin/sh -c "$(launcher_script update)"
        # Refresh a legacy command or add one to a drag-and-drop install.
        write_wrapper
        if [ "$os" = linux ]; then
            write_desktop_entry
        fi
        return
    fi

    command -v curl >/dev/null 2>&1 || die "curl is required"
    command -v tar >/dev/null 2>&1 || die "tar is required"

    explicit=1
    if [ -z "$tag" ]; then
        explicit=0
        tag=$(latest_tag)
    fi
    valid_tag "$tag" || die "not a release tag: $tag"

    seen=$(installed_version)
    if ! leave_installed "$seen"; then
        if [ -n "$seen" ]; then
            say "updating Ramshoot $seen -> $tag"
        else
            say "installing Ramshoot $tag"
        fi
        parent=$(dirname -- "$dest")
        mkdir -p "$parent"
        # Stage next to the destination so the final swap is a rename.
        work=$(mktemp -d "$parent/.ramshoot-install.XXXXXX")
        swapped=0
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
        lock_install
        check_dest
        current=$(installed_version)
        if leave_installed "$current"; then
            :
        elif [ "$current" != "$seen" ] && newer "$current" "$tag"; then
            die "Ramshoot $current was installed at $dest while this waited; run this again to replace it with $tag"
        else
            if [ -e "$dest" ]; then
                move_exactly "$dest" "$work/old" || die "could not move $dest aside"
            fi
            move_exactly "$new" "$dest" || die "could not move Ramshoot $tag into $dest"
            swapped=1
            exec 8<&- 9<&-
            if [ -e "$work/old" ]; then
                keep_previous
            fi
        fi
        finish_install
        trap - EXIT
        exec 8<&- 9<&-
    fi

    write_wrapper
    if [ "$os" = linux ]; then
        write_desktop_entry
        say "Ramshoot $(installed_version) is ready. Open it from your app launcher or run \`ramshoot\` to play."
    else
        touch "$dest" 2>/dev/null || true
        lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
        if [ -x "$lsregister" ]; then
            "$lsregister" -f "$dest" 2>/dev/null || true
        fi
        say "Ramshoot $(installed_version) is ready. Open it from Spotlight or Launchpad or run \`ramshoot\` to play."
    fi
    say "To update without starting the game, run \`ramshoot --update\` or repeat the install command."
}

main "$@"
