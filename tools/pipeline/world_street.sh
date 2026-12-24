#!/bin/bash
# The free-roam street from start to end: geometry, then without what nobody who walks there can see. PY: a python with numpy and Pillow
cd "$(dirname "$0")/../.." || exit 2; export GODOT="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"; T="$(mktemp -d "${TMPDIR:-/tmp}/street.XXXXXX")"; PY="${PY:-python3}"; set -e
(cd tools/pipeline && "$PY" -W ignore world_street.py raw); mkfifo "$T/pipe"
(cd tools/pipeline && "$PY" -W ignore world_street.py cull "$T/pipe") & P=$!
"$GODOT" --path game --rendering-method gl_compatibility --resolution 64x64 -s ../tools/pipeline/world_cull.gd -- tapseac "$T/pipe" 2>&1 | grep -E "^cull|ERROR|Parse" || true
wait $P; rm -f "$T/pipe"; rmdir "$T"
