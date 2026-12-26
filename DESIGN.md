# Ramshoot — Canonical Architecture Specification

**Status:** Locked `/wholehog` Architecture (Sam, 2026-12-01/02)  
**Target:** 254-player, 60–120 Hz destructible-voxel desktop FPS (macOS Apple Silicon + Linux x86-64/ARM64)  
**Language & Runtime:** The server, simulation, and Fleet control plane run in Hirsel. The desktop client uses native audio through `miniaudio` and `opus_native`, and will use `gfx` for GPU and windowing.
**Synthesized Authorities:**
- `PROSPECT-NETCODE.md` (GNS, ioq3, Yojimbo, Lightyear)
- `PROSPECT-VOXEL-GFX.md` (Binary Greedy Meshing, Niagara, Veloren, Luanti)
- `PROSPECT-DIRECT-METAL-VULKAN.md` (Direct Metal 3 + Direct Vulkan 1.3 + Cocoa/Wayland shims + Slang + `6379` L1/L2/L2b/FFI-5 allowlists)
- `MOONSHOT-ALGOS.md` (2020–2026 frontier audit: `A1`–`A8` adopted, `P1`–`P9` prototype gates, `R` rejected)

---

## 1. Non-Negotiable Architectural Rulings

| Domain | Locked Ruling | Explicitly Rejected |
|---|---|---|
| **GPU & Windowing** | **Direct Cocoa + Metal 3** (macOS Apple Silicon) and **Direct Wayland + Vulkan 1.3** (Linux) behind one **27-symbol C99 `hgfx_*` FFI-5 bridge** (zero callbacks into Hirsel, `L2` pinned main thread, `L2b` archive-owned input/audio threads). | `SDL_gpu`, `SDL3`, MoltenVK, `libdecor`, `dlopen` in foreign archives, `.note.dlopen`. |
| **World Geometry** | **Hybrid:** `0.5 m` destructible voxel structures (`32³` chunks, `L0`/`L1`/`L2` OR-mip + `A1` AND-mip, `A3` 15-bit face-pair air connectivity, `A2` 16-bit `(brick, component)` depth-bounded Even–Shiloach support forest) + **crisp low-poly instanced meshes** for soldiers, weapons, and vehicles. | `62³` non-pow2 chunks, 6-bit `solid_sides`, voxel-only characters, HDT/Euler-tour dynamic trees, precomputed PVS. |
| **Rendering** | **Forward shading + 4× MSAA + Metal memoryless attachments (`A5`)**, reverse-Z, compute frustum/Hi-Z cull + 8-byte `Quad8` vertex pulling in a 4 KiB page pool, **plain `nextDrawable` + in-engine empty-queue pacer + late-latched view buffer (`A6`)**, build-time **Slang (`slangc`)** shaders (`.spv` + `.metallib`). | TAA / temporal upscaling, deferred G-buffer, Mesh/Task shaders, `CAMetalDisplayLink`, Radiance Cascades, Frame Warp, runtime shader compilation. |
| **Netcode** | Pure Hirsel over `host.udp_*` + `packet.Sealer`/`Opener`, hard `≤ 1,200 B` UDP MTU, `576 kbit/s` (`72 KB/s`) steady downlink cap/client, **Fable `P3` 16-enemy per-tick duel set** + priority accumulator + per-entity schedule-derived interpolation delay, **`A7` `(symbol, model)` `bitpack`**, **`P1` 30 Hz enemy-only bit-lane Fog-of-War**, per-(viewer, entity) acked baselines, `180 ms` anti-lag-switch hitbox rewind cap. | Whole-frame delta fallback (`oldframe = NULL`), static-priority unreliable discard, adaptive cross-packet entropy coders, dictionary packet compression, sub-tick movement. |
| **Physics** | **Kinematic swept-capsule infantry** against the voxel pyramid + hierarchical integer/deterministic DDA ballistics + **`A4` Soft Step deterministic rigid-body solver** (4 substeps, position-delta formulation) in pure Hirsel for vehicles and detached building islands. | XPBD, AVBD, external C++/Rust physics engines (Jolt/Rapier/Box2D via FFI — would destroy server replay). |
| **Audio & VoIP** | Client-side **`A8` reverb probe rays** + exact `L0`/AND-mip acoustic occlusion + `P6` listener-centered geodesic diffraction; server forwards encrypted Opus packets unopened (preserving pure-Hirsel server replay) with Opus LACE @ 32 kb/s and a 6-talker cap. | Baked acoustics, OR-mip audio occlusion, server-side voice mixing, NoLACE. |
| **Control Plane** | **Flat Hirsel Fleet:** singleton **`Directory`** Place (server browser + HMAC-SHA256 signed join tickets) + packed **`Squad`** Places (`store@1` durable squad state + `runner@1` live queries + `Room` ephemeral voice/lobby presence) + dedicated **`Match`** Places/hosts running the pure-Hirsel 254-player sim & UDP loop. | External matchmaker microservices, REST polling, heavyweight lobby clusters. |

