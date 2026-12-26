<img src="assets/brand/horizontal-red.svg" alt="Ramshoot" width="520">

Ramshoot is a 254-player first-person shooter built around 120 Hz conquest and a destructible voxel battlefield. The game and simulation are written entirely in Hirsel.

Install or update on Linux x86-64 or macOS Apple Silicon:

```sh
curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh
```

[Downloads](https://github.com/hirsel-lang/ramshoot/releases/latest) · [ramshoot.hirsel.ai](https://ramshoot.hirsel.ai/)

| Component | Specs |
| --- | --- |
| Linux desktop | Vulkan 1.3, Wayland and PipeWire |
| macOS backend | Metal 3, Cocoa and CoreAudio (Apple Silicon, macOS 26+) |
| Windowing and audio | Zero SDL3 dependencies |

See the [254-player benchmark](BENCH-254.md) for tick measurements and the [architecture](DESIGN.md) for implementation details.

## Install and update

The install command downloads the latest release, checks it against the release's `SHA256SUMS.txt` and installs it without `sudo`. Run it again, or run `ramshoot --update`, to update in place; it reports the old and new version and downloads nothing when you already have the latest. `ramshoot --version` prints the installed release.

| | Linux x86-64 | macOS Apple Silicon |
| --- | --- | --- |
| Requires | Wayland, a Vulkan 1.3 driver, PipeWire | macOS 26 (Tahoe) or newer |
| Game | `~/.local/share/ramshoot` | `/Applications/Ramshoot.app`, or `~/Applications` when `/Applications` is not writable |
| Launch | App launcher (XDG desktop entry and icon) or `ramshoot` | Spotlight, Launchpad or `ramshoot` |

`ramshoot` lands in `~/.local/bin` (on macOS, `/usr/local/bin` when that is on your `PATH` and writable). Pass options through `sh -s --`: `--version v0.5.8-alpha` installs a specific release, `--force` reinstalls and `--uninstall` removes the game, the command and the launcher entry.

```sh
curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh -s -- --uninstall
```

Run `ramshoot` to open the lobby, or `ramshoot --solo` for a local match with bots. Voice capture stays closed until you press Push-to-Talk or switch to Open Mic, keeping Bluetooth headphones in stereo audio mode until you talk.

### Manual downloads

The [latest release](https://github.com/hirsel-lang/ramshoot/releases/latest) has `ramshoot-linux-x86_64.tar.gz`, `ramshoot-macos-arm64.dmg`, `ramshoot-macos-arm64.tar.gz` and `SHA256SUMS.txt`.

- **Linux:** extract the tarball and run `./play-ramshoot.sh` inside it.
- **macOS:** open the `.dmg` and drag `Ramshoot.app` onto `Applications`. The alpha is ad-hoc signed, not notarized, so clear the download quarantine once before the first launch: `xattr -dr com.apple.quarantine /Applications/Ramshoot.app`. The install command needs no such step, because `curl` does not quarantine what it downloads.

## Play with friends

Press Esc in an online match to open the match menu (the match keeps running) and choose **Invite friends**. **Copy invite** copies a short message that names what it joins and where to paste it. What the invite joins depends on how you got into the match:

- **Your own server** (created with Create server, listed or private): friends join that server. **Copy code** copies the server code alone, which friends can also type into **Join with invite** on the **Servers** tab.
- **A squad** you launched into this match: friends join your squad, which takes them into the match. **Copy code** copies the squad code alone; friends type it on the **Squad** tab, not the Servers tab.
- **A public match**: friends join the same match while it is listed. A public match has no code to type, so only **Copy invite** is offered.

To join, open the **Servers** tab, click the field under **Join with invite** and paste the whole invite with Ctrl+V (Cmd+V on macOS). The button shows whether the invite is for a server, a squad or a match; press it or Enter. A match invite checks a fresh server list first and joins only that match, and only while it has room. If you are already in a squad, leave it before joining another squad. Practice runs on your own computer, so friends cannot join it. To group up before a match, create a squad on the Squad tab and share its invite the same way.

The server puts each new player on a team. To play on the other side, choose **Switch to Team A** or **Switch to Team B** in the match menu or on the Deploy screen, then confirm. You leave your squad and redeploy on the new side, and your score and stats come with you. Switching while you are in play counts as a death, as a redeploy does, so it can cost your old team a ticket. If the switch would make the teams uneven, a bot on the other side swaps with you; it is not counted as a death. When the teams are even and the other side has no bot, you stay. A squad that came in as a party keeps its side, and you cannot switch while you are down.

## Build from source

Install the [Hirsel toolchain](https://hirsel.ai/) and run these commands from the repository root on Linux x86-64. The client needs a Wayland session and a Vulkan 1.3 driver.

Game CI and playtest builds use Hirsel `bootstrap-c68e2bf5`. Its runner depends on `s3` 2.0.7, as recorded in `hirsel.lock` and `hirsel.test.lock`. If Hirsel reports a stale lock for a toolchain dependency, check the installed toolchain version before retrying.

To fill the package store used below, run `hirsel fetch . --locked --package-store .store`. Hirsel fetches Git dependencies at their locked commits.

`--locked` holds the build to `hirsel.lock` and, on a machine whose toolchain has a remote cache set up, lets release builds reuse its signed binaries. CI uses the shared `hirsel-package-store` action and checks the workspace with `--frozen`, which requires the full locked dependency closure to be available offline.

```sh
HIRSEL=${HIRSEL:-hirsel}
mkdir -p target
"$HIRSEL" build client_app --locked --package-store .store --release --target x86_64-unknown-linux-gnu -o target/ramshoot-client
"$HIRSEL" build server_app --locked --package-store .store --release --target x86_64-unknown-linux-gnu -o target/ramshoot-server
"$HIRSEL" launcher run target/ramshoot-client -- --solo
```

Start the client through `hirsel launcher run`, as the installed game does: its network grant needs the launcher's resolver, so the bare executable refuses to start. Arguments after `--` go to the game. Run it from the repository root, which the client's `Dir(".")` grant resolves to and where it finds `assets/`.

To run a dedicated match and the local interactive homepage, start the server and open `http://127.0.0.1:8080/`. The server runs directly, without the launcher.

```sh
./target/ramshoot-server --bind 127.0.0.1:27015 --http-bind 127.0.0.1:8080
```

Join the match with the client from another terminal at the repository root; `--connect` takes the lobby URL, mints a join ticket there and plays at the UDP endpoint the lobby returns.

```sh
HIRSEL=${HIRSEL:-hirsel}
"$HIRSEL" launcher run target/ramshoot-client -- --connect http://127.0.0.1:8080
```

Build the landing page and icons into `target/site/srv`, then serve that directory on port 8080:

```sh
hirsel run site_build --locked --package-store .store
hirsel build site_server --locked --package-store .store -o target/site/ramshoot-site
(cd target/site/srv && ../ramshoot-site --http-bind 127.0.0.1:8080)
```

Each push to `main` that touches the site deploys it with `.github/workflows/site.yml`; see `deploy/README.md`.

Run the tests of one or more workspace members, or of all of them when none is named:

```sh
bash deploy/qualify-release.sh game_rules vehicles
```

### Benchmark Last Call

From the repository root, start the release client directly through Hirsel to bypass the packaged desktop updater. The first command opens a window. Press Esc to abort. The second runs a short headless check.

```sh
hirsel launcher run target/ramshoot-client -- --benchmark last-call
hirsel launcher run target/ramshoot-client -- --benchmark last-call --headless --null-audio --frames 90
```

The scripted engineer fires an RPG at the freight, sprints up the ramp and trades bursts at the bridge. The socket-free match runs 11 bots, visibility, physics and snapshots at a fixed 60 simulation ticks per game second. The client presents the resulting views with the regular HUD, renderer and available game audio. No lobby, microphone or settings writes. Both modes use the saved window size, quality and frame cap. Desktop also applies display placement and VSync. Headless skips music and display sync. Both omit the headless loop sleep.

The run exits after 930 submits, including 30 warmup frames. `--frames 60..930` samples the whole route with fewer pictures and more ticks per frame. Use short runs for functional checks. Compare matching frame counts, input hashes, scenario versions, audio and actual `profile_frames` targets with zero target changes. Check the reported waypoints, visibility, shots and terrain edits for gameplay changes between builds.

The benchmark enables `--profile-frames` and adds per-phase wall times and counts strictly above 5 and 8.33 ms. The local simulation and session run synchronously. Their cost is in `cadence` and `active`. The phase metric `client_active` subtracts `simulation` from `active` to isolate client-side work. These are elapsed times, including any scheduling delays. Software Vulkan runs cannot establish hardware frame rates.

### Profile client frames

Run a release build from the repository root. Replace `--solo --bots 11` with your usual launch options to profile desktop play. Omit `--frames` to collect until you quit.

```sh
hirsel launcher run target/ramshoot-client -- --solo --bots 11 --frames 3600 --profile-frames
hirsel launcher run target/ramshoot-client -- --headless --solo --frames 150 --bots 11 --null-audio --profile-frames
```

The client writes one timing report to stdout on exit. Profiling leaves VSync, the frame cap and render settings alone. Compare runs with matching backend, output and scene sizes, scale, MSAA, shadows and presentation settings. A nonzero `target_changes` means settings or dimensions changed during measurement. Software Vulkan is useful for diagnosis only.

All times are monotonic wall nanoseconds on the client thread. `cadence` spans consecutive frame ends after the cap wait, including retries. `unpaced` removes cap, headless and retry sleeps. `active` also excludes frame acquisition, explicit GPU idle waits and CPU submission. Acquisition and submission can block on presentation. Gfx exposes neither isolated VSync wait nor hardware GPU execution time. Audio and session rows cover work on this thread only.

The first 30 submits warm up the client. Nearest-rank p50, p95 and p99 use the latest 32,768 measured intervals at most. Maxima and counts over the 200, 120 and 60 Hz budgets (5, 8.333… and 16.666… ms) cover every measured interval. Read the `worst_frame_ns` column down the stage rows to account for the slowest interval. Fewer than 100 samples make p99 the window maximum.
