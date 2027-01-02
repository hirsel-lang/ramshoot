# Server performance

Build the standalone Hirsel driver and a workload from the repository root. Set `HIRSEL` to
the absolute path of the compiler. One replay checks every state and packet digest without
running timing rounds, Git, Linux counters or the profiler.

```sh
(cd tools/replay && "$HIRSEL" build . --frozen --grant Exec=host -o /tmp/ramshoot-perf)
"$HIRSEL" build bench_254 --locked -o /tmp/bench-254
/tmp/ramshoot-perf replay bench-254 --binary /tmp/bench-254
```

For the live server, build `perf` in place of `bench_254` and pass its executable to
`replay server-64` or `replay server-253`. The driver supplies the workload's fixed arguments.
With `--out DIR` it keeps the raw output and digest table in a new directory. Pass
`--input DIR/bench-254.raw` instead of `--binary` to check a capture again. Plain replay
and `compare BASELINE CANDIDATE` take data paths relative to the current directory.
The comparison reads a run directory or its `run.json`, including earlier runs.

The optional Linux experiments read `/proc` and `/sys`. Start the driver in `/` as your usual
user and supply the checkout with `--repo`. This also enables absolute data paths.
The driver can run host commands and write to the directories you can access. Run only
trusted programs and bundles. For `check` and `bundle`, first build `perf` interactively
and review its loopback UDP grants. The compiler needs remembered approval in that checkout
for subsequent noninteractive builds. Supply `--package-store DIR` if the store differs from
`.store`.

```sh
"$HIRSEL" build perf --locked --package-store .store -o /tmp/server-ticks
repo=$PWD
(cd / && /tmp/ramshoot-perf check --repo "$repo" --hirsel "$HIRSEL" --out /tmp/ramshoot-check)
```

It exits 1 and prints a `FAIL` line for a simulation that differs from the reference, naming
the first tick and the part of the state, and for a timing slower than the build it is compared
with. When nothing failed but the timings could not be judged, it exits 2 and says `INCONCLUSIVE`
and why. That counts neither for a build nor against it. The output directory keeps every tick's
timing, every tick's digests and `run.json` under `run/` for `check` or directly in `--out`
for `run`. Hirsel's child wait API reports termination only, so new runs mark
`peak_rss_kib` as `null`.

## What runs

| Workload | Program | Ticks |
|---|---|---:|
| `server-64` | The live match server, 64 bots, 8 shards, 120 Hz, seed 14145 | 2,400 |
| `server-253` | The same with 253 bots, its most | 2,400 |
| `bench-254` | `bench_254`: 254 bots on the older `sim` kernel and a snapshot for each, 8 shards | 600 |

The live server is timed twice, and the two are never combined:

- **Paced** runs the loop `server_app` runs, on the real 120 Hz schedule. It reports deadline
  misses (a tick that ends after the next one is due) and the worst lateness. A server that cannot
  keep up starts each tick late, so its lateness grows for the rest of the run.
- **Unpaced** runs the same ticks back to back on a virtual clock. It reports throughput and the
  cost of a tick with nothing waiting.

Percentiles are nearest-rank over every tick of a run, including the first. A run's p99 is never an
average of shorter windows.