### 1.1 Visual Direction — Industrial Works (Locked)
- **Art Bible:** `ART-BIBLE-INDUSTRIAL-WORKS.png` — sunlit brutalist industrial architecture with crisp architectural color-blocking, clean readability at 254-player scale, and zero visual clutter.
- **Material & Color Palette:**
  - `WarmConcrete` (`#E6DDD0`): sunlit brutalist halls, piers, parapets, and canal embankments.
  - `SignalRed` (`#C83E2B`): heavy riveted steel truss spans (`RIVET FIELD` bridge), structural cranes, and primary callout accents.
  - `CobaltBlue` (`#2C5AA0`): elevated industrial walkways/catwalks, steel stair rails, and directional signage.
  - `EnamelGreen` (`#2F6F5E`), `SafetyOchre` (`#E3A82B`), and `Terracotta` (`#C95B3C`): factory doors, hazard markings, and brick/terracotta interior partitions.
- **Projected SDF Stencil Decals:** Crisp resolution-independent SDF stencils (`A3`, `B-2`, `R-17`, `S-6`, directional chevrons, hazard bands) anchored on walls, walkways, and bridge piers via `conquest_map.StencilDecalAnchor` for zero-adapter consumption by `14004` Vulkan/Metal.
- **Characters & HUD:** Faceted low-poly faction-blocked soldiers with high-contrast numbered backplates and 4 distinct class silhouettes (Assault, Medic, Engineer, Recon); mid-century `POSTER`-inspired `ui_im` HUD (bold geometric typography, flat color-blocked capture bars, minimal killfeed/ammo readout).
- **Map #1 — `SWISS WORKS` (`A3`) + `RIVET FIELD`:** Brutalist sunlit concrete industrial complex (`SWISS WORKS` `A3`) linked by elevated Cobalt Blue walkways and multi-story breachable halls, divided by a central canal spanned by the destructible Signal Red `RIVET FIELD` steel truss bridge and a secondary footbridge crossing (`conquest_map/`).

---

## 2. Package boundaries and dependency graph

The workspace has 17 members. `server_app` runs the live `server` loop. The isolated `sim`
kernel has no I/O and feeds `bench_254` and the pinned determinism gate. `client_audio` uses
the native archives supplied by `hirsel.ai/miniaudio@1` and `hirsel.ai/opus_native@1`.

```
ramshoot/
├── hirsel.hdata      # Workspace manifest
├── hirsel.lock       # Resolved dependency graph and package pins
├── BENCH-254.md      # Server and voice performance workloads, their results and the live UDP soak
├── sim/             # Isolated benchmark and determinism kernel
├── bench_254/       # 254-bot benchmark at 60 and 120 Hz
├── perf/            # Server performance workload: driver, runner and reference digests
├── voice_perf/      # Voice performance workload: every 20 ms block of six talkers
├── determinism/     # Pinned state, packet, and combined SHA-256 hashes
├── fleet_control/   # Directory and Squad Places, join tickets
├── game_rules/      # Conquest scoring, match phases, weapons, combat
├── conquest_map/    # SWISS WORKS and RIVET FIELD, carves, collapse
├── vehicles/        # Jeep, Tank, Heli, rubble, lag-compensated hitboxes
├── server/          # Authoritative match, UDP sessions, sharded movement and snapshots
├── server_app/      # Dedicated server CLI and match tick pacing
├── client_core/     # UDP session, prediction, interpolation, HUD model
├── client_audio/    # Playback, Opus VoIP, voxel acoustics
├── client_hud/      # ui_im match HUD, minimap, scoreboard
├── client_render/   # HGFX commands, chunk page pool, scene instances
├── client_app/      # Native client, input, and headless GPU laws
├── site_build/      # Assembles the landing page, icons and install.sh
└── site_server/     # Serves the landing page
```

