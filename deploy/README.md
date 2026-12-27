# Ramshoot on Fly.io

Run `./deploy/deploy.sh` from the checkout to build the locked Linux release,
deploy one match Machine in Amsterdam (`ams`), and upsert the DNS-only Cloudflare
records. The script uses `hirsel` from `PATH` (or `HIRSEL`), the package store in
`.store` (or `PACKAGE_STORE`), an authenticated Fly CLI in the `personal`
organization, and `~/.config/hirsel/cloudflare.env`.

To update just the existing game Machine after an approved release, use
**Deploy published Ramshoot server** on `main`. Supply `linux_sha256` from the
Linux archive you tested with two clients. This manual job downloads GitHub
Latest and checks that digest before extracting the server. It uses the
repository's `FLY_API_TOKEN` for `hirsel-ramshoot` and keeps the existing public
IPv4 address. It leaves the site and DNS alone. Publishing a release never
starts this job.

The container starts `ramshoot-server --fly` as UID and GID 65534. The featured
match opens on UDP 27015 with Last Call at Knock Pass in daylight. Its 12 seats
start filled with bots. Humans take their places, and the round starts when a
human deploys. Last Call runs at 120 Hz on the lead unit. Classic modes default
to eight shards. Use `--shards 1..8` to override either default. The server requests
212,992-byte UDP socket buffers, the Machine's kernel limit. HTTP listens on
`0.0.0.0:8080`.

With `--fly` first, a nonempty `FLY_MACHINE_ID` or `FLY_APP_NAME` makes the server
resolve `fly-global-services` at startup. The primary and room sockets bind to
the first IPv4 answer. A lookup failure or no IPv4 answer exits with status 1.
Outside Fly the same container binds UDP on `0.0.0.0`. The region comes from
`FLY_REGION`, defaulting to `fra` when absent or empty. The deploy script sets
`RAMSHOOT_UDP_IPV4` to the dedicated public address clients use for every port.

Quick Play prefers joinable matches with people in them. When none has people,
it requests a public Last Call room on the featured map. Use `--fly --map swiss-works`
to feature the bridge again. Public and player-created rooms each use a
port from 27016 through 27023. To start the featured match with classic rules,
append `--mode conquest` or `--mode breakthrough` to `--fly`. Both start with
64 bots and allow up to 254 humans. The public room default stays Last Call.

The client or lobby must call `GET https://ramshoot.hirsel.ai/status.json` before
connecting to `ramshoot.hirsel.ai:27015` over UDP. Fly Proxy can wake a stopped
Machine on HTTPS, and raw UDP cannot wake it. The status response gives the
public endpoint and the live human and bot counts.

The server exits successfully after 600 seconds of inactivity once no human
is connected. If a client
vanishes without disconnecting, the server releases its slot after 30 seconds
without authenticated UDP. Fly restarts the Machine on failure. Its periodic
`/readyz` check, health, status and site replays leave the idle timer alone.
A stopped Machine still retains
its dedicated IPv4 allocation.

## Site

The landing page and icons are a separate Fly app, `hirsel-ramshoot-site`
(`deploy/site`). `site_build` assembles the page, icons and `install.sh` into
`target/site/srv`. The `site_server` image uses the game server's pinned Ubuntu
base for its dynamic loader and glibc. Before deployment, CI runs the container
and compares its page and installer with the built files. The server reads
the tree once at startup and answers only exact paths from it, sends the
page with `no-store` and its Content-Security-Policy, answers everything else
with `must-revalidate` and an ETag, gzips text when the client accepts it, and
redirects `/play` and everything below it to `/`. The game server answers every
GET it does not route itself with `fly-replay: app=hirsel-ramshoot-site`, and Fly
Proxy replays the request to the site app, so the site shares the
`ramshoot.hirsel.ai` origin with the lobby and `/status.json`, and a site deploy
never restarts a match. The page points players to the desktop downloads in the
latest GitHub release.
`.github/workflows/site.yml` runs `deploy/deploy-site.sh` on each push to `main`
that touches `site/`, the brand assets, the two site packages or the site deploy
files, using the `FLY_SITE_API_TOKEN` deploy token scoped to the site app, then
checks that `ramshoot.hirsel.ai` serves the new `index.html` and `/install.sh`.

