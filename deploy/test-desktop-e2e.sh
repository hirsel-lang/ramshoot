#!/usr/bin/env bash
# Drive the shipped Wayland client with a real seat. Weston's headless backend
# has no mouse, so it can submit frames indefinitely without ever capturing it.
set -euo pipefail

if [[ $# == 1 ]]; then
    exec xvfb-run -a -s '-screen 0 1280x720x24 -nolisten tcp' bash "$0" --xvfb "$1"
fi
[[ $# == 2 && $1 == --xvfb ]] || { echo "Usage: $0 BUNDLE_DIR" >&2; exit 2; }
bundle=$(cd -- "$2" && pwd -P)
server_bin=${RAMSHOOT_TEST_SERVER:-$bundle/ramshoot-server}
runtime=$(mktemp -d "${RUNNER_TEMP:-/tmp}/ramshoot-desktop.XXXXXX")
export HOME=$runtime XDG_CONFIG_HOME=$runtime/config XDG_RUNTIME_DIR=$runtime
stop_child() {
    local pid=$1 name=$2
    if [[ -n $pid && $(ps -o comm= -p "$pid" || true) == "$name" ]]; then
        kill "$pid" || true
        wait "$pid" || true
    fi
}
cleanup() {
    local result=$?
    stop_child "${server:-}" ramshoot-server
    stop_child "${weston:-}" weston
    if (( result )); then
        for log in "$runtime"/*.log; do
            echo "=== ${log##*/} ===" >&2
            grep -E 'wl_pointer[@#][0-9]+\.(motion|button)|zwp_locked_pointer_v1.*(locked|destroy)|^profile_frames (pause_pointer|live_acked|poll_frames)' "$log" | tail -n 22 | cut -c1-240 >&2 || true
            tail -n 15 "$log" | cut -c1-240 >&2
        done
    fi
    if [[ -n ${shots:-} ]]; then rm -rf -- "$shots"; fi
    rm -rf -- "$runtime"
}
shots=
server=
weston=
trap cleanup EXIT

# Make the Linux CI job independent of a physical GPU.
lvp=(/usr/share/vulkan/icd.d/lvp*.json)
export VK_DRIVER_FILES=${lvp[0]}
[[ -f $VK_DRIVER_FILES ]] || { echo 'Missing Mesa lavapipe Vulkan driver' >&2; exit 1; }

# Relative motion during capture offsets the next client's absolute clicks
# on the X11 backend. Each independent playthrough needs a fresh seat.
start_desktop() {
    export WAYLAND_DISPLAY="ramshoot-$mode"
    weston --no-config --backend=x11-backend.so --renderer=pixman --shell=kiosk-shell.so \
        --width=1280 --height=720 --idle-time=0 --socket="$WAYLAND_DISPLAY" >"$runtime/$mode-weston.log" 2>&1 &
    weston=$!
    window=$(timeout 10s xdotool search --sync --onlyvisible --class '[Ww]eston')
    xdotool windowfocus "$window" mousemove --window "$window" 730 260
}

# Wait for the client to observe the event. Frames can queue up while the
# driver is waiting for the server to report the join. libwayland uses @
# for object IDs on Ubuntu 24.04 and # on 26.04.
events() {
    local pattern=$1 left=${2:-1} line
    while IFS= read -r line; do
        # shellcheck disable=SC2254 # Callers pass globs with variable object IDs.
        case "$line" in
            $pattern)
                left=$((left - 1))
                if (( left == 0 )); then return; fi
                ;;
        esac
    done
    echo "Client exited while waiting for $left more events matching $pattern" >&2
    return 1
}
frames() {
    events '*wl_surface[@#]*.attach(wl_buffer[@#]*' "$1"
}
click() {
    echo "Click $1"
    xdotool mousemove --window "$window" "$2" "$3"
    events "*wl_pointer[@#]*.motion(*, $2.0*, $3.0*)"
    frames 2
    xdotool mousedown 1
    events '*wl_pointer[@#]*.button(*, 272, 1)'
    frames 1
    xdotool mouseup 1
}
play() {
    frames 5
    click Continue 420 525
    frames 5
    if [[ $1 != practice ]]; then
        click 'Quick Play' 195 316
        # An empty lobby opens a public room. Wait for its own match to
        # admit the player before clicking Deploy. Match 1 is the primary.
        if ! read -r -t 25 joined <&3 ||
            [[ $joined != *' match_id='*' humans=1 '* || $joined == *' match_id=1 '* ]]; then
            echo "$1 Quick Play did not seat the client in a public room" >&2
            return 1
        fi
        frames 5
        click Deploy 270 533
    else
        click 'Knock Pass' 380 392
        frames 5
        click 'Start practice' 757 492
    fi
    # Menu motion also produces relative events. Wait for pointer capture
    # before moving and firing so menu events cannot satisfy the assertions.
    events '*zwp_locked_pointer_v1[@#]*.locked()'
    frames 3
    xdotool keydown w mousemove_relative 24 6 mousedown 1
    events '*zwp_relative_pointer_v1[@#]*.relative_motion(*'
    frames 4
    xdotool mouseup 1 keyup w
    events '*wl_pointer[@#]*.button(*, 272, 0)'
    if [[ $1 != practice ]]; then
        # Mouse 4 is the only direct pickaxe binding. The grave key was too easy
        # to hit accidentally and is intentionally no longer part of defaults.
        xdotool click 8
        events '*wl_pointer[@#]*.button(*, 275, 1)'
    else
        # A single wheel-up notch from the rifle must draw the pickaxe.
        xdotool click 4
        events '*wl_pointer[@#]*.axis(*'
    fi
    frames 5
    xdotool mousedown 1
    events '*wl_pointer[@#]*.button(*, 272, 1)'
    frames 12
    xdotool mouseup 1
    # Pause without moving the mouse. The arrow must come back before
    # the first motion event. Resume and require a second pointer lock.
    xdotool key Escape
    events '*zwp_locked_pointer_v1[@#]*.destroy()'
    frames 4
    xdotool key Escape
    events '*zwp_locked_pointer_v1[@#]*.locked()'
    frames 2
    xdotool key 1
    cat >/dev/null
}

start_server() {
    local offset=$1 ready before served stamp
    local -a clock=() faketime=(/usr/lib/*/faketime/libfaketime.so.1)
    if (( offset != 0 )); then
        [[ -f ${faketime[0]} ]] || { echo 'Missing libfaketime' >&2; exit 1; }
        clock=(env LD_PRELOAD="${faketime[0]}" FAKETIME="${offset}s" FAKETIME_DONT_FAKE_MONOTONIC=1)
    fi
    mkfifo "$runtime/$mode.events"
    exec 3<>"$runtime/$mode.events"
    "${clock[@]}" "$server_bin" --mode last-call --map knock-pass --tick-hz 60 \
        --bind "127.0.0.1:$port" --http-bind "127.0.0.1:$port" \
        --room-ports "$((port+1))-$((port+2))" --max-ticks 14400 \
        > >(tee "$runtime/$mode-server.log" | grep --line-buffered -E '^Listening on | humans=1 ' >&3) 2>&1 &
    server=$!
    if ! read -r -t 15 ready <&3 || [[ $ready != *'map=KNOCK PASS mode=LAST CALL'* ]]; then
        echo 'Packaged server did not start Knock Pass' >&2
        exit 1
    fi
    # Check the packaged lobby's own HTTP clock. A loader that ignores
    # LD_PRELOAD would otherwise silently turn both skew cases into controls.
    before=$EPOCHSECONDS
    served=$(curl -fsS --noproxy '*' --max-time 5 -o /dev/null -w '%header{date}' \
        "http://127.0.0.1:$port/api/v1/servers")
    stamp=$(date -u -d "$served" +%s)
    if [[ -z $served ]] || (( stamp < before + offset - 1 || stamp > EPOCHSECONDS + offset + 1 )); then
        echo "$mode expected a ${offset}s lobby clock shift, got ${served:-no Date header}" >&2
        exit 1
    fi
    echo "Verified $mode lobby clock shift of ${offset}s"
}

# Run the deterministic terrain capture before the interactive Wayland sessions.
# It is cheaper and has a narrower failure surface, so a broken shipped input or
# renderer fails this job before we spend time on the desktop playthroughs.
shots=$(mktemp -d /tmp/ramshoot-frames.XXXXXXXX)
capture_sequence() {
    local sequence=$1 limit=$2 step
    shift 2
    timeout "$limit" "$bundle/ramshoot-client" --headless --null-audio \
        --capture-hero "/tmp/$sequence:${shots##*/}" >"$runtime/$sequence.log" 2>&1
    grep -Fxq "$# frames submitted" "$runtime/$sequence.log"
    for step in "$@"; do
        test -s "$shots/$step-1280x720@100.png"
    done
}
capture_sequence blocks 90s \
    01-pick 02-swing 03-chip 04-carry 05-blocked 06-preview 07-patch \
    08-first-chip 09-second-chip 10-reopened
echo 'Passed chip, carry, blocked placement, preview, visible repair and three-hit break in the packaged client'

capture_sequence breach 150s \
    01-ready 02-toss 03-flight 04-stuck 05-spare 06-second 07-pair \
    08-clear 09-click 10-blast 11-breach
echo 'Passed two sticky throws, one right click, both blasts and a visible breach in the packaged client'

# Both players send input and receive authoritative snapshots. Run with fog
# enabled so a direct kill really does remove the victim from replication.
capture_sequence bodies 120s \
    01-ready 02-hit 03-buckle 04-fall 05-contact 06-settle 07-rest \
    08-scope 09-release 10-impact 11-limp 12-still 13-held 14-soften 15-fade 16-clear \
    17-grenade 18-lift 19-return
echo 'Passed hit, collapse, ground contact, scoped kill, two seconds at rest, fade and nearby grenade in the packaged client'

capture_sequence collapse 180s \
    01-standing 02-last-strip 03-descending 04-breakup 05-lean 06-sweep 07-contact 08-stump 09-sheltered 10-wounded
echo 'Passed the four-cut Knock Pass pine, sweeping trunk, surviving stump and visible impact damage'

capture_sequence lamp 120s \
    lamp-60-standing lamp-60-cut lamp-60-falling lamp-60-clear \
    lamp-120-standing lamp-120-cut lamp-120-falling lamp-120-clear
echo 'Passed the cliff-side lamp drop as seen by a second player at 60 and 120 Hz'

capture_sequence shed 180s \
    shed-60-standing shed-60-part shed-60-whole shed-60-falling shed-60-landing shed-60-clear \
    shed-120-standing shed-120-part shed-120-whole shed-120-falling shed-120-landing shed-120-clear
echo 'Passed two players dismantling a Knock Pass shed, all 481 roof cells and the witness view at 60 and 120 Hz'

capture_sequence rescue 120s 01-downed 02-draw 03-cover 04-return-fire 05-release
echo 'Passed downing, draw, return fire and release through the eyes of the casualty'

port=$((31000 + $$ % 10000))
modes=(practice)
if [[ -x "$server_bin" ]]; then
    modes=(online server-ahead server-behind practice)
fi
for mode in "${modes[@]}"; do
    export XDG_CONFIG_HOME="$runtime/$mode"
    log="$runtime/$mode.log"
    start_desktop
    case "$mode" in
        online) start_server 0 ;;
        server-ahead) start_server +120 ;;
        server-behind) start_server -120 ;;
    esac
    WAYLAND_DEBUG=client timeout 120s "$bundle/ramshoot-client" \
        --lobby "http://127.0.0.1:$port" --frames 120 --profile-frames --null-audio \
        2>&1 | tee "$log" | play "$mode"
    stop_child "$weston" weston
    weston=
    awk '
        /zwp_locked_pointer_v1[@#][0-9]+\.locked\(/ { captured = 1 }
        captured && /wl_keyboard[@#][0-9]+\.key\(.*, 17, 1\)/ { moved = 1 }
        captured && /wl_pointer[@#][0-9]+\.button\(.*, 272, 1\)/ { fired = 1 }
        END { if (!moved || !fired) { print "Missing W or fire input after capture" > "/dev/stderr"; exit 1 } }
    ' "$log"
    grep -Fxq '120 frames submitted' "$log"
    # This counter only advances when we poll captured input and then submit.
    grep -E '^profile_frames poll_frames=.* late_pointer_frames=[1-9][0-9]+ ' "$log"
    grep -E '^profile_frames pause_pointer_frames=[1-9][0-9]* pick_swing_frames=[1-9][0-9]*$' "$log"
    grep -E '^profile_frames live_acked_frames=[1-9][0-9]* shot_receipts=[1-9][0-9]*$' "$log"
    if [[ -n $server ]]; then
        # The primary uses a separate ticket route. A submitted frame can
        # still show the local HUD while waiting for the first snapshot.
        XDG_CONFIG_HOME="$runtime/$mode-direct" timeout 45s "$bundle/ramshoot-client" \
            --connect "http://127.0.0.1:$port" --headless --null-audio --profile-frames --frames 30 \
            >"$runtime/$mode-direct.log" 2>&1
        grep -Fxq '30 frames submitted' "$runtime/$mode-direct.log"
        grep -E '^profile_frames live_acked_frames=[1-9][0-9]* shot_receipts=' "$runtime/$mode-direct.log"
        echo "Passed $mode direct join in the packaged client"
        stop_child "$server" ramshoot-server
        server=
        exec 3>&-
        port=$((port + 3))
    fi
    echo "Passed $mode with captured input in the packaged client"
done