`client_app` integrates the pinned `gfx`, `miniaudio`, and
`opus_native` packages with the Linux client.

Each member's `hirsel.hdata` lists its direct dependencies.

---

## 3. Core Subsystem Specifications

### 3.1 Voxel world and dual occupancy pyramids

`hirsel.ai/voxel@1` provides voxel storage, carves, collapse, and the SIMD greedy mesher.
`conquest_map` builds and updates the live map. `sim/voxel.hirsel` builds the benchmark arena.

- **Chunk geometry.** Each `32³` chunk uses a `0.5 m` voxel edge. Coordinates use `>> 5` and `& 31` for chunk and local indices.
- **Dual Mip Pyramids (`A1`):**
  - `occ_l0`: `1,024 × u32` (`4 KiB`) exact solid occupancy bitplane (`col = (y << 5) | x`, bit `z`).
  - `occ_l1` (**OR-mip**): `Inline[u64, 8]` (`64 B`, 1 cache line) — bit `(by << 3) | bx` of `occ_l1[bz]` is `1` iff **any** voxel in `4×4×4` brick `(bx, by, bz)` is solid. Used by ballistic DDA to **skip empty space**.
  - `occ_l2` (**OR-octant**): `u8` — 8 bits for `16³` octants (any solid).
  - `and_l1` (**AND-mip, `A1`**): `Inline[u64, 8]` (`64 B`) — bit is `1` iff **all 64** voxels in the `4×4×4` brick are solid. Visibility (Fog-of-War) and audio occlusion rays may terminate early **only** on a set AND-bit, never on an OR-bit (eliminates pop-in and false muffling).
  - `and_l2` (**AND-octant, `A1`**): `u8` — 8 bits for `16³` fully solid octants.
- **15-Bit Face-Pair Air Connectivity (`A3`):**
  - Replaces 6-bit `solid_sides`. Word-parallel air flood inside each `32³` chunk computes `air_conn: u16` (15 bits, one per unordered pair of the 6 faces `{+Y, -Y, +X, -X, +Z, -Z}`).
  - Drives both zero-readback CPU frustum/portal occlusion and `P1` Fog-of-War prefiltering (no air path ⇒ no sightline).
- **Component-Exact Depth-Bounded Even–Shiloach Support Forest (`A2`):**
  - Structural nodes are `(brick, component)` pairs derived from 64-bit intra-brick bit-flooding (handles split bricks holding two disconnected walls).
  - Adjacency stores exact **16-bit face patterns** (`6 × u16 = 12 B` per structural brick); two neighbor bricks connect iff `face_a & face_b != 0`.
  - Material-bounded max span (`wood = 6`, `brick = 10`, `concrete = 14`, `steel = 24` bricks) bounds lifetime work to `O(m · D)` (~144 touches/brick max).
  - Two-phase budgeted invalidation + re-anchoring wavefront runs under Hirsel `bound steps` / `bound bytes 0` (`≤ 1.5 ms` p99/tick under 10 simultaneous collapses) and emits fixed **12-byte** `VoxelCarveCmd` / `DebrisSpawnCmd` wire commands.

### 3.2 Physics and ballistics

`hirsel.ai/physics@1` provides character, rigid-body, and ballistic physics. `server` integrates
them with `game_rules`, `conquest_map`, and `vehicles`. The benchmark arena uses its own
integration in `sim/physics.hirsel`.

- **Infantry.** Swept-capsule characters move against the `voxel.World` at a 0.5 m voxel edge and a fixed step of 1/60 s or 1/120 s. `subtick_fire` timestamps shots. The live server can partition character movement across persistent shards.
- **Ballistics:** `physics.ballistics.ProjectilePool` with `integrate_ballistic_step` + `trace_ballistic_segment` (voxel DDA, material penetration and ricochet), enemy hitbox tests against the tick's `PoseRing` frame, and lag compensation through `rewind_ballistic_query` over 64-tick `PoseRing`s (capped at `180 ms` rewind).
- **Rigid bodies (vehicles, crates, detached structural islands):** Box3D Soft Step solver in `physics.World` (`physics.create_body`). Cosmetic small debris is client-only and unsynchronized.

### 3.3 Netcode, duel set, packing, and fog of war

