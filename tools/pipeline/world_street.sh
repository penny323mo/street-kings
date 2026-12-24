#!/bin/bash
# The free-roam street from start to end: geometry, then without what nobody who walks there can see. PY: a python with numpy and Pillow
cd "$(dirname "$0")/../.." || exit 2; export GODOT="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"; T="$(mktemp -d "${TMPDIR:-/tmp}/street.XXXXXX")"; PY="${PY:-python3}"; set -e
(cd tools/pipeline && "$PY" -W ignore world_street.py raw); mkfifo "$T/pipe"
(cd tools/pipeline && "$PY" -W ignore world_street.py cull "$T/pipe") & P=$!
timeout "${CULL_TIME:-420}" "$GODOT" --path game --rendering-method gl_compatibility --resolution 64x64 -s ../tools/pipeline/world_cull.gd -- tapseac "$T/pipe" 2>&1 | grep -E "^cull|ERROR|Parse" || true
( sleep 20; kill $P 2>/dev/null ) & W=$!          # Godot has gone: a reader that still waits would wait for ever
wait $P; R=$?; kill $W 2>/dev/null; [ $R = 0 ] || { echo "the culling failed, the street is as raw as it was"; exit 1; }
rm -f "$T/pipe"; rmdir "$T"