Bots receive no snapshots, so the live server workload covers movement, bots, combat, vehicles and
terrain but not fog of war, snapshot encoding or UDP sends. `bench-254` covers encoding, and the
[soak](#loopback-soak-with-real-clients) covers real clients.

## The simulation check

A bots-only match depends on its seed alone: repeats, 1, 2, 4 and 8 shards, and paced and unpaced
runs give the same state after every tick. A separate, untimed run digests the state after each
tick, in sections (`rules`, `soldiers`, `weapons`, `squads`, `bots`, `vehicles`, `projectiles`,
`terrain` and `replicated`; `state` and `packets` for `bench-254`). Timed runs digest only their
last tick, after the timing ends, and must land on the same state.

The `bench-254` reference covers Physics `80fee258` and Netcode `884ece28`.
On x86-64 Linux, Hirsel `156903db9d` in release mode reproduced both previous
columns for all 600 ticks at Ramshoot `0ff216f1`. Both columns change at tick 1
with the new pins. The world hash now includes body contact revisions, retained
pairs and resting supports. Capsule contact with crate faces also changed
(see [the decoded comparison](determinism/README.md)). The packet hash covers
length-prefixed plaintext in viewer order, including the new snapshot framing and
Ramshoot’s change mask for each projected entity.

One and eight shards produced identical state and packet words on every tick.
Both runs built 152,400 packets, peaked at 1,200 bytes and reported zero allocation
refusals. Shots went from 26,473 to 26,421, hits from 2,802 to 2,822 and carves
from 355 to 359. Mean entities per packet went from 79 to 74.

Netcode `6319e08` shares a visible entity’s value across viewers while keeping
each viewer’s acknowledgement history separate. Compared with Ramshoot
`a05bd51c` on the same x86-64 Linux host with eight shards, all 600 state
and packet digests matched. Peak RSS fell from 187,948 to 62,416 KiB.
The 253-bot server run ended with the same nine digest words after 2,400 ticks.
Peak RSS fell from 243,624 to 115,724 KiB. That workload reserves viewer
capacity but sends no snapshots. These are single runs for memory comparison.

The Conquest references for wire revision 33 were recorded on x86-64 Linux
with Hirsel `87eeccef`. With one and eight shards, all nine full 64-bit words
agreed on every tick for both 64 and 253 bots. The tables store the upper
32 bits of each word. The 600-tick, 254-player reference is unchanged.

Compared with `204d6fec`, the first differences are in terrain on tick 331
for 64 bots and tick 315 for 253. The terrain word now covers suspended
debris sampling and pieces waiting for launch. An instrumented replay
isolated the encoding change to exactly those ticks with a suspended solve
or pending debris, eight ticks and 41 ticks respectively.

The first change to live bodies is on tick 2,051 of the 253-bot match.
A brick at (102, 10, 165) now starts falling with its section. The 120 Hz
host admits it on tick 2,063, after the 100 ms delivery interval, and
records the new cover on tick 2,377. Running the previous launch timing
on the same scene reproduced the earlier admission on tick 2,051.

The previous tables from `204d6fec` with Hirsel `87eeccef` agreed with
Ramshoot `52d78209` built with the previous public compiler `3da3a31e`.

The old references at `8cee99c3` first differ on tick 1 in rules, soldiers,
weapons, bots, vehicles, projectiles, terrain and replicated state. The
squad word still matches there. The intervening gameplay revisions include
new match settings, mining and charges, structural loads and falling damage.
The server digest now includes falling sections, their shared damage records
and the state of their pivots.

The `8cee99c3` tables were recorded with Hirsel `3da3a31e`. Five sections
first differed from `4bb28efd` on tick 1. Swiss Works gained
buildings, paving, quays and bridge hardware in `9cbaf105` and `2c2c48dc`.
The bots use the terrain for navigation, and the snapshots reflect the
resulting player state. Since `645e3da7` the soldier digest also includes
each player's carried block count, even when zero. A diagnostic build with
the old hall, watchtower and Swiss Works builders and the old soldier encoding
reproduced the previous `terrain`, `bots`, `soldiers` and `replicated` words on
tick 1 for both populations. The remaining difference, `vehicles`, includes
the physics world hash. Comparing `0ff216f1` with the physics and netcode
cutover in `1deb95bb` isolated that change from `8e97cd58` to `dc2f549e`
on the first tick of both matches.

On x86-64 Linux, Hirsel `849f21654c27` diverged from the published
`3da3a31e` with the same game sources and lock. Both Conquest runs first
differ at tick 12 in `vehicles` and `replicated`. In the 64-bot run, vehicle
slots 2 and 5 already have different velocities. The older 254-player
simulation first differs in `state` at tick 52 and `packets` at tick 53.
Changing from one to eight shards did not explain these differences.
The references for that regression remain in the history at `8cee99c3`.
Once the actions differ, the timings cannot establish a compiler speedup.

The current source and compiler must reproduce each reference exactly. These matches leave
human input, connections and rewind, fog of war, the live server's snapshots and voice untested.

A change that is meant to alter gameplay needs a new reference. Record it from a compiler already
known to be right, and commit it with the change:

```sh
repo=$PWD
(cd / && /tmp/ramshoot-perf check --repo "$repo" --hirsel "$HIRSEL" --out /tmp/ramshoot-reference --record)
cp /tmp/ramshoot-reference/run/*.digests perf/reference/
```

## Timing two builds

Compare builds by running them in turn. `--beside` alternates two bundles round by round and
changes which goes first, so other work and a drifting clock reach both. The machine need not be
quiet. Each bundle includes the native driver, both executables, their identities and the
references. Copy both bundles to the measurement host.

```sh
repo=$PWD
(cd / && /tmp/ramshoot-perf bundle /tmp/new --repo "$repo" --hirsel "$HIRSEL")
# On the machine, with a bundle of the older build in old:
here=$PWD
(cd / && "$here/new/replay" run --repo "$here" --bundle new --beside old --out run --cpus 0-15)
```

Each round gives one ratio, new over old, for every measure. A measure fails when all the pairs are
above its limit and passes when none is. Pairs on both sides of the limit are inconclusive, and so
are fewer than five. Two equal builds still agree on which is slower in five pairs out of five 1
time in 16, so repeat a failure that rests on one measure alone. The report prints each build's
clock, because a build that leaves the CPU idle for longer can run its paced ticks at a lower one.

`--against` compares with a finished run instead, by the median round. It accepts only a run from
the same machine, CPUs, kernel and frequency settings, and it needs a quiet machine. The driver
subtracts reaped child CPU time in `/proc/self/stat` from the change in cgroup CPU usage, so work
that starts and ends inside a round counts. The load average cannot show this: it lags, and it
includes the workload itself. A run of one bundle repeats a round with more than 0.25 busy CPUs, up
to six times in all. If one still shared the machine, the timing is inconclusive.

To judge a new compiler, bundle the same commit with both compilers. A newer compiler can carry
newer versions of the QUIC packages, and the build then refuses a stale `hirsel.lock`. Refresh it
with that compiler's `hirsel lock .` in a separate clone and bundle there, so the two sources differ
in the lock alone.

`--cpus` pins the child with `taskset`. The timing commands try `perf stat` for DRAM bytes
and process counters. Linux reports DRAM traffic for the whole machine, so other work adds to
it. The counts subtract a run of zero ticks, which only opens the match. `--sudo-perf` requests
`sudo -n perf`. Hirsel starts Linux children with no new privileges, so a host that requires
privilege elevation reports unavailable counters. Timing comparisons then exit inconclusive.

`check` also profiles each simulation with `hirsel prof` after the timed rounds and reports the
functions with the most self time. Self time needs only the sampled instruction, so a capture with
truncated caller stacks still gives it, and the report prints the profiler's warnings. When a
capture fails, or loses or cannot resolve more than 1% of its samples, the report says
`UNAVAILABLE` and why.

### What fails

Both comparisons judge each workload's p50 and p99, and the cycles the program spent on a tick. The
limits come from the spread between quiet runs of one build on the machine below:

| Measure | Fails above | Largest change between two runs of one build |
|---|---:|---:|
| Cycles a tick | 1.02x | 0.3% |
| p50 | 1.05x | 3.2% |
| p99 | 1.10x | 2.9% |

Single rounds move more, up to 4.7% at p50, so run at least the default three. The worst tick,
deadline misses and DRAM bytes repeat too poorly to have a limit. They are reported only.

Cycles are the steadier measure because the CPU does not always run at the same speed. The same
build has taken 12% to 18% longer in one run than in another while its cycles agreed within
0.3%. With `--against`, wall times whose clocks differ by more than 3% are therefore inconclusive,
not a regression or a pass. Cycles alone would miss a build that waits more or spreads its work
badly over the shards, so both are judged.

With a deliberate slowdown of a million cycles a tick, the comparison failed `server-64` on
cycles (1.024x), paced p50 (1.063x) and unpaced p50 (1.104x). `server-253` does three times the
work, and the same slowdown moved its cycles 1.0% and its p50 3.5% to 4.7%, inside the limits.
Smaller regressions than these need a profile or more rounds.

## Baseline

Recorded 22 December 2026 on a quiet machine: source `a4e78e4`, Hirsel `e16677f281`
`--release`, on `bazelbox-04`, an i9-13900 on CPUs 0-15 (its performance cores), Linux
7.0.0-22, `powersave` governor, turbo on. Each figure is the median of three rounds, except that
the worst tick is the worst of all three. No paced round missed a deadline.

| Workload | p50 (ms) | p95 (ms) | p99 (ms) | Worst (ms) | Ticks/s |
|---|---:|---:|---:|---:|---:|
| `server-64` paced | 4.079 | 5.839 | 6.310 | 7.098 | 120.0 |
| `server-64` unpaced | 1.571 | 2.035 | 2.186 | 2.392 | 642.6 |
| `server-253` paced | 4.540 | 6.155 | 6.841 | 7.869 | 120.0 |
| `server-253` unpaced | 4.201 | 4.822 | 5.076 | 6.480 | 236.0 |
| `bench-254` unpaced | 7.522 | 7.925 | 8.297 | 11.991 | 134.8 |

| Simulation | DRAM read (B/tick) | DRAM written (B/tick) | Instructions (M/tick) | Cycles (M/tick) | Clock (MHz) | Peak RSS (MiB) |
|---|---:|---:|---:|---:|---:|---:|
| `server-64` | 34,284 | 7,685 | 61.4 | 23.8 | 5,246 | 177 |
| `server-253` | 121,967 | 28,670 | 212.2 | 87.2 | 5,155 | 177 |
| `bench-254` | 1,100,865 | 467,962 | 527.2 | 224.9 | 4,681 | 130 |

The live server fits the 8.33 ms budget with 253 bots. `bench-254` fits it at p99 with nothing to
spare, and passed it on 1 to 31 of its 600 ticks a round.

Paced ticks are slower than unpaced ones, most of all in the small match. The threads sleep between
ticks, and under `powersave` the clock drops with them. The paced figures describe a server on this
machine with these settings. The unpaced ones describe the code.

### Against the previous compiler

Hirsel `6ec2ccd992` built source `6fed9de`, which differs from the baseline's in the server only by
the lock file. Both ran in the same session. The newer compiler reads and passes `Shared` values
without copying them and keeps floats in vector registers.

| Workload | p50 (ms) | p99 (ms) | Cycles (M/tick) |
|---|---:|---:|---:|
| `server-64` paced | 4.213 to 4.079 | 7.037 to 6.310 | |
| `server-64` unpaced | 2.239 to 1.571 | 2.805 to 2.186 | 41.3 to 23.8 |
| `server-253` paced | 5.562 to 4.540 | 6.504 to 6.841 | |
| `server-253` unpaced | 5.882 to 4.201 | 6.665 to 5.076 | 122.8 to 87.2 |
| `bench-254` unpaced | 8.861 to 7.522 | 9.596 to 8.297 | 261.4 to 224.9 |

### Against LLVM

The LLVM build of the reference source ran the same simulations in 31% to 33% of the baseline's
cycles. It ran on `bazelbox-03`, the same model of machine, where Hirsel `6ec2ccd992` took the same
cycles as on `bazelbox-04` to within 0.4%. The clocks differed, so compare the cycles and not the times:

| Workload | p50 (ms) | p95 (ms) | p99 (ms) | Worst (ms) | Ticks/s | Cycles (M/tick) |
|---|---:|---:|---:|---:|---:|---:|
| `server-64` paced | 3.147 | 3.862 | 4.242 | 4.644 | 120.0 | 7.7 |
| `server-64` unpaced | 0.649 | 0.783 | 0.837 | 1.043 | 1,537 | 7.7 |
| `server-253` paced | 5.133 | 6.984 | 7.798 | 8.937 | 120.0 | 28.6 |
| `server-253` unpaced | 1.913 | 2.178 | 2.295 | 2.658 | 519 | 28.6 |
| `bench-254` unpaced | 2.567 | 2.733 | 2.794 | 2.891 | 390 | 68.8 |

### Where the time goes

The functions with the most self time in the baseline build, from `hirsel prof` on another
machine:

| Simulation | Self time |
|---|---|
| `server-64` | `move_bytes` 10.6%, `collide_shape_with_voxels` 9.0%, `gather_capsule_contacts` 6.4%, `vehicles.step_bullet` 5.6%, `add_voxel_contacts` 5.5% |
| `server-253` | `collide_shape_with_voxels` 11.1%, `move_bytes` 9.1%, `gather_capsule_contacts` 8.1%, `add_voxel_contacts` 7.1%, `finish_voxel_contacts` 5.0% |
| `bench-254` | `schedule_viewer_tick` 9.9%, `collide_shape_with_voxels` 5.6%, `sift_down_by_index` 5.2% |

Most of the remaining `move_bytes` time comes from the `physics` package's collision and character
steps.

## Snapshot ranking on 26 December 2026

On Ramshoot `bd5f447`, Hirsel `62bf3efcb4` (`--release`) ran `bench-254` in **242.20 million
instructions per tick** on one shard, down 17.9% from the 294.85 million measured on 25 December
with the same workload. The two measurements were taken on the same host a day apart.
CPU 0 retired 72,698,523,396 user instructions over 300 ticks and 39,289,366 over zero ticks.
Subtracting startup gave 67.99 million user cycles per tick and 3.56 instructions per cycle.

On eight shards, all 600 ticks matched both columns in `perf/reference/bench-254.digests`.
The run built 152,400 packets with zero allocation refusals. Three separate runs without
`--digest` gave the following timings on `bazelbox-03` (i9-13900, CPUs 0–15, Linux 7.0.0-22,
`powersave`, turbo on). The table gives the median of three rounds and the worst tick across
all three. Other processes used 1.00–1.01 CPUs after the six retries, above the 0.25 limit.
The wall times are observations only.

| p50 (ms) | p95 (ms) | p99 (ms) | Worst (ms) | Ticks/s |
|---:|---:|---:|---:|---:|
| 5.162 | 5.905 | 6.262 | 7.388 | 190.75 |

The eight-shard profile attributed **21.6% of sampled cycles** to `netcode`'s `sort_ranked`
and its callees (13.67 of 63.27 billion). That includes 10.2% in the comparison callback
and 1.5% in the swap callback. Of 1,414 samples, none were lost or unresolved and 48 had
incomplete stacks. The earlier 26.6% summed self time in `sift_down_by_index` and the two callbacks.
This build labels both heap helpers `{helper#70}`, a name it also uses for physics routines.

Ramshoot now uses [netcode `a3a3b4fc32`](https://github.com/hirsel-lang/netcode/commit/a3a3b4fc32e0c98155d82d18a6af215f1a3f5d99).
Its scheduler extracts only the requested prefix of each aged and accumulator list, preserving
the full sort's order, including ties. On Hirsel `7b7de3c893` (`--release`, eight shards), all
600 state and packet digest pairs matched the unchanged reference, with 152,400 packets and
zero allocation refusals. The timings and profile above predate this change.

To reproduce the profile, build the standalone driver above in the current checkout first.
Run the following from the root of a scratch checkout of `bd5f447` with Hirsel
`62bf3efcb4`. Both kits update only the workspace's unrelated `s3` lock entry from 2.0.6
to 2.0.7. Subtract the zero-tick counters
from the 300-tick counters and divide by 300. Time the eight-shard run separately from the
digest check and profile.

```sh
"$HIRSEL" build bench_254 -o bench.rel
for n in 0 300; do
  taskset -c 0 perf stat -e instructions:u,cycles:u -- ./bench.rel --shards 1 --ticks "$n" >/dev/null
done
repo=$PWD
(cd / && /tmp/ramshoot-perf replay bench-254 --repo "$repo" --binary ./bench.rel --cpus 0-15 --rounds 3 --out wall)
taskset -c 0-15 "$HIRSEL" prof run bench_254 --tasks --out bench.hprof -- --shards 8 --ticks 600
"$HIRSEL" prof top bench.hprof --limit 1024
"$HIRSEL" prof callees bench.hprof hirsel.ai/netcode@2/priority/sort_ranked --depth 4
"$HIRSEL" prof callers bench.hprof '{helper#70}' --depth 1
```

## Voice

`voice_perf` times one microphone encode and the game's playout of three squad and three proximity
talkers every 20 ms. The game uses native Hirsel Opus at 32 kbit/s per mono stream. Packets arrive
10 to 25 ms after they are sent. Playout uses only packets that have arrived.

```sh
"$HIRSEL" build voice_perf --locked --package-store .store -o /tmp/voice_blocks
/tmp/voice_blocks
```

Each mode runs three unpaced rounds and one paced round of 500 blocks. For a short run use
`/tmp/voice_blocks --rounds 1 --blocks 32`. Add `--rows` to include the raw nanosecond rows
with each summary. For a single raw trace, use `/tmp/voice_blocks MODE BLOCKS [--paced]`.
Only the full sequence compares rounds and enforces the budgets.

`talk` delivers every packet. In `conceal` all six talkers lose the same two consecutive packets
out of every ten. The game uses classic packet loss concealment (PLC) for missing or late frames.
The local CELT encoder sends no repair data. In the 32-block run, the mixer conceals 42 of 42
missing playout frames and recovers 0 of 42 through redundancy. These counts include blocks
spent waiting for a later packet.

The `play` times exclude microphone encoding. Speech generation happens outside the measured
block. The sequence exits 1 if any block takes 20 ms or longer, paced playout ends late, a replay
differs, either route stays silent, or the expected six-talker work is incomplete.

## Loopback soak with real clients

The release law ran 120 ticks at 120 Hz with 254 authenticated UDP client sockets and eight
persistent server shards. All 30,480 inputs arrived and all 30,480 snapshots decoded on their
destination sockets. The largest datagram was 1,200 B. The run recorded zero drops and zero
`bound bytes 0` refusals.

Measured on the Ryzen 9 5950X with Hirsel `03a1faa1`, LLVM `--release`, and shielded CPUs
`16-23,28` with a 2 GiB memory cap. The total measures server wall time from input ingestion
through the final UDP send.

| Stage | p50 (ms) | p95 (ms) | p99 (ms) | Max (ms) |
|---|---:|---:|---:|---:|
| Authenticated UDP ingress | 0.447 | 0.710 | 0.774 | 0.786 |
| Movement prep, step and merge | 1.402 | 1.694 | 1.775 | 1.797 |
| Gameplay and snapshot preparation | 0.174 | 0.206 | 0.219 | 0.223 |
| Snapshot phase excluding the longest shard send | 3.381 | 3.568 | 3.626 | 3.785 |
| Longest shard UDP send | 0.181 | 0.201 | 0.260 | 0.295 |
| **Total** | **5.616** | **6.078** | **6.237** | **6.525** |

Each shard sends through a member of the same bound UDP endpoint and returns viewer bookkeeping.
The shared snapshot frame stages Ch 1 payloads for clients with unacknowledged carves. The slowest
movement shard per tick took 1.277 ms at p50 and 1.702 ms at max. The slowest snapshot encoder
took 3.227 ms at p50 and 3.493 ms at max.

The prior 12-tick run on Hirsel `d3704d29` measured 6.465 ms p50 and 7.460 ms max. The parent
server, measured at 120 ticks on the same `03a1faa1` toolchain and shielded cores, measured
6.439 / 7.362 / 7.801 ms p50/p99/max. This run passed the 8.33 ms p99 gate and improved on both
historical thresholds. The 5.5 ms p50 and 6.5 ms max targets remain open.

The ordinary `law_3_254_bot_loopback_udp_soak` checks the real round trips, MTU, shard
completions, zero refusals and all 120 measurements for each stage on every run. To enforce
the wall-time limits too, build the benchmark entry from the same server test sources.
Run the resulting executable on a quiet host with CPUs reserved for the measurement.

```sh
loopback='127.0.0.1/32 0-65535'
"$HIRSEL" test server --frozen --package-store "${PACKAGE_STORE:-.store}" \
  --entry ramshoot.ai/server@0/server/benchmark_254_socket_soak \
  --set build.root_limit=1610612736 --grant Clock --grant Tasks --grant Stdout \
  --grant "Net=UdpBind $loopback;UdpSend $loopback" -o ./soak-254 && \
  ./soak-254
```

Each invocation of `./soak-254` runs the full match and prints the counters, stage percentiles,
finishing shards and deadline misses. It exits unsuccessfully if the server total reaches
6,465,000 ns at p50, 8,330,000 ns at p99 or 7,460,000 ns at max. Deadline lateness includes
client input sends and is reported separately from the server total.

`SOAK_254_WALL_NS` gives sums and per-tick percentiles for the entire loop. Each
tick starts at the end of the preceding receive batch and ends after decoding
the last snapshot. Pacing measures the sleep call, including the first wait.
Client send includes command preparation, sealing and UDP sends. Receive reads
each datagram into a reusable buffer. Decode reads its exact byte range before
the next receive. Bookkeeping is the remaining time between these
intervals and server service, including counters and sample recording. The probe
checks that all six intervals account for the full loop. Setup and final checks
are timed separately. Wire totals count sealed UDP payload bytes in each direction.
The service and wall tail rows show the stages on the actual p99 and maximum ticks.

`SOAK_254_DECODE_NS` breaks down `client_decode` for all 254 datagrams per tick.
`packet_open` covers the outer header, replay check and authenticated open.
`validate` checks the recipient and reads the wave, dated aim and world sections.
`netcode` measures `client_handle_snapshot_payload`, including its own validation
and state updates. `control` drains control events and checks the snapshot tick.
`other` includes the MTU check, timer reads and accounting outside those spans.

## Last Call on the bridge

This separate probe runs the featured Swiss Works match at 120 Hz with fog of war
and 12 seats. Six authenticated UDP clients take bot seats, then two more join
after 480 ticks. Eight is the normal per-source limit. Each client starts near
the bell and sends movement and fire commands for the rest of the match. The
first window captures the bell and the next 480 ticks cover a contested deck.
The probe checks every input and snapshot, the 1,200-byte MTU, bot replacement,
movement, shots and the allocation bound. Timing has no pass threshold.

```sh
loopback='127.0.0.1/32 0-65535'
"$HIRSEL" test server --frozen --package-store "${PACKAGE_STORE:-.store}" \
  --entry ramshoot.ai/server@0/server/benchmark_last_call \
  --set build.root_limit=1610612736 --grant Args --grant Clock --grant Tasks --grant Stdout \
  --grant "Net=UdpBind $loopback;UdpSend $loopback" -o ./last-call
./last-call
./last-call --eight
```

The default runs on the lead unit. `--eight` exercises the former eight-shard
configuration. On Linux, prefix either command with
`perf stat -e task-clock,context-switches,instructions:u --` for whole-process CPU
use including clients and setup. Compare interleaved runs on the same cores.

Each window has its own cadence. Seat admission times are separate. The generator
queues inputs before the scheduled start. Server time spans UDP ingress through
the hosted tick's final send. `host_other` includes fog of war and the remaining
host work. Worker spans report the longest compute time in each parallel phase
and overlap the phase totals. UDP measures the longest send. The generator covers
input production and client receive and decode. `synchronized` sums generator
and server work, excluding pacing sleeps. `late` counts finishes past the next
scheduled tick, including any start delay. `server_over` and `sync_over` count
work longer than one tick. The two tail rows identify the actual p99 and maximum
server ticks. Snapshot bytes total the sealed datagrams per tick. World bytes
measure the first client's decoded world section re-encoded outside the timed work.