`server` and `client_core` implement the live UDP match using `hirsel.ai/netcode@1` and its
`netcode_io@1` subpackage. Clients use dedicated UDP sockets. Server movement and snapshot
encoding can run across persistent shards, with each shard sending through a socket in the
same bound UDP endpoint.

- **Transport Envelope (`≤ 1,200 B` Hard MTU):**
  - `SERVER_MAX_DATAGRAM_BYTES` sets the 1,200 B cap. Subtracting the 7 B cleartext header, 16 B AEAD tag, up to 7 B ACK header, and 2 B `ack_hold_32us` gives a derived worst-case payload of 1,168 B.
  - Per-client token bucket: **`576 kbit/s` (`72,000 B/s`)** steady downlink, `2,400 B` burst allowance (`146.3 Mbit/s` total server egress for 254 players).
  - Stateless SipHash-2-4 4-second challenge cookies (`≥ 512 B` padded request) + overflow-safe 256-slot replay ring.
- **Channel Partitioning per Datagram:**
  - Ch 0 (Control / Clock / Queue-Depth Feedback / Combat Events): `≤ 192 B/pkt`.
  - Ch 1 (Reliable 12-byte Destruction Stream & Late-Join Fragments): `≤ 256 B/pkt` during active play.
  - Ch 2 (Own `PlayerState` + `P3` Duel Set + Priority-Accumulated Delta Snapshot): fills remaining budget up to `1,200 B`.
- **`P3` Duel-Set Scheduling + Per-Entity Interpolation Delay:**
  - Each viewer maintains a **16-enemy Duel Set** ranked by `(mutual visibility, crosshair aim cone, distance, recent combat)`. Duel-set enemies are packed **every tick** (`16 × ~18 B = ~288 B/pkt`, `≤ 34.6 KB/s` at 120 Hz), slashing duel peeker's advantage from ~93–187 ms down to ~1–2 ticks.
  - Remaining in-scope entities ride the `254 × 254` fixed-point Q8 priority accumulator (`accum_prio += ΔP`) with quadratic age escalation (`64 · (age - 15)²`) proving **`max_age ≤ 30` ticks (zero starvation)**.
  - Client derives each remote entity's interpolation buffer directly from its send class (slewing smoothly on class transition); server lag-comp rewinds each target by the exact schedule-derived delay (capped at `180 ms`) with zero extra per-entity wire fields.
- **`A7` Model-Tagged `bitpack`:**
  - `server/match_server.hirsel` uses `bitpack.reader` for inputs, and `netcode.wire` packs snapshots. The `P2` prototype would compare static order-0 per-field integer rANS with fixed packing. Its targets are at least 15% smaller packets and less than 2% additional tick cost.
- **`P1` fog of war.** The server's tick loop calls `netcode.fow.step_fow_slice` for the staggered 30 Hz visibility update. The server refreshes the flattened voxel world after carves and keeps vehicles visible. Visibility tests use voxel occupancy with OR-mip skipping and AND-mip occlusion.
- **Client Clock Sync & Prediction:**
  - Server echoes `input_queue_q4: i8` and `input_starved_bits: u8` every snapshot; client runs a discrete PI+D slew controller clamped to `±0.8%` normal (`±2.0%` emergency) with `input_delay_ticks = 0`.
  - Redundant reverse-delta `InputCmd` bundle (`cmd_count = 4..16` ACK-driven, `~25 B` typical) survives 15-packet bursts with zero dropped inputs.
  - Vehicle reconciliation: Driver predicts hull + steering; Passenger/Gunner interpolates hull and predicts turret angles locally, rewinding both hull and targets on fire.

### 3.4 Rendering and the native GPU bridge

`client_render` emits and validates an 18-opcode HGFX command stream. It builds the
camera and culling data, streams voxel pages, and packs soldier, vehicle, rubble, viewmodel,
and SDF decal records. Scene rendering and the `client_hud` draw list share a selectable
output texture, which defaults to the swapchain. `latch_late_view` updates the camera
uniforms before submission.

The following GPU, shader, and windowing requirements apply to the `client_app` integration
with `hirsel.ai/gfx`.

