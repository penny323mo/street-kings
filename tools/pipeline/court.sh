#!/bin/bash
# Build courts from start to end: geometry, then without what no camera can see. court.sh [macau harbor rooftop]; PY: a python with numpy and Pillow
cd "$(dirname "$0")/../.." || exit 2; G="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"; T="${TMPDIR:-/tmp}"; set -e
for c in "${@:-macau}"; do
  (cd tools/pipeline && "${PY:-python3}" -W ignore env.py "$c"); "$G" --path game --rendering-method gl_compatibility --resolution 64x64 -s ../tools/pipeline/cull.gd -- "$c" "$T/cull_$c.bin" 2>&1 | grep -E "^cull|ERROR|Parse" || true
  (cd tools/pipeline && "${PY:-python3}" -W ignore env.py cull "$c" "$T/cull_$c.bin"); rm -f "$T/cull_$c.bin"
  [ "$c" != coloane ] || (cd tools/pipeline && "${PY:-python3}" -W ignore stg.py crowd "../../game/assets/env/$c.stg")          # the older courts keep their people as they are until somebody decides otherwise
done
