<img src="assets/brand/horizontal-red.svg" alt="Ramshoot" width="520">

Ramshoot is a first-person shooter in a destructible alpine valley. In **Last Call**, two crews of six race to a bell. Drag a downed teammate into the circle before your crew takes it and the bell rings them back to their feet.

**[Install the latest alpha](#install-the-published-alpha)** · [Build from source](#try-last-call-on-main) · [Play on one machine](#play-on-one-machine)

## Knock Pass

Choose **Knock Pass** in Practice or run `ramshoot --solo --map knock-pass`. Two crews start in villages on opposite sides of the mountain. The bell hangs in the freight station under the ridge.

Climb over the saddle, take a longer trail around either shoulder of the ridge, follow the blue railway underground, or head into the mine under the amber lamps. At the gold seam, swing your pickaxe as you walk into the wall. Each hit clears another half metre of passage. Anyone can hear you coming and use the hole you leave behind.

At the station, look for daylight between the planks of the loading bay on either approach. Cut the top plank for a shot at the bell. Cut the one below it to pull a teammate through. Anyone on the far side can shoot back.

**Watch the supports.** Try taking the walls out from under a village shed. One post can carry a short awning. Leave a snow-covered roof balanced on it and the joint can give way while part of the wall is still standing. A second post near the free end takes some of the weight. Steel reaches farther than timber.

Cut through a roadside pine and watch where the trunk lands. It can catch on the stump, tip across the road and hit someone well outside the shadow of the crown. Listen for the crack as it lets go and a second impact where the tip lands.

If a roof catches on two unevenly spaced posts, the heavy corner can swing down diagonally. A wall can stop it. A heavy strike can kill. Watch for cover after the dust clears, too. A brick that settles into the road still takes two swings to break. Timber takes one.

Every class carries a pickaxe. Scroll through your weapons or press **Q** to cycle. **Mouse 4** (the thumb button) selects it directly. Click **Mouse 1** to swing once or hold to keep swinging. You can step or turn into a hit during the downswing. The first thing you hit stops the strike, so you can chip a block or hit someone in reach. Press **1** to go back to your primary.

**Take the wall with you.** Break a block to collect one piece. You can carry six per life. Press **Q** once from the pickaxe or **6** from any weapon to draw the stack. Aim at a face within 3.25 m. A green outline shows the exact spot. Click **Mouse 1** to place one half-metre block. Your newest piece goes first. When your hands are empty, the pickaxe comes back.

Chip a firing slit and close it after the shot. Stack two blocks for cover, build steps from the ground up or hang a patch from a beam, even underground. Rock and soil will hold a block on top. To hang one from the side or underneath, aim at a solid part of the frame. Glass, lamps and branches give you nothing to fasten to. Anyone can break and reuse what you place. If someone knocks out the supports, the rest can come down too. Barricade a doorway, stairway or the bell itself. Only the space needed to spawn or already occupied by a player or vehicle has to stay clear.

Aim within **3.25 m** to bring up the pick ring. Small nicks on the ring show your progress. Dirt, snow, shale, sandbags, wood, glass and lamps break in **one hit**. Brick and asphalt take **two**, concrete takes **three**, and steel and painted metal take **four**. You can finish a block someone else started. A bar across the ring marks bedrock or the footing under a spawn.

A freshly dug bank shows bare soil. Grass spreads from a nearby grassy top into a sunlit cut over time. Rock, tunnels and submerged ground stay bare.

**Breach a wall.** As an Engineer, press **4**. Click **left mouse** to toss a pack. It arcs down and sticks to the first wall, floor or vehicle it hits. Click again to throw the spare. Back up, then click **right mouse** once to set off both. The radio also works on a single pack, even in midair. Give yourself room for the blast.

Choose any of the five maps in **Practice → Setup** or **Create server**. Both `ramshoot --solo` and `ramshoot-server` accept `--map` with `swiss-works`, `knock-pass`, `dry-quarry`, `alpine-viaduct` or `night-yard`. Last Call is available on Swiss Works and Knock Pass. Breakthrough is available on Dry Quarry, Alpine Viaduct and Night Yard. Every map except Knock Pass supports Conquest.

Look for the outer canal crossings on Swiss Works, the stairways from the Alpine bridges into the gorge, the rim road and hairpin in Dry Quarry, and the stepped loading bays in Night Yard. The deployment map and the map in play both point north.

For multiplayer, choose **Create Server → Last Call → Knock Pass** or add `--map knock-pass` to the Last Call server command below. Use matching clients and servers from the same release.

## Your first crossing

Follow the red truss to the middle of Rivet Field on Swiss Works. One player can take the bell. Leave someone in the circle while the others cover the approaches.

- **Take it.** Stay inside with no living enemy for **three straight seconds**. More teammates won't speed it up. An empty or contested circle resets the take.
- **Hold it.** The ring revives your downed teammates inside. From then on, each second your crew occupies the circle alone earns **one point**. Empty or contested time earns nothing. Kills don't score for the team.
- **Steal it back.** Stepping in stops the other crew scoring. Clear them out and hold for three seconds to change ownership and ring your own crew back. Walking out and back into a circle you already own won't revive anyone.

**Cover the pull.** When a teammate drags you, your pistol comes up. Click once per shot and use the rounds still in the magazine. Your rescuer chooses where you go. You can look and fire in a limited arc, and your bleed-out clock keeps running. The pistol goes away as soon as the pull ends.

First to **90 points** wins. After four minutes, the trailing crew gets one 15-second extension if they're in the circle and can still tie, including time to take it. A tie with someone inside also goes to overtime. Higher score wins at the final horn. A tie stands.

### Keyboard and mouse

| Action | Default controls |
| --- | --- |
| Move | **WASD** and mouse look. Hold **Shift** to sprint, **Ctrl** or **C** to crouch, **Z** to lie prone. Press **Space** to jump or vault a low obstacle. |
| Shoot | Hold **right mouse** to aim, **left mouse** to fire. **R** reloads, **1** and **2** select primary and sidearm. Tap **middle mouse** to ping. |
| Pickaxe | Cycle with the **wheel** or **Q**, or equip with **Mouse 4**. **Left mouse** swings. Walk into the gold seam while swinging to tunnel. |
| Blocks | **6** or cycle once past the pickaxe with **Q** or the wheel. **Left mouse** places one, **right mouse** puts it away. Engineers can press **6** again to cycle through a wall, ramp and walkway. |
| C4 | As an Engineer, press **4**. **Left mouse** throws one sticky pack. **Right mouse** sets off all your live packs. |
| Rescue | Within 2 m of a downed teammate, hold **F** and move to drag them. Release to let go. While being pulled, click **left mouse** to fire your pistol. As a Medic, hold **E** at the revive prompt for 2.5 seconds. After a save, tap **K** at the prompt to thank your rescuer. |
| Get help | Hold **H** to bandage. When down, tap **H** to call a medic. Hold **E** to give up. |
| Look up controls | Hold **F1** for controls or **Tab** for scores. **Esc** opens the menu. Online play continues. |

### Check your resolution

Open **Settings → Video** to see your monitor's pixel dimensions, the game's output and the resolution it renders internally. At 200% a 1920×1080 output renders at 3840×2160, four times the pixels. **Use Balanced** caps the pixel count at the equivalent of 1080p and remembers your Manual settings. Choose **Borderless** to fill the monitor.

### Talk and listen

Hold **B** or **Caps Lock** for squad radio. Hold **V** to talk nearby. While you're alive, opponents within 35 m can hear you. When down, hold **V** to call only living teammates nearby, even with open mic selected.

In **Esc → Voices**, mute an individual player for this match. In **Settings → Microphone**, choose push to talk or open mic and its channel. Set **Mic level** to zero to mute yourself. Switch **Hear squad voice** and **Hear nearby voice** independently, or turn **Audio → Voice chat** down to zero to silence both. You can play without a mic.

## Try Last Call on main

Use Linux x86-64 with Wayland, Vulkan 1.3 and PipeWire. On Debian or Ubuntu, install `libvulkan-dev libwayland-dev libxkbcommon-dev libpipewire-0.3-dev`. The [CI workflow](.github/workflows/ci.yml) pins the [Hirsel](https://hirsel.ai/) build that matches the workspace locks.

Run from the repository root so the game finds `assets/`. The launcher supplies the network resolver.

```sh
mkdir -p target
hirsel fetch . --locked --package-store .store
hirsel build client_app --frozen --package-store .store -o target/ramshoot-client
hirsel launcher run target/ramshoot-client -- --solo
```

**Solo** starts you on Assault with 11 bots. Use `--solo --bots 0` to learn the bridge alone. Counts from 12 to 253 select classic Conquest.

### Play on one machine

Both release tarballs include a matching dedicated server. In the extracted directory, run the server in one terminal and open a client in another. Repeat the client command for a second player.

```sh
./ramshoot-server --mode last-call --tick-hz 60 --http-bind 127.0.0.1:8080 --room-ports 27016-27017
./ramshoot-client --lobby http://127.0.0.1:8080
```

If you're building from source, exit practice and start the matching server in the first terminal.

```sh
hirsel build server_app --frozen --package-store .store -o target/ramshoot-server
./target/ramshoot-server --mode last-call --tick-hz 60 \
  --bind 127.0.0.1:27015 --http-bind 127.0.0.1:8080 --room-ports 27016-27017
```

From the repository root in another terminal, open the local lobby. Run the same command again in a third terminal for a second player.

```sh
hirsel launcher run target/ramshoot-client -- --lobby http://127.0.0.1:8080
```

- **Quick Play** prefers matches with people. In an empty lobby it requests a Last Call room. Choose a kit and **Deploy**. The first deployment starts the clock. A second player can join mid-round and replace a bot.
- **Practice vs bots** stays offline. **Setup** also offers Conquest and Breakthrough. For a shared game with your own rules, choose **Create server**. To start the primary match in a classic mode, use `--mode conquest` or `--mode breakthrough`.
- **Direct join** skips the menu. Replace `--lobby` with `--connect` at the same HTTP address to enter the primary match on UDP 27015. Quick Play rooms and custom servers use one extra UDP port each. Both clients must use the same lobby. Plain HTTP requires a literal loopback address.

### Invite a friend and play again

In a match, choose **Esc → Invite friends → Copy invite**. Paste the whole message in the other client's lobby and press **Enter**. In a custom Last Call room the invite requests your bank if there's space. **Copy code** leaves the side to the server. A squad invite joins the squad. A match invite works while that match is listed and has room.

At the results screen, **Play again** or **Enter** starts another practice round or votes for another Last Call online. The winning vote decides the next round. In a room, choose **Stay North if open** or **Stay South if open** to request your bank for a rematch.

## Install the published alpha

[Download the latest alpha](https://github.com/hirsel-lang/ramshoot/releases/latest) for Linux x86-64 or Apple Silicon on macOS 26 or newer. To install or update without `sudo` and play with 11 bots, run

```sh
curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh
ramshoot --solo
```

The lobby checks for new releases in the background. Click the **Update** notice to see the new version. On a managed install, choose **Update & restart** when you're ready. The game won't download or restart on its own.

Use `ramshoot --version` to check your version. Run `ramshoot --update` or repeat the install command to update without opening the game. Run `ramshoot` to play. Current builds use the same updater as the in-game button. The installer checks `SHA256SUMS.txt` on first install and when upgrading older builds.

Online play needs a matching client and server. Update both to v0.18.1-alpha for matching terrain and falling hazards. To uninstall, run `curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh -s -- --uninstall`.

## Benchmarks

See the [design](DESIGN.md), [Last Call server probe](BENCH-254.md#last-call-on-the-bridge) and [254-player measurements](BENCH-254.md). For desktop performance, start with the [scripted crossing](#benchmark-last-call).

### Benchmark Last Call

Run `ramshoot --benchmark knock-pass` to cross the village, dig through the seam and reach the station under fire. Version 5 equips the pickaxe, swings through eight half-metre layers, fires an RPG from cover and contests the bell. Run `ramshoot --benchmark last-call` for the version 4 bridge crossing. Both tracks keep their recorded inputs and weapon spread when the terrain version changes. Damage, cover and bot decisions still play out during the run. For a profile of your own round, run `ramshoot --solo --map knock-pass --profile-frames` and quit normally.

From the repository root, start the release client directly through Hirsel to bypass the packaged desktop updater. The first command opens a window. Press Esc to abort. The second runs a short headless check. The third uses an explicit render size for a full mountain run.

```sh
hirsel launcher run target/ramshoot-client -- --benchmark last-call
hirsel launcher run target/ramshoot-client -- --benchmark last-call --headless --null-audio --frames 90
hirsel launcher run target/ramshoot-client -- --benchmark knock-pass --headless --benchmark-size 1280x720 --null-audio
```

On the bridge route, the scripted engineer fires an RPG at the freight, sprints up the ramp and trades bursts at the bridge. The socket-free match runs 11 bots, visibility, physics and snapshots at a fixed 60 simulation ticks per game second. The client presents the resulting views with the regular HUD, renderer and available game audio. No lobby, microphone or settings writes. Both modes use the saved window size, quality and frame cap. Desktop also applies display placement and VSync. Headless skips music and display sync. Both omit the headless loop sleep.

The run exits after 930 submits, including 30 warmup frames. `--frames 60..930` samples the whole route with fewer pictures and more ticks per frame. Use short runs for functional checks. Compare matching frame counts, input hashes, scenario versions, audio and actual `profile_frames` targets with zero target changes. Check the reported waypoints, visibility, shots and terrain edits for gameplay changes between builds.

The benchmark enables `--profile-frames` and adds per-phase wall times and counts strictly above 5 and 8.33 ms. The local simulation and session run synchronously. Their cost is in `cadence` and `active`. The phase metric `client_active` subtracts `simulation` from `active` to isolate client-side work. These are elapsed times, including any scheduling delays. Software Vulkan runs cannot establish hardware frame rates.

### Profile client frames

Run a release build from the repository root. Replace `--solo --bots 11` with your usual launch options to profile desktop play. Omit `--frames` to collect until you quit. A headless match records until the frame limit or the start of voting, whichever comes first. The client prints the actual number of frames it submitted.

```sh
hirsel launcher run target/ramshoot-client -- --solo --bots 11 --frames 3600 --profile-frames
hirsel launcher run target/ramshoot-client -- --headless --solo --frames 150 --bots 11 --null-audio --profile-frames
```

The client writes one timing report to stdout on exit. Profiling leaves VSync, the frame cap and render settings alone. Compare runs with matching backend, output and scene sizes, scale, MSAA, shadows and presentation settings. A nonzero `target_changes` means settings or dimensions changed during measurement. Software Vulkan is useful for diagnosis only.

CPU times are monotonic wall nanoseconds on the client thread. `cadence` spans consecutive frame ends after the cap wait, including retries. `unpaced` removes cap, headless and retry sleeps. `active` also excludes frame acquisition, explicit GPU idle waits and CPU submission. Acquisition and submission can block on presentation. Audio and session rows cover work on this thread only.

After warmup, `camera_descriptor_bytes` counts changed block records uploaded to acquired frame slots. `camera_order_bytes` includes the chunk origins and near-first references, and `cull_uniform_bytes` tracks the frustum and eye separately. An unchanged scene settles to zero block uploads even when the camera crosses a chunk boundary. `shadow_descriptor_bytes` tracks the independent sun pass.

When `gpu_execution=timestamps`, the GPU rows measure the frame and individual passes on the device. Check `gpu_samples` and `missing` before comparing them. CPU and GPU work can overlap. Adding their durations double-counts that time. The profiler cannot isolate VSync wait or display latency.

The first 30 submits warm up the client. Nearest-rank p50, p95 and p99 use the latest 32,768 measured intervals at most. Maxima and counts over the 200, 120 and 60 Hz budgets (5, 8.333… and 16.666… ms) cover every measured interval. Read the `worst_frame_ns` column down the stage rows to account for the slowest interval. Fewer than 100 samples make p99 the window maximum.

Start with `mean_fps` and `slowest_1pct_fps` for that same window. Both divide the number of frames by their total elapsed time. The second uses the slowest 1% of intervals, rounded up, once the window holds 100 frames. For each 200 and 120 Hz budget, `largest_stage` took the most time on average in late frames. `largest_increase` shows which stage grew most compared with frames inside the budget. A cap wait, driver call or local benchmark simulation can lead either list. These comparisons describe where time went on the host. They cannot measure GPU execution.