- **27-symbol zero-callback C99 bridge target.**
  - `hgfx_frame_encode` takes the Hirsel command stream. `hgfx_frame_latch_and_submit` takes the late-latched camera data. The target is two FFI-6 locks per frame.
  - Typed FFI-5 slice uploads (`hgfx_upload_u8`, `hgfx_upload_u32`, `hgfx_upload_f32`) write directly into Apple Silicon `MTLResourceStorageModeShared | WriteCombined` (0 blit copies) or Vulkan persistently mapped ReBAR/staging rings.
- **Rendering Pipeline (`A5` + `A6`):**
  - Forward shading, **4× MSAA**, **memoryless** depth & MSAA color attachments on Metal, reverse-Z `D32_SFLOAT` (`GREATER_EQUAL`), zero `discard` on opaque voxels (alpha-to-coverage for cutouts), **no TAA**, **no Mesh/Task shaders**.
  - The `hirsel.ai/voxel@1` binary greedy mesher uses `Simd[u64, 4]` and outputs 8-byte `Quad8` records, with 4-byte `Quad4` records for LOD and shadows. `client_render/chunk_pool.hirsel` manages 4 KiB GPU pages with an O(1) free stack and a three-frame retire ring. The default is 2,048 pages (8 MiB), with a ceiling of 65,536 pages (256 MiB).
  - AO diagonal flip executes in the vertex shader over a single static 6 KiB `uint16_t` index buffer; camera-chunk integer subtraction eliminates crack epsilons.
  - Presentation uses plain `nextDrawable` on Metal and `IMMEDIATE` or `MAILBOX` with `VK_EXT_present_timing` on Vulkan. `A6` pairs an empty-queue pacer with a 64-byte late-latched view UBO.
- **Shaders (`slangc` Build-Time Only):**
  - Single Slang source compiles offline to SPIR-V 1.6 (`-fvk-use-scalar-layout`) and Metal 3.1 `.metallib`, enforcing 4 CI guardrails: `WTexture2D` (never `RWTexture2D`), `SV_VulkanInstanceID`, portable wave subset (no `WaveMulti*`/`WaveMask*`/`WaveShuffle`), and 32-bit atomics only.
  - Zero runtime shader compiles: `MTLBinaryArchive` (`FailOnBinaryArchiveMiss` in CI) + `VK_EXT_graphics_pipeline_library` / persisted `VkPipelineCache`.
- **Windowing & Input (Zero SDL3):**
  - `hgfx_win_macos.m` (~900 LOC): AppKit/Cocoa, `GCMouse` high-priority serial GCD queue for raw unaccelerated deltas, `NSEvent` scroll wheel, `NSWindowOcclusionStateVisible` guard.
  - `hgfx_win_wayland.c` (~1,000 LOC): `libwayland-client` + `zwp_relative_pointer_v1` + `zwp_pointer_constraints_v1` (`NULL` region) + `wp_fractional_scale_v1` + `libxkbcommon` + raw evdev scancodes (and NEVER binds `wp_tearing_control_v1` directly on a Vulkan surface).
  - Exact Compiler `6379` L1 symbol allowlists (181 macOS symbols incl. 18 `libSystem` additions; 70 Linux gfx/win/input + 30 PipeWire symbols) live in `PROSPECT-DIRECT-METAL-VULKAN.md §7`.

### 3.5 Fleet control plane and dedicated server
- **`Directory` Singleton Place (`store@1` + `runner@1`):**
  - Durable `matches` table (`match_id -> MatchListing` with region, map, mode, endpoint, players/max_players, tick_hz, heartbeat_ms, status).
  - Live `query` subscription streams server-browser updates directly to clients.
  - The lobby limits ticket requests per client address. Each revision 4 ticket binds the match, epoch, reservation, squad, player, lifetime, carrier and recipient to the server's per-boot HMAC key. The HTTPS mint wraps separate client-send and server-send secrets for that recipient. The match authenticates the ticket and the client's connect proof before spending the reservation. An identical retry from the original peer can recover its accepted reply.
- **Packed `Squad` Place (`store@1` + `runner@1` + `Room`):**
  - Durable `squads` table tracks up to 8 members per squad, leader, ready bitmask, selected region, and active `match_id` + `JoinTicket` assignment.
  - Live `query` syncs squad roster/ready state; `runner.room` provides ephemeral low-latency squad lobby/voice signaling (`SquadSignal`: `ReadyPing | VoiceOffer | ChatText | MatchReady`) with automatic roster revision tracking.