Run `curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh` to install or update.
On a managed install with `UPDATE_PROTOCOL` set to `1` beside `VERSION`, both
the installer and `ramshoot --update` call the bundled launcher with `--update`.
It uses the same updater as the in-game button and returns to the terminal.
Run `ramshoot` to play. A native error ends the update.

First installs, older builds without that marker, `--force`, `--version TAG`,
`RAMSHOOT_VERSION` and custom `RAMSHOOT_RELEASES` feeds use the shell installer.
It resolves an unpinned tag from `/releases/latest`, checks the tarball against
`SHA256SUMS.txt` and keeps added or modified files beside the new install.
Manual replacements and uninstall lock both the parent directory and the
native launcher's sibling `.ramshoot-install.lock` file. If an update journal
remains, start Ramshoot to finish recovery before trying again.

Run `bash deploy/test-installer.sh` on Linux to test both install layouts with
local archives and stand-in launchers.

## Native desktop launcher

The desktop entry point is a standalone Hirsel program in `deploy/launcher`.
It uses the pinned `hirsel.ai/app_launcher@1` package at revision
`3f967c2c1a14d16853faf37c0387cb1e6f4f45ff`. On Linux,
`ramshoot-client` starts the game through `libexec/hirsel`. On Apple Silicon,
`Ramshoot.app/Contents/MacOS/Ramshoot` starts the signed standalone game
directly in `Contents/Resources`. The game resolves hostnames using its own
network grants. The bundled runtime remains part of the update layout.

The launcher finds its install parent from its own executable on every start, so
an unpacked or renamed bundle remains portable and a PATH symlink does not
change the selected install. Interactive launches preserve every argument,
working directory and lobby override. `--version`, `--solo`, help, headless and
capture launches keep their existing behavior. Interactive launches receive an
update channel and the native package handles checks, verified downloads,
atomic replacement, rollback and restart confirmation. Managed Linux installs
live under `XDG_DATA_HOME` or `HOME/.local/share`. Managed macOS installs live
under `/Applications` or `HOME/Applications`.

After the launcher acknowledges the first queued frame, the lobby checks for a
new version on entry and at most once an hour in the background. The version
button briefly animates when a new release is available. Opening it reuses a
check in progress or an offer less than 15 minutes old. Only a player action
can start a download or restart the game.

Build the standalone members with the shared Hirsel kit and the pinned lock.
The approval digest is tied to the manifest and target.

Linux release builds add one deterministic runtime preparation step after the
`bootstrap-e53f1099` seed is installed. `deploy/prepare-wayland-hirsel.sh`
applies `deploy/wayland-e53f109959.patch` to the public Hirsel revision
`e53f109959f56bf63b107b903ac2c7a58beebdcf`, rebuilds only the direct shell,
and stages the patched launcher and `toolchain/tasks-shell` under the runner's
temporary directory. The seed archive is pinned to
`923385bab5cdf76405d241393de6a2aa6586e42a5abf4c587daec54620f95083`, the
patch to `19654f3389f2582bdabfc4638feb1873facfb3e4f4a04425030b8a8eff5c510e`,
and the resulting `tasks-shell` to
`2b79b916dfe51d6ed61dff65b18cfd8dc0d47879cb81f264e7d7e0daf8aac578`.
This raises the Wayland event queue past 64 records without adding a binary to
the repository. The helper also accepts `HIRSEL_WAYLAND_SEED_ROOT` for the
already-unpacked setup action root, which is how the GitHub workflow avoids a
second seed download.

```sh
cd deploy/launcher
hirsel fetch . --locked
hirsel build linux --release --grant Exec=host --target x86_64-unknown-linux-gnu --frozen \
  -o /tmp/ramshoot-client \
  --approve sha256:06c4bf125a3ef302b63a8793c1b993d8e5662763d3b5c5e2f4706ead46718a58
hirsel build mac --release --grant Exec=host --target aarch64-apple-darwin --frozen \
  -o /tmp/Ramshoot \
  --approve sha256:01316f6e808c3ae3fd97f611b7cc424b8136d056de397b679ade4dae91f011a5
```

The package grants the launcher a writable installed view one directory above
the Linux executable and three directories above the macOS executable. It uses
`/tmp` on Linux and `/private/tmp` on macOS because macOS `/tmp` is a link.
When building `client_app` on macOS, pass `--rebind-dir temporary=/private/tmp`
so the game can open the same directory as the launcher at startup.

