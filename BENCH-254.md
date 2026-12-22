# Server performance

`perf/run.py` builds the release programs, runs the workload, checks the simulation against a
recorded reference, reports the timings and compares them with an earlier run. Run it from the
repository root on Linux:

```sh
perf/run.py check --hirsel "$HIRSEL" --out /tmp/ramshoot-perf
```

It exits nonzero and prints a `FAIL` line for a simulation that differs from the reference, naming
the first tick and the part of the state, and for a timing slower than the run given to
`--against`. The output directory keeps every tick's timing, every tick's digests and `run.json`.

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
average of shorter windows. Comparisons use the median round of each percentile.

Bots receive no snapshots, so the live server workload covers movement, bots, combat, vehicles and
terrain but not fog of war, snapshot encoding or UDP sends. `bench-254` covers encoding, and the
[soak](#loopback-soak-with-real-clients) covers real clients.

## The simulation check

A bots-only match depends on its seed alone: repeats, 1, 2, 4 and 8 shards, and paced and unpaced
runs give the same state after every tick. A separate, untimed run digests the state after each
tick, in sections (`rules`, `soldiers`, `weapons`, `squads`, `bots`, `vehicles`, `projectiles`,
`terrain` and `replicated`; `state` and `packets` for `bench-254`). Timed runs digest only their
last tick, after the timing ends, and must land on the same state.

The reference in `perf/reference/` was recorded from commit `186ad3e`, the last source the LLVM
compiler `19b2b163` built, with only this driver and digest added. The current source and compiler
must reproduce it exactly. That shows the port and the compiler change left these matches alone. It
does not show that the old build was right, and it says nothing about what these matches never
reach: human input, connections and rewind, fog of war, the live server's snapshots and voice.

A change that is meant to alter gameplay needs a new reference. Record it from a compiler already
known to be right, and commit it with the change:

```sh
perf/run.py check --hirsel "$HIRSEL" --out /tmp/ramshoot-reference --record
cp /tmp/ramshoot-reference/run/*.digests perf/reference/
```

## Timing on an isolated machine

Timings compare only between runs from the same machine, CPUs, kernel and frequency settings.
`run.py` also records how many CPUs other processes kept busy during every timed run, from the
kernel's cgroup accounting, so work that starts and ends inside a run counts. More than 0.25 in any
round makes the whole run's timing invalid, and it is never compared. The load average cannot show
this: it lags, and it includes the workload itself. Build a bundle here, copy it, and run it
there; it needs Python 3 and nothing else from this repository:

```sh
perf/run.py bundle /tmp/bundle --hirsel "$HIRSEL"
# On the machine, holding its lease:
./bundle/run.py run --bundle bundle --out run --cpus 0-15 --rounds 5 --sudo-perf --against bundle/reference/baseline.json
```

To judge a new compiler, bundle the same commit with both compilers and run the two bundles in one
lease, the second with `--against` the first run. A newer compiler can carry newer versions of the
QUIC packages, and the build then refuses a stale `hirsel.lock`. Refresh it with that compiler's
`hirsel lock .` in a separate clone and bundle there, so the two sources differ in the lock alone.

`--sudo-perf` counts DRAM bytes, which Linux reports for the whole machine, so nothing else
may run. The memory counts subtract a run of zero ticks, which only opens the match.

`check` also profiles each simulation with `hirsel prof` after the timed rounds and reports the
functions with the most self time. Self time needs only the sampled instruction, so a capture with
truncated caller stacks still gives it, and the report prints the profiler's warnings. When a
capture fails, or loses or cannot resolve more than 1% of its samples, the report says
`UNAVAILABLE` and why.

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

```sh
HIRSEL=/workspace/code/ramshoot-toolchain/03a1faa1/hirsel
export TMPDIR=/dev/shm/hirsel-14005a HIRSEL_JOBS=2 HIRSEL_MEMORY_LIMIT=2G
mkdir -p "$TMPDIR"
timing=/workspace/code/hirsellang/core/tools/timing_shield.py
python3 "$timing" run --also 4-7,12,20-23,28 -- \
  python3 "$timing" scope 2147483648 -- taskset -c 16-23,28 \
  python3 server/check_live_soak.py --hirsel "$HIRSEL"
```

The check runs the exact `law_3_254_bot_loopback_udp_soak` selector with `--release --frozen
--rerun` and reads the executed law's counters and timings.
