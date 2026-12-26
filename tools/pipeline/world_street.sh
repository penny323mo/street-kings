#!/bin/bash
# The free-roam street from start to end: geometry, then without what nobody who walks there can see. PY: a python with numpy and Pillow
cd "$(dirname "$0")/../.." || exit 2; export GODOT="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"; T="$(mktemp -d "${TMPDIR:-/tmp}/street.XXXXXX")"; PY="${PY:-python3}"; trap 'rm -f "$T/pics" "$T/log"; rmdir "$T"' EXIT
(cd tools/pipeline && "$PY" -W ignore world_street.py raw) || exit 1
timeout "${CULL_TIME:-420}" "$GODOT" --path game --rendering-method gl_compatibility --resolution 64x64 -s ../tools/pipeline/world_cull.gd -- tapseac "$T/pics" > "$T/log" 2>&1; R=$?; grep -E "^cull|ERROR|Parse|at:" "$T/log"
[ $R = 0 ] && (cd tools/pipeline && "$PY" -W ignore world_street.py cull "$T/pics") || { echo "the culling failed (Godot: $R), the street is as raw as it was"; exit 1; }
timeout "${CULL_TIME:-420}" "$GODOT" --headless --path game -s ../tools/pipeline/world_cover.gd -- tapseac 2>&1 | grep "tiles" || { echo "the table of what covers him was not made: world_cover.gd"; exit 1; }          # what can stand between the lens and him