- **Dedicated `Match` Place/Host:**
  - `server` runs the 254-player simulation and batched UDP loop. It verifies join tickets locally and can build a `MatchListing` for the Directory. The standalone `server_app` CLI uses that listing to report its bound endpoint and map.
  - `server_app` configures bind address, tick rate, bot count, and shard count. Its defaults are 120 Hz, 64 bots, and eight shards. Bots seek conquest objectives and can crew Jeeps, Tanks, and Helicopters.

### 3.6 Client session, HUD, and audio

`client_core` owns the UDP session, predicts local movement and weapons, interpolates the
remote scene, and maintains the HUD model. `client_hud` uses `ui_im@1` to build the minimap,
scoreboard, and in-match overlays.

The game's sound runs in its own task (`client_app/audio_output.hirsel`), which alone owns the mix,
the voice and music decoders, and the `miniaudio@1` output on PipeWire or CoreAudio. Each frame the
presenter sends it a scene, cues, and received voice over a bounded queue; a late frame leaves the
last scene playing instead of starving the output. The `sound` producer paces the device queue: it
starts at four device periods, grows by one after an underrun and shrinks again while playback stays
clean.

`client_audio` mixes 48 kHz stereo SFX with HRTF, exact `L0`/AND-mip occlusion, and `A8` listener
reverb. The presenter probes the world, so the sound task never reads the map.
`opus_dnn@1` encodes 20 ms mono VoIP frames at a configured 32 kb/s and decodes them with LACE.
The squad and nearby channels have separate encoders, so squad speech leaves no trace in what
bystanders hear. The client mixes squad voice as dry radio and spatializes nearby voice out to 35 m.
A lost packet is concealed without the neural models, which cannot hold a 20 ms block
([BENCH-254.md](BENCH-254.md)). The dead cannot talk.

### 3.7 Supply packs

Every map has ten neutral supply packs out at once, one per route (`server/supplies.hirsel`).
Even routes hold an ochre ammo case, odd routes a pale bandage roll, and route / 2 is the flag
the route feeds. Each route has three authored stands (`conquest_map.supply_site`).

- **Pickup.** An alive soldier on foot takes a pack by walking over it: within 1 m horizontally,
  feet 0.35 m below to 0.55 m above it, and nothing solid on the line to it. Bots pick packs up
  the same way but never path to them. A pack is taken only when it gives something. The dead,
  the downed, vehicle crews, and anyone behind a wall or on another floor leave it. When several
  soldiers stand over one pack, the nearest takes it, then the lowest slot. A soldier takes at
  most one pack per 0.25 s.
- **Gain.** A bandage roll gives +1 bandage, up to the class's starting count, and never heals
  by itself. An ammo case gives one primary magazine of reserve, capped at the weapon's reserve
  maximum. With the primary full, the case fills the sidearm instead. Cases give no gadgets and
  no reload. Engineer ammo boxes and medics keep their roles.
- **Rotation.** A taken pack's route goes dark for 18 s of game time, then returns at another
  stand. Each route draws from a seeded bag of its three stands, without replacement, and never
  returns to the stand it just left. A pack whose ground is destroyed goes dark, and the route
  skips stands that have no support. Packs never float.
- **Wire.** `SupportView.supplies` sends two bits per route (0 = none, else 1 + stand) for live
  packs within 60 m of the viewer. The collector alone receives a 3-byte gain block
  (sequence, kind, amount) for 2 s, so one lost snapshot does not lose it. Reserve ammo rides
  the aim footer, so pickups and box refills reach the client. The HUD marks usable packs
  within 25 m and shows a 2.5 s "+N AMMO" or "+N BANDAGE" confirmation once per sequence.
  Joining or repeated snapshots never show one.

### 3.8 Switching sides

A player moves to the other team with one Wave command, `SwitchSide` (op 10), whose argument is
the side they want (`server/side_switch.hirsel`). The match server decides it inside the command
and applies all of it or none of it, keeping the session and every earned stat.

- **Idempotence.** The round ledger answers a repeated request from its cache and drops an older
  one. Asking for the side the player is already on succeeds and changes nothing, so a resend
  never switches back. A match server serves one round, so no request outlives it.
- **Balance.** The move goes ahead plainly only when the wanted side has fewer players than the
  current one, bots included. Otherwise a bot on the wanted side trades places: a dead one first,
  then one on foot, then a crew member; never a downed bot, nor one in a locked or party squad.
  A human is never moved. With even teams and no such bot, the answer is `CommandFull`.
