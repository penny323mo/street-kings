#!/bin/sh
# Compile every GDScript under game/ and tests/. Exit 1 on any error. (--import does not report script errors.)
cd "$(dirname "$0")/.." || exit 2
G="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"
[ -x "$G" ] || { echo "Godot not found: $G"; exit 2; }
[ -n "$("$G" --version 2>/dev/null)" ] || { echo "gdcheck FAIL: Godot does not start, so nothing was checked"; exit 2; }          # silence must not look like success
"$G" --headless --path game --import >/dev/null 2>&1
out=$(find game tests -name '*.gd' -not -path '*/.godot/*' | sed -e 's|^game/|res://|' -e 's|^tests/|../tests/|' | xargs -P 4 -I{} "$G" --headless --path game --check-only -s {} 2>&1 | grep -A1 -E 'Parse Error|Compile Error' | grep -vE '^--$|depended scripts' | sort -u)
d=$(python3 tools/dangling.py --self-test && find game tests -name '*.gd' -not -path '*/.godot/*' -print0 | xargs -0 python3 tools/dangling.py) || { echo "$d"; echo "gdcheck FAIL"; exit 1; }          # an else that hangs on the wrong if compiles without a word
[ -z "$out" ] && { echo "gdcheck PASS"; exit 0; }
echo "$out"; echo "gdcheck FAIL"; exit 1