Both launchers use the same release configuration and argument handling in
`deploy/launcher/common`. Its `ramshoot_bundle_contract` test checks both layouts,
executable paths, argument forwarding, Finder filtering and install locations.
The release job packs ustar archives so launchers from v0.10 can read long
filenames. It passes the finished archive through the native updater's
`validate_bundle` in an empty staging directory, checks the extracted files
against the manifest and starts the extracted launcher. The separate system
tar check covers first installs. The upstream `app_launcher` package tests
interruption, rollback and restart confirmation.

### Test a packaged Linux client

Run `bash deploy/test-desktop-e2e.sh /path/to/ramshoot-linux-x86_64` after
extracting the release archive. Install `weston xvfb xauth xdotool mesa-vulkan-drivers`
alongside the Linux client dependencies. The test uses an isolated home, muted
audio and software Vulkan. It runs Weston inside Xvfb so the Wayland client has
a keyboard and mouse that can actually enter relative pointer mode.

With the included server, the test joins Knock Pass on loopback through Quick
Play, waits for a connected player and clicks Deploy. It also starts a separate
Practice game, which is the only scenario for client-only bundles. Both paths
move, aim, fire and swing the equipped pickaxe. The online test equips it with
the grave key and Practice scrolls up one notch from the rifle. The test pauses without mouse
motion, then resumes and requires a second pointer lock. Each run must submit
120 frames including both a first-person swing and the pause menu arrow, and
report at least ten late pointer polls after warmup.

The same test runs the packaged client at a fixed mine face. Seven Vulkan
frames follow the swing, chipped cell, carried block, invalid target, placement
preview and repaired wall. The test compares the actual face pixels and checks
the server journal, held mesh and inventory. To keep the pictures, run
`ramshoot --headless --null-audio --capture-hero /tmp/blocks:mine` on Linux.
The Linux release job runs both checks before uploading the archive.

## Releases

1. Run **Build Ramshoot playtest artifact** at the release commit with
   `version` set to the tag and `build_macos` on, then confirm the run built that
   commit and wait for it:

   ```sh
   gh workflow run build-client-artifact.yml --ref main -f version=v0.5.8-alpha -f build_macos=true
   gh run list --workflow build-client-artifact.yml --limit 1 --json databaseId,headSha
   gh run watch <run-id> --exit-status
   ```

   Thirteen Linux qualify shards run every workspace law fresh in release mode
   (`--frozen` on ephemeral runners, only executed verdicts, the loopback soak required), and the
   Linux and macOS builds run beside them on the same commit and toolchain. The
   run takes as long as its slowest shard. The shards and builds
   share one fail-fast matrix, so the first failed job cancels every running and
   queued job and the run fails within minutes. Within a shard each member's
   laws run with `--fail-fast`: after the first failed law no further law of that
   member starts, and the log names each one left unstarted as `NOT RUN`. The bundles upload before
   the shards finish, so a run's artifacts are qualified only once the whole run
   has succeeded. The `version` input fills each bundle's `VERSION` file and the
   app's `CFBundleShortVersionString`; the macOS job also builds the
   drag-to-Applications `ramshoot-macos-arm64.dmg`.
2. Publish that run: `deploy/publish-release.sh v0.5.8-alpha <run-id> [notes.md]`.
   It requires a successful run whose bundles carry that tag, and one successful
   job for each qualify shard in the workflow at the built commit plus both
   builds, so it refuses a run whose shards were skipped or missing. It refuses a
   tag that points elsewhere, writes `SHA256SUMS.txt` over both tarballs and the
   disk image, and creates the release as latest.

   For an opt-in playtest, use
   `deploy/publish-release.sh --prerelease v0.10.0-alpha.1 <run-id> notes.md`.
   The same job, tag and bundle checks apply. This mode requires nonempty notes,
   refuses to overwrite an existing release and passes `--prerelease --latest=false`
   to GitHub so the installer's latest release stays unchanged.

`bash deploy/test-release-helpers.sh` uses the installed Hirsel CLI to read
workspace members with `hirsel config export` and verify the qualify matrix.
It checks the fail-fast matrix with and without macOS and uses stubs for
publishing and law execution. The first run may fetch the matrix tool's locked
Hirsel YAML package from GitHub. It needs no game package store or GitHub login.