- **Refusals.** `CommandExpired` once the round ended, `CommandDowned` while down,
  `CommandForbidden` in a party squad (its side is part of the lobby reservation), and
  `CommandLimited` within 10 s of the last switch.
- **Consequences.** A soldier in play pays the voluntary redeploy on the team they leave: a death,
  that team's usual ticket, and the attacker's credit if one is pending. A dead soldier keeps their
  respawn wait. One still choosing a first spawn moves to the new HQ. A traded bot leaves without
  a death, ticket or credit and redeploys after 3 s.
- **Team-only state.** Both soldiers leave their seat and squad, and lose rounds in flight,
  charges, ammo box, squad tasks, radio talkers and markers. Damage credit either way is
  cleared, so a former enemy's later death is never a teamkill. Utilities expire on their own
  because their owner's team changed. The client drops its squad roster, squad command and squad
  markers when its own team changes. The menu names the target side and the cost before the
  player confirms.

### 3.9 Downed and finishing

Lethal body damage downs a soldier for 15 s instead of killing them (`game_rules.apply_wound`).
A medic's 2.5 s hold revives them, the bleed clock or a 1.5 s give-up hold ends it, and a down
scores nothing and costs no ticket.

- **Finish.** A direct hit from an opponent on the downed body ends the revive window. A bullet,
  or an RPG-7 or tank shell striking the body, calls `game_rules.finish_downed`. The death then
  goes down the ordinary final-death path. The finisher gets the kill, the downer the usual
  assist when they are someone else, and the victim's team loses its one deferred ticket.
- **What never finishes.** Blasts and splash, a harmless hit, a teammate, a world source, and
  the victim themself. Downed soldiers keep their restrictions: no fire, only the look cone.
- **Hitbox.** A downed body on foot is recorded in the `PoseRing` as two capsules, from
  `vehicles.downed_hitbox_capsules` along the body's replicated yaw. One holds the reclined torso
  and head, the other the splayed legs. Together they cover the casualty pose
  (`law_downed_hitbox_matches_downed_pose`); the outflung arms stay outside. Their zones differ
  from the standing torso's, so the ring never blends a standing body into a lying one. Lag
  compensation therefore hits what the shooter saw: a shot rewound to the standing body before
  the down wounds no one, and the rest of the volley that downed someone cannot finish them.
- **HUD.** The finisher sees the kill marker. The victim's death card changes to
  "FINISHED BY" and the finisher, and the camera holds on them.

---

## 4. Performance, memory, and wire budgets

The 120 Hz tick budget is 8.33 ms. The live soak covers authenticated input ingestion through
the final UDP send. The rows are release measurements from [BENCH-254.md](BENCH-254.md), which gives
each one's machine and compiler. The soak predates the current compiler and has not been rerun.

| Workload | Ticks | p50 | p99 | Max |
|---|---:|---:|---:|---:|
| Live server at 120 Hz, 64 bots, 8 shards | 2,400 | 4.08 ms | 6.31 ms | 7.10 ms |
| Live server at 120 Hz, 253 bots, 8 shards | 2,400 | 4.54 ms | 6.84 ms | 7.87 ms |
| `bench_254`, 254 bots, 8 shards | 600 | 7.52 ms | 8.30 ms | 11.99 ms |
| Live loopback soak, 254 authenticated UDP sockets, 8 shards | 120 | 5.62 ms | 6.24 ms | 6.53 ms |

`bench_254` meets the budget at p99 with nothing to spare. The live soak recorded zero `bound bytes 0`
refusals and delivered all 30,480 inputs and 30,480 snapshots, with a maximum datagram of 1,200 B.

