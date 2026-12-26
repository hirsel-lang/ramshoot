#!/usr/bin/env bash
# Drive the shipped Wayland client with a real seat. Weston's headless backend
# has no mouse, so it can submit frames indefinitely without ever capturing it.
set -euo pipefail

if [[ $# == 1 ]]; then
    exec xvfb-run -a -s '-screen 0 1280x720x24 -nolisten tcp' bash "$0" --xvfb "$1"
fi
[[ $# == 2 && $1 == --xvfb ]] || { echo "Usage: $0 BUNDLE_DIR" >&2; exit 2; }
bundle=$(cd -- "$2" && pwd -P)
runtime=$(mktemp -d "${RUNNER_TEMP:-/tmp}/ramshoot-desktop.XXXXXX")
export HOME=$runtime XDG_CONFIG_HOME=$runtime/config XDG_RUNTIME_DIR=$runtime WAYLAND_DISPLAY=ramshoot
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
            tail -n 40 "$log" | cut -c1-240 >&2
        done
    fi
    rm -rf -- "$runtime"
}
trap cleanup EXIT

# Make the Linux CI job independent of a physical GPU.
lvp=(/usr/share/vulkan/icd.d/lvp*.json)
export VK_DRIVER_FILES=${lvp[0]}
[[ -f $VK_DRIVER_FILES ]] || { echo 'Missing Mesa lavapipe Vulkan driver' >&2; exit 1; }

weston --no-config --backend=x11-backend.so --renderer=pixman --shell=kiosk-shell.so \
    --width=1280 --height=720 --idle-time=0 --socket="$WAYLAND_DISPLAY" >"$runtime/weston.log" 2>&1 &
weston=$!
window=$(timeout 10s xdotool search --sync --onlyvisible --class '[Ww]eston')
xdotool windowfocus "$window" mousemove --window "$window" 730 260

# Advance on actual Wayland frame submissions. Keep mouse down and up in
# separate frames, including on slow software renderers.
frames() {
    local left=$1 line
    while IFS= read -r line; do
        if [[ $line == *'wl_surface@'*'.attach(wl_buffer@'* ]]; then
            left=$((left - 1))
            if (( left == 0 )); then return; fi
        fi
    done
    echo "Client exited while waiting for $left more frames" >&2
    return 1
}
click() {
    echo "Click $1"
    xdotool mousemove --window "$window" "$2" "$3"
    frames 2
    xdotool mousedown 1
    frames 2
    xdotool mouseup 1
}
play() {
    frames 5
    click Continue 420 525
    frames 5
    if [[ $1 == online ]]; then
        click 'Quick Play' 195 316
        # The server reports the join once per second. Wait for that event,
        # then let the client draw the spawn picker before clicking Deploy.
        if ! read -r -t 25 joined <&3 || [[ $joined != *' humans=1 '* ]]; then
            echo 'Server did not confirm a player joined' >&2
            return 1
        fi
        frames 5
        click Deploy 270 533
    else
        click 'Knock Pass' 380 392
        frames 5
        click 'Start practice' 757 492
    fi
    # Exercise a non-empty input queue while the player has control.
    frames 6
    xdotool keydown w mousemove_relative 24 6 mousedown 1
    frames 4
    xdotool mouseup 1 keyup w
    cat >/dev/null
}

port=$((31000 + $$ % 10000))
if [[ -x "$bundle/ramshoot-server" ]]; then
    mkfifo "$runtime/events"
    exec 3<>"$runtime/events"
    "$bundle/ramshoot-server" --mode last-call --map knock-pass --tick-hz 60 \
        --bind "127.0.0.1:$port" --http-bind "127.0.0.1:$port" \
        --room-ports "$((port+1))-$((port+2))" --max-ticks 14400 \
        > >(tee "$runtime/server.log" | grep --line-buffered -E '^Listening on | humans=1 ' >&3) 2>&1 &
    server=$!
    if ! read -r -t 15 ready <&3 || [[ $ready != *'map=KNOCK PASS mode=LAST CALL'* ]]; then
        echo 'Packaged server did not start Knock Pass' >&2
        exit 1
    fi
    modes=(online practice)
else
    modes=(practice)
fi

for mode in "${modes[@]}"; do
    export XDG_CONFIG_HOME="$runtime/$mode"
    log="$runtime/$mode.log"
    WAYLAND_DEBUG=client timeout 120s "$bundle/ramshoot-client" \
        --lobby "http://127.0.0.1:$port" --frames 90 --profile-frames --null-audio \
        2>&1 | tee "$log" | play "$mode"
    grep -Eq 'zwp_locked_pointer_v1@[0-9]+\.locked\(' "$log"
    grep -Eq 'zwp_relative_pointer_v1@[0-9]+\.relative_motion\(' "$log"
    grep -Fxq '90 frames submitted' "$log"
    # This counter only advances when we poll captured input and then submit.
    grep -E '^profile_frames poll_frames=.* late_pointer_frames=[1-9][0-9]+ ' "$log"
    echo "Passed $mode with captured input in the packaged client"
done
