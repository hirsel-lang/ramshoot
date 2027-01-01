# CPU frame preparation

The timer covers `match_camera` and `step_match_frame` through the final hgfx
packet. Each case warms up for 256 frames, then measures 4,096 frames with a
60 Hz simulation and 180 Hz presentation clock. The player strafes across a
chunk boundary on the Swiss Works bridge with the rifle visible, facing 11
or 63 moving soldiers. A mid-run RPG hit exercises dirty chunk replacement.
Both cases use Late Shift, a 2880 × 1920 viewport and the default video passes.

The HUD draw list is composed once. Camera motion, animation, mesh scheduling,
glass sorting, decal staging and command encoding run on every step. The camera
order and independent sun stream follow chunk crossings and terrain changes. The app's FX hook returns zero counts. Input generation,
carve application, validation, checksumming and reporting are outside the
timer. No window, driver, GPU submission, network or audio is involved.

## Run

Stage a scratch copy from the repository root on the build host. The manifest
gives the benchmark its own root package over the game's existing libraries.
Keep the scratch directory outside the game workspace and reuse it between
builds. Only Clock and Stdout are granted.

```sh
bench=$(mktemp -d "$HOME/.cache/hirsel-scratch/frame-cost.XXXXXXXX")
cp -R game_rules conquest_map game_net gameplay vehicles fleet_control server client_core client_hud client_render "$bench/"
cp hirsel.lock tools/frame_cost/frame_cost.hirsel "$bench/"
cp tools/frame_cost/frame_cost.hdata "$bench/hirsel.hdata"
export HIRSEL="$HOME/.cache/hirsel/self-host/hirsel" HIRSEL_CACHE_DIR="$HOME/.cache/hirsel" HIRSEL_MAX_JOBS=8
(cd "$bench" && "$HIRSEL" lock . && "$HIRSEL" build . --release -o A)
```

For B, copy only changed sources into the same scratch layout and build
with `-o B`. Use the same compiler revision for both. In the scratch
directory, set `cpu` to an available logical CPU on a quiet core.

```sh
taskset -c "$cpu" "$HIRSEL" prof exec ./A --out A.hprof >profile.log
"$HIRSEL" prof top A.hprof
for run in A1 B1 A2 B2; do
    taskset -c "$cpu" "./${run%?}" >"$run.log" || exit 1
    awk '$1 == "frame" {print $2, $3, $5}' "$run.log" >"$run.digest"
    cmp A1.digest "$run.digest" || exit 1
    grep '^ns ' "$run.log"
done
```

Each `frame` row records remote count, zero-based sample number, elapsed
nanoseconds, digest, draw preparation ns and command encoding ns. The remaining
time covers camera and terrain work. The digest is XXH3-64 of the command stream,
camera, culling and frame uniforms, camera order and the packed blocks it
references, the sun stream, glass, decals,
instances and joint poses.
Compare all digest rows before interpreting the timing summaries. Profiles
cover the whole program including setup and hashing. Use unprofiled logs for
the timings.
