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
and compares its page, script and installer with the built files. Chrome plays
the served Hall A3 scene at desktop and mobile widths, with and without
reduced motion. Hovering over an intact block must leave its pixels unchanged.
Clicks and taps must visibly damage the building, Rebuild must restore its
original appearance, and Enter must break a block. The server reads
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
checks the deployed `index.html`, `site.js` and `install.sh` by content hash.
Use `[skip site]` in the pushed commit message to update the toolchain without
deploying. Manual dispatch still deploys the site.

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
It uses the workspace copy of `local/app_launcher@1` in
`deploy/launcher/app_launcher`. This copy matches the published Hirsel
bootstrap and validates the paths in the signed macOS bundle. On Linux,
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

CI, site builds and both desktop bundles use `bootstrap-3900f90c`. Its Linux
runtime grows the Wayland event queue as needed. The release workflow builds both
launchers from source with the committed lock. It copies the Hirsel executable,
license and notices from the verified seed archive.

Build the standalone launchers with that seed and the committed lock.
Use `hirsel build --plan` to inspect the declared grants.

```sh
cd deploy/launcher
hirsel fetch . --locked
hirsel build linux --grant Exec=host --target x86_64-unknown-linux-gnu --frozen \
  -o /tmp/ramshoot-client
hirsel build mac --grant Exec=host --target aarch64-apple-darwin --frozen \
  -o /tmp/Ramshoot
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
tar check covers first installs. The launcher test sources in
`deploy/launcher/app_launcher/tests` cover interruption, rollback and restart
confirmation.

### Test a packaged Linux client

Install `weston xvfb xauth xdotool mesa-vulkan-drivers curl libfaketime` alongside
the Linux client dependencies. Extract the release archive and run
`bash deploy/test-desktop-e2e.sh /path/to/ramshoot-linux-x86_64`.
The test uses an isolated home, muted audio and software Vulkan. It runs Weston inside Xvfb so the Wayland client has
a keyboard and mouse that can actually enter relative pointer mode.

With the included server, the test clicks Quick Play in an empty lobby, waits
for the new public room to admit the player and clicks Deploy. It also joins
the primary match directly with `--connect` and submits 30 headless frames.
Both routes must render a live player with input acknowledged by the server.
Windowed play must also receive confirmation of a shot.
Both paths run with synchronized clocks, then with the server two minutes
ahead and two minutes behind the client, well beyond a ticket's 30-second
lifetime. Only the server's wall clock changes. The test checks the lobby's
HTTP `Date` header before each playthrough.

A client-only archive runs Practice locally unless `RAMSHOOT_TEST_SERVER`
names a dedicated server. CI builds that server from the same commit even
when it is omitted from the download, so every Linux build runs both routes.

Each playthrough starts its own Weston seat to reset relative mouse motion.
The test also starts a separate Practice game. Each windowed run moves, aims, fires and swings the equipped pickaxe.
Online play equips it with Mouse 4 and Practice scrolls up one notch from the
rifle. The test pauses without mouse motion, then resumes and requires a second
pointer lock. Each windowed run must submit 120 frames including both a
first-person swing and the pause menu arrow, and report at least ten late
pointer polls after warmup.

The same test runs the packaged client at a fixed mine face. Ten Vulkan
frames follow the swing, chipped cell, carried block, invalid target, placement
preview, repaired wall and all three hits to break the patch. The test compares the actual face pixels and checks
the server journal, held mesh and inventory. To keep the pictures, run
`ramshoot --headless --null-audio --capture-hero /tmp/blocks:mine` on Linux.

The Engineer capture starts further than arm’s reach from the same wall.
It holds the first left click across recovery, throws the spare with a second
click, backs away and uses one right click. Eleven frames check flight, distinct
attachments, the moving hands, both blasts and the opening in the wall.
Run `ramshoot --headless --null-audio --capture-hero /tmp/breach:packs` on Linux.

The combat capture seats two opponents with fog of war enabled. Both send
inputs and receive snapshots. An assault rifle burst downs the target, then
a separate scoped shot kills an opponent outright. Nineteen captured frames show
the hit, fall, ground contact and aftermath. The test checks the silhouette,
submitted dust and spatial sound command against the contact frame. It also
checks that the fatal fall finishes after replication stops. The red uniform
must remain visible two seconds after impact. Two later pictures must show a
progressive fade into the uncovered path before the body disappears.
In a third run the shooter switches to a grenade and throws it just beyond
the fallen opponent. The submitted body must lift and return to rest once.
Run `ramshoot --headless --null-audio --capture-hero /tmp/bodies:falls` to
keep the images under `/tmp/falls` on Vulkan or Metal. The Linux release job
runs these checks before uploading the archive.

Run `ramshoot --headless --null-audio --capture-hero /tmp/collapse:pine` to
follow the four cuts through a Knock Pass pine. Eight pictures show the
tree from the road. Two show the opposing player's view. The test checks
the moving crown, timber crossing three height bands over the road,
the stump left in the mesh, the wound on the host and
the lost health on the rendered bar. All three clients receive the edits.

Run `ramshoot --headless --null-audio --capture-hero /tmp/lamp:cliff`
to watch a second player mine the Knock Pass lamp beside the rock face.
At both 60 and 120 Hz, four pictures show the intact post, the cut, the
light in motion and the remaining footing. The test checks the actual
submitted pixels, the falling draw, the host and both players’ terrain.

Run `ramshoot --headless --null-audio --capture-hero /tmp/shed:roof`
to watch two players cut a village shed loose. The 60 Hz witness receives
every snapshot. At 120 Hz the witness loses the first roof packet. Both
runs check the submitted timber and snow volumes and their height as the
terrain mesh gives way to the falling roof. The twelve pictures cover the
standing shed, the handoff, the fall and the cleared street.

Run `ramshoot --headless --null-audio --capture-hero /tmp/rescue:pull`
to see a rescue through the eyes of the casualty. The five pictures cover
the knockdown, draw, moving pull, return shot and release. A hit must reach
the opponent and light the reticle. A click after release must spend no ammo.
The packaged Linux client runs these sequences before the Wayland playthroughs.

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
   Linux and macOS builds run beside them on the same commit and toolchain.
   The macOS job also runs the particle coverage, initial vault velocity and
   cover plant timing tests on Apple Silicon before packaging the client.
   The run takes as long as its slowest shard. The shards and builds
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
