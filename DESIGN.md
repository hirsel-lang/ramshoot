# How Ramshoot runs a match

[Play Last Call locally](README.md#try-last-call-on-main) · [Client benchmark](README.md#benchmark-last-call) · [Server measurements](BENCH-254.md)

This describes `main`. The [workspace](hirsel.hdata) separates the live game from the simulation benchmarks. Each package declares its dependencies and host permissions in `hirsel.hdata`. [Build](hirsel.lock) and [test](hirsel.test.lock) locks pin the resolved versions.

## From lobby to match

The desktop client talks to the HTTP lobby in [server_app](server_app/http_lobby.hirsel). It keeps room and squad records in an in-memory Hirsel Store using [fleet_control](fleet_control/rooms.hirsel). The match reserves a seat before the lobby issues a join ticket. The client then connects over UDP to the endpoint in the reply. Practice starts a loopback match in the client process.

| Match | Seats and bots | Execution |
| --- | --- | --- |
| Last Call practice | One human and 11 bots by default | 60 Hz |
| Quick Play autofill room | 12 seats, bots yield to humans | One room task on its own UDP port |
| Custom room | 2–30 seats, at most 12 in Last Call | Same port pool and tick rate as other rooms |
| Dedicated primary | Last Call fills 12 seats by default. Classic modes allow 254 players and start with 64 bots by default. | 60 or 120 Hz, default 120. Last Call defaults to one shard, classic modes to eight. |

The [dedicated executable](server_app/main.hirsel) starts in Conquest unless given a mode. `--mode` selects the primary match. [Quick Play](client_hud/lobby_ui.hirsel) prefers joinable matches with people across modes, then requests a public Last Call room. Each hosted room needs a free port in `--room-ports`. The default limit per source address is eight players per match. A squad holds five.

## The bell and the clock

[Last Call](game_rules/last_call.hirsel) has one active point, C. The public server and new Quick Play rooms use Knock Pass in daylight, with the bell in the freight station under the mountain. On Swiss Works at Late Shift, the bell hangs on the bridge at Rivet Field. Players deploy on foot at HQ or with their squad. The first human deployment starts play.

- Three uninterrupted seconds of sole occupation change ownership. Everyone taking the bell earns capture points. The capture event names the nearest eligible player and counts the allies revived inside the circle. The [bridge lights](client_app/night_lights.hirsel) and double bell mark the takeover.
- Each second of sole occupation by the owner spends one opposing ticket. The HUD shows each crew's points as 90 minus the other crew's tickets. Partial scoring time survives an interruption and resets on takeover. Deaths and redeploys cost no points.
- The round ends at 90 points or after 240 seconds, with at most one 15-second extension. The [rules tests](game_rules/last_call_laws.hirsel) cover retakes, rally distance, draws and overtime at both tick rates.
- The [ballot](game_rules/ballot.hirsel) offers a fresh seed for Last Call on the first card. Voting closes after 12 seconds and rotation follows at 15. A room keeps its code and issues new tickets for the next match.

The [server clock](gameplay/protocol.hirsel) drives the score strip, results, replay and music. Conquest has 30 minutes at both tick rates. Breakthrough has 12 minutes and uses the last sector to decide whether attackers won. A late arrival receives the phase and remaining time in the first objective sync. A contested horn goes straight to overtime.

When a [rescuer](server/rescue.hirsel) takes hold, both clients predict the same crouched pull. The casualty can draw their own sidearm after a quarter of a second. Each shot requires a fresh press and consumes the existing magazine. The body keeps its original heading and the server limits aim to 60 degrees either way, 15 down and 35 up. Release, a medic hold, death or a rally ends the firing window. The [downed panel](client_hud/hud_render.hirsel) shows the loaded rounds and the remaining time from the host.

## Simulation and network

[The host tick](server/host_tick.hirsel) handles seat requests and UDP input, updates visibility, advances the authoritative world and sends snapshots. `conquest_map` generates the same half-metre voxel grid on both ends from the match specification. `voxel@1` supplies terrain storage and meshing. `physics@1` supplies collision and character motion. The server and [client prediction](client_core/prediction.hirsel) share [traversal and drag movement](gameplay/movement.hirsel). After a correction the client replays each input against the terrain revision it saw, then restores the live world. If a revision or input has expired, prediction restarts from the authoritative state. The client interpolates remote entities. Infantry and vehicles slow their outward motion as their clearance to the rim shrinks. The [vehicle step](vehicles/vehicles.hirsel) applies this to all live hulls on the server and only the driven hull in prediction.

[The protocol](gameplay/protocol.hirsel) uses `netcode@2`, `netcode_io@2`, `netcode_session@1` and `bitpack@1`. Wire revision 32 identifies the new terrain and support rules. The aim footer includes both Engineer charge counts. Beacons use the same 1/256 m grid at placement and in squad updates so both sides test the same spawn capsule. Each snapshot carries a recipient checkpoint. [Ramshoot codecs](game_net/codec.hirsel) encode commands, owner corrections and entity deltas. The [server](server/match_shard.hirsel) projects visible entities for each recipient before Netcode ranks or records them. Hosted rooms reserve snapshot history only for human seats. Bots retain their usual high entity IDs. A player replacing a bot outside the viewer range gets a free slot inside it. [Packet keys](server/packet_keys.hirsel) use the session library. Knock Pass uses generator version 4. Alpine Viaduct and Night Yard use version 3. Swiss Works and Dry Quarry use version 2. The lobby, connection response and round ballot carry that version alongside the map, mode and atmosphere. The lobby checks the revision before reserving a seat. The client also checks the map identity before predicting against the terrain. Control events, reliable terrain changes and entity snapshots share a 1,200-byte datagram limit. The snapshot budget is 72,000 bytes/s per client with a 2,400-byte burst. Fog of war runs at 30 Hz by default. Up to 16 opponents get priority in the focus set.

[Terrain delivery](server/terrain_delivery.hirsel) sends up to eight 12-byte commands in each snapshot, with up to 16 batches in flight. One lost reply need not hold up the next part of a falling roof. The [receiver](gameplay/terrain_delivery.hirsel) buffers gaps and applies one contiguous batch per snapshot. Only the endpoint of a submitted batch advances the server cursor. A joining player gets the entire history without replaying old breakage.

The [Engineer’s charges](server/charges.hirsel) use a fresh left press to throw and a fresh right press to detonate every live pack. A throw starts at 11 m/s with 1.2 times gravity. Each server tick sweeps to the next position against the voxel grid and oriented vehicle boxes, including the chassis motion during that tick. The first contact wins. The pack rides a moving vehicle or drops when its supporting cell is removed. Snapshots carry positions throughout flight. The radio works during the throw and has a quarter-second delay. A held button cannot spend the spare or trigger another blast.

## What holds a structure up

[Excavation](server/excavation.hirsel) accepts one equipped primary swing per 350 ms. The client predicts the hands and the swish. The server checks reach, intervening cover and life state at contact, roughly 62% through the stroke. A swing reaches a soldier within 2.25 m or a surface within 3.25 m. Only bedrock and the column directly supporting a spawn resist the pick. The two-bit wear counter in each cell records both bullet and pick hits. A partial hit advances that counter without consuming a terrain sequence. The last hit breaks the block. The server sends wear only to the striker. When a grounded player pushes forward into the gold seam on Knock Pass, the same swing clears a 3 × 4 × 1 cell slice. The HUD, bots and server use the same surface query. Infantry bots check the far side of thin cover for support and headroom before they commit to cutting a passage. Both cuts use the same terrain edit and replication journal. Nearby impact sounds carry no player identity.

The [terrain renderer](client_render/chunk_pool.hirsel) shows newly exposed soil first. Grass advances from a grassy neighbour across a height difference of at most one cell, taking 14–24 seconds per step in daylight. Steep banks, tunnels and submerged cells stay bare. The renderer updates at most one 32 × 32 tile per frame without remeshing. Growth is local to the view. A joining player starts with established grass where the soil is already exposed.

Every class can carry six [salvaged blocks](server/excavation.hirsel) per life. The strike that breaks a cell or a whole window adds at most one. Timber, snow, brick, sandbags and concrete keep their material. Pine branches yield wood. Shale, soil, pavement, metal, glass and lamps yield concrete. Each viewer gets only their own count and top material in one byte. Late joiners replay the shared terrain journal without playing old placement sounds.

[Building](gameplay/fortify.hirsel) uses the same face ray and [clearance](gameplay/clearance.hirsel) for the predicted holder and the server. A single click requests the top material. The server resolves one adjacent cell within 3.25 m and checks the whole battlefield before consuming it. A block can sit on solid ground. Side and ceiling attachments need a bonded structural face. The preview and the host both use [the same contact test](conquest_map/stamps.hirsel). Keep the actual spawn footprints, bodies and their committed motion clear. Players can barricade the objectives, stairs, canal exits and spawn approaches. Loose rubble still needs a footing. A block has a one-sixth-second interval independent of the Engineer’s three-second interval. The same support, placement quota, destruction and reliable replication rules apply to both.

The [support solver](conquest_map/material_support.hirsel) projects the load-bearing frame into the voxel library’s connectivity graph. It searches up to 32 four-cell bricks from bedrock for all materials. The same edits update a [column index](conquest_map/statics.hirsel) of occupied faces. Only shared faces count. The side of a metal post against a cliff carries no weight. Pressure can cross a dry joint upwards, so rock can carry a beam resting on it. The same joint cannot suspend a beam underneath. Loose snow, boughs, lamps and panes can attach to the structure without holding the frame together.

The column solver follows the affected stacks to their bearings, then works back from the free ends. Each connected section shares its load across the actual contact area. The weakest unbraced layer limits compression. Shared area limits shear, and a continuous deeper joint resists more bending. A snow cap adds weight to the beam underneath. A uniform cantilever puts a moment of `wL²/2` at its root. Across a plate the solver approximates the lever arm by the shortest supported path. Strength values describe the assembled joints in game units. This model does not resolve elastic deformation.

A failed joint emits the same [terrain commands](conquest_map/destruction.hirsel) and debris as a detached piece. The host spends up to 25,000 work units per tick. Unrelated edits can queue while a large cut finishes. Edits to the active load path invalidate that calculation. Clients replay the emitted masks. They never decide which part of a building should break.

[Falling terrain](server/falling.hirsel) gathers the detached cells across ticks. Motion starts after 100 ms for terrain delivery and mesh replacement. The server and renderer share [the same gravity and pivot calculation](conquest_map/topple.hirsel). A long beam or narrow trunk can turn about the edge of its first bearing. Its mass distribution selects the direction. The simulation advances at 120 Hz and refines the first terrain contact. Up to 16 pieces can turn at once. Irregular shapes and overflow retain their individual vertical runs, including gaps and cover.

The server sweeps against a soldier’s current capsule or a casualty’s torso and legs. The first half metre is harmless. Material and thickness determine the damage per further metre. Armor, team rules and spawn protection still apply. A heavy enough strike can kill outright.

An island hits each soldier once. The server tracks its [source](server/collapse_credit.hirsel) through adjacent cut faces and checks the cutter's slot, life and team again at impact. Uncertain credit falls back to the world. The server reserves 65,536 moving strips and traces up to 16,384 cells per solve. Excess strips are counted and skipped. If tracing fills up, that fall shares one set of hits and loses player credit. The [64 physical rubble bodies](server/rubble_impact.hirsel) are a separate budget. A representative can cause another hit only after it comes to rest and falls again.

Fire presses carry aim and a fraction of the input tick. The server limits rewind to ten ticks at either rate, steps projectiles through the world and reports resolved shots to the shooter. The replica has slots for 254 soldiers, eight vehicles and 64 pieces of rubble.

## Desktop presentation

[client_render](client_render/frame_step.hirsel) prepares the camera, voxel pages, meshes and draw commands. `client_hud` uses `ui_im@1` at output resolution even when the 3D scene is scaled down. [client_app](client_app/gpu_bridge.hirsel) submits through `gfx@1` to Vulkan on Wayland or Metal on macOS.

The [fall animation](client_render/falling.hirsel) takes the original materials from the terrain handoff once their source mesh clears. A nearby collapse can use up to 2,048 cells and 128 panels, sharing the rubble slots. Adjacent runs can break apart over different ledges. The [sound mixer](client_audio/sfx_synth.hirsel) distinguishes timber, steel, masonry, soil, snow and needles at release and impact. A tipping trunk can make separate contacts at its base and tip. Small pieces shed local fragments. A connected mass needs at least 16 dusty cells to make a dust cloud. A distant or crowded collapse can lose visual detail while the server keeps its collision footprint.

On foot the [camera](client_core/view.hirsel) interpolates consecutive predicted positions over one input interval with a 3 ms allowance for timing jitter. It clips the offset against solid cover and resets on discontinuities. Mouse aim is still sampled just before drawing. The Wayland client draws the unlocked menu arrow at the scaled click position. Metal uses its native pointer.

[Scene shaders](scene_shaders/README.md) compile the HUD, post and voxel culling passes from Hirsel. One generated module per pass supplies the shader code, packers and layout to both the renderer and [scene_assets](tools/scene_assets/shaders.hirsel). Gfx resets the indirect command, dispatches the culler and checks the draw used for depth and color. The [asset bundle](client_app/assets.hirsel) holds the remaining scene stages and stencil atlas. The macOS build adds the complete offline-compiled Metal library.

The [sound task](client_app/audio_output.hirsel) owns the mix, decoders and output. `sound@1` and `miniaudio@1` handle device playback on PipeWire or CoreAudio. `client_audio` uses pure Hirsel `opus@0` for stereo music and 20 ms mono voice frames at 32 kbit/s. Missing voice frames use classic packet loss concealment. No DNN model is loaded.

The server forwards encoded speech from up to [six talkers per listener](client_audio/voip.hirsel). Squad radio, nearby speech and downed rescue calls have separate encoder histories. Nearby speech requires range and server visibility. A downed speaker's nearby call reaches only living teammates.

## Measuring the game

- [Two desktop sessions](client_app/multiplayer_laws.hirsel) exercise Quick Play, movement, shooting and room rotation over loopback without a GPU or audio device.
- [Last Call on the bridge](BENCH-254.md#last-call-on-the-bridge) exercises eight UDP clients in a 12-seat match. [Voice](BENCH-254.md#voice) measures encoding and playout under loss.
- `perf` exercises the live server. `bench_254` and `determinism` use the separate `sim` kernel. [replay](tools/replay/main.hirsel) compares runs and reference digests. [frame_cost](tools/frame_cost/README.md) measures CPU frame preparation without GPU submission.

[score](tools/score/README.md) and [sfx_bank](tools/sfx_bank/pack.hirsel) build the music and effects packs. These tools, the shader generator and the release matrix checker live outside the game workspace.