| Budget | Target | Enforcement / Verification |
|---|---|---|
| **Server tick wall time** | `≤ 8.33 ms` at 120 Hz and `≤ 16.67 ms` at 60 Hz | `tools/replay` and the live UDP soak run on request. CI tests the comparison logic without timing the server. |
| **Hot-Tick Heap Allocations** | **`0 B`** per tick (sim + DDA + carve + Soft Step + packet pack) | Enforced by Hirsel `bound bytes 0 { ... }` |
| **Max UDP datagram** | `≤ 1,200 B` (derived worst-case payload of 1,168 B) | `server` and `client_core` laws check `SERVER_MAX_DATAGRAM_BYTES` |
| **Client Downlink Cap** | **`576 kbit/s` (`72,000 B/s`)** steady (`2,400 B` burst) | Token bucket + `P3` duel set + priority accumulator |
| **Total Server Egress (254p)** | **`≤ 146.3 Mbit/s` (`18.3 MB/s`)** | `254 × 576 kbit/s` |
| **Netcode Server RAM (254p)** | **`~6.5 MB`** flat preallocated (`Columns[T]` + `Inline`) | Preallocated at match init; zero runtime growth |
| **Chunk remesh latency** | `< 0.20 ms` p99 and `< 0.12 ms` median per `32³` chunk | `hirsel.ai/voxel@1` `Simd[u64, 4]` mesher under `bound bytes 0` |
| **10-Building Collapse Step** | **`≤ 1.5 ms` p99/tick** | Budgeted `A2` Even–Shiloach forest under `bound steps` |
| **Client frame time** | `≤ 8.33 ms` (120 Hz) | Pending `client_app` measurement with forward 4× MSAA, Hi-Z, and the `A6` pacer |
| **Cross-ISA determinism** | Bit-identical SHA-256 across x86-64 Linux and ARM64 macOS | `determinism` checks the pinned state, packet, and combined hashes |

---

## 5. Delivery roadmap

### Wave 1 — Core and verification

`sim`, `bench_254`, and `determinism` provide the isolated 254-bot scenario, its timing, and the
pinned hash gate. `perf` times the live server and `voice_perf` a client's voice blocks. `fleet_control` provides the Directory and
Squad Places and signed join tickets.

### Wave 2 — Live match and client libraries

The live match runs `game_rules`, `conquest_map`, and `vehicles` through `server` and the
dedicated `server_app` CLI. UDP transport comes from `hirsel.ai/netcode@1` and
`netcode_io@1`. The mesher comes from `hirsel.ai/voxel@1`, with page allocation and upload
spans in `client_render`. `client_core`, `client_hud`, and `client_render` cover session
handling, prediction, UI, and command encoding. `client_audio` already links the native
playback and Opus archives.

### Wave 3 — Native desktop client

`client_app` links Vulkan 1.3, Wayland, PipeWire, and the existing UDP session libraries.
`--solo` starts a loopback match with bots. `--connect IP:PORT` joins a standalone server.
The headless laws read back SWISS WORKS with the POSTER HUD and exercise 60 interactive
loopback frames. Frame command encoding and late latching run under `bound bytes 0`.
The pinned `gfx` frame-begin and input wrappers allocate scratch lists.

Linux builds use the checked-in `client_app/assets.hirsel`. To regenerate it, run
from the repository root on Linux with Slang 2026.23 on `PATH` and a checkout of
`hirsel-lang/gfx` at `75703262f602d41276e683d9b1559cf1a2b8e784` in `.ci/gfx-shaders`.

```sh
mkdir -p target
hirsel build tools/scene_assets --workspace-root tools/scene_assets --release \
  --locked --grant Exec=host -o target/scene_assets
target/scene_assets .ci/gfx-shaders --slangc "${SLANGC:-slangc}"
```

The standalone Hirsel tool checks the pinned cull, UI and shared shader inputs,
builds the 1024 × 256 R8 signed-distance signage atlas and embeds the assets with
`hirsel.ai/assets` 1.5.0. Only this offline tool runs compilers. On macOS, use the
same commands with the Xcode Metal toolchain installed before building `client_app`.
It compiles all 22 Metal sources and links and embeds the resulting library.
To supply a complete prebuilt library, add `--metal-library PATH` with a path
relative to the repository root. Keep the Linux output in Git.

Replacing Slang requires the gfx compiler to lower the 20 game stages and their
shared imports to SPIR-V 1.6 with scalar layout, column-major matrices, named
entry points and the bindless capabilities in `tools/scene_assets/shaders.hirsel`.
Metal needs the same entry points and resource layouts, with Metal 3.1 source
for offline `xcrun metal` and `metallib`, or a complete native library including
`cs_voxel_cull` and `vs_ui`.

Prototype gates cover `P1` fog-of-war cost, `P2` fixed packing versus rANS, `P3` duel-set
rewind under burst loss, `P6` geodesic diffraction, and the `P4`, `P5`, `P7`, and `P9`
GPU measurements.
