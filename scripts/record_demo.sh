#!/bin/bash
# Records the demo shot list: one take per scene, including the exact light and
# dark states used by the v1.1 launch film.
#
# Each take runs `TokenScope --demo <scene>`, which prints the exact rect it
# occupies, then screencapture crops to that rect. The app drives itself — see
# DemoMode.swift for why, and for the guarantee that every number on screen is
# fabricated rather than the operator's real work.
set -uo pipefail
cd "$(dirname "$0")/.."

OUT=${1:-build/demo}
BIN=.build/release/TokenScope
LANGUAGE=${TS_LANGUAGE:-en}
mkdir -p "$OUT"

take() {
    local scene=$1 appearance=${2:-dark} pad=${3:-56}
    local warp=${5:-0}
    local name="$scene"
    [ "$appearance" = light ] && name="$scene-light"
    local log="/tmp/take_$name.log"
    local mov="$OUT/$name.mov"

    pkill -x TokenScope 2>/dev/null
    sleep 1
    rm -f "$mov" "$log"

    TS_LANGUAGE=$LANGUAGE TS_APPEARANCE=$appearance TS_DEMO_WARP=$warp \
        "$BIN" --demo "$scene" > "$log" 2>&1 &
    local pid=$!

    for _ in $(seq 1 200); do
        grep -q DEMO_READY "$log" 2>/dev/null && break
        sleep 0.05
    done
    if ! grep -q DEMO_READY "$log" 2>/dev/null; then
        echo "  ✗ $name — never became ready"; head -3 "$log"; kill $pid 2>/dev/null; return 1
    fi

    local rect
    rect=$(grep -E "DEMO_RECT|MENUBAR_RECT" "$log" | head -1 | awk '{print $2","$3","$4","$5}')
    if [ -z "$rect" ] || [[ "$rect" == *unavailable* ]]; then
        echo "  ✗ $name — no rect reported"; kill $pid 2>/dev/null; return 1
    fi
    local r
    r=$(echo "$rect" | awk -F, -v p="$pad" '{print $1-p","$2-p","$3+2*p","$4+2*p}')

    screencapture -v -R"$r" -x "$mov" > /dev/null 2>&1 &
    local rec=$!

    # Stop when the app says it is done — NOT on a fixed sleep. The scene exits at
    # its runtime, which tears down the opaque backdrop; any recording that outlasts
    # it captures the operator's real desktop in the tail. Poll fast and cut early.
    local limit=${4:-50}
    local waited=0
    while [ "$waited" -lt "$((limit*10))" ]; do
        grep -q DEMO_END "$log" 2>/dev/null && break
        kill -0 $pid 2>/dev/null || break
        sleep 0.1
        waited=$((waited+1))
    done
    kill -INT $rec 2>/dev/null; wait $rec 2>/dev/null
    kill $pid 2>/dev/null

    if [ -s "$mov" ]; then
        local dur size
        dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$mov" 2>/dev/null | cut -d. -f1)
        size=$(ls -lh "$mov" | awk '{print $5}')
        echo "  ✓ $name  ${dur}s  $size  rect=$r"
    else
        echo "  ✗ $name — empty file"
        return 1
    fi
}

echo "recording shot list ($LANGUAGE) -> $OUT"
if [ "${TS_RECORD_SET:-all}" = "promo" ]; then
    # The launch film deliberately alternates semantic light and dark states.
    take monitor  light 20 24 0
    take monitor  dark  20 24 12
    take squad    dark  20 22 18
    take stats    dark  20 30 23
    take history  light 20 32 29
else
    # pad 0: the item's rect is exact, and any margin catches the neighbouring
    # app's icon — which is precisely the operator's screen we must not ship.
    take menubar  dark 0  14
    take intro    dark 20 14
    take monitor  dark 20 24
    take density  dark 20 24
    take squad    dark 20 22
    take stats    dark 20 30
    take history  dark 20 32
    take macro    dark 0  22
    take tour     dark 20 50
    take intro    light 20 14
    take monitor  light 20 24
    take squad    light 20 22
    take stats    light 20 30
    take history  light 20 32
fi

echo
echo "shot list:"
ls -lh "$OUT"/*.mov 2>/dev/null | awk '{print "  ", $9, $5}'
