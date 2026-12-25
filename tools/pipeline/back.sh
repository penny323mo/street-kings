#!/bin/bash
# Builds only the fourth side (back.py) of a court whose file stays as it is otherwise. back.sh harbor; PY: a python with numpy and Pillow
cd "$(dirname "$0")/../.." || exit 2; G="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"; T="$(mktemp -d "${TMPDIR:-/tmp}/back.XXXXXX")"; P="${PY:-python3}"; c="$1"; f="game/assets/env/$c.stg"; cp "$f" "$T/first" || exit 1
(cd tools/pipeline && "$P" -W ignore back.py raw "$c" "$T/old.stg") && "$G" --path game --rendering-method gl_compatibility --resolution 64x64 -s ../tools/pipeline/cull.gd -- "$c" "$T/pics" 2>&1 | grep -E "^cull|ERROR|Parse"
(cd tools/pipeline && "$P" -W ignore env.py cull "$c" "$T/pics" && "$P" -W ignore back.py join "$c" "$T/old.stg") || { cp "$T/first" "$f"; echo "failed, $c is as it was"; rm -f "$T"/*; rmdir "$T"; exit 1; }
rm -f "$T"/*; rmdir "$T"
