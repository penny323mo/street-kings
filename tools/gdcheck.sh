#!/bin/sh
# Compile every GDScript under game/ and tests/. Exit 1 on any error. (--import does not report script errors.)
cd "$(dirname "$0")/.." || exit 2
G="${GODOT:-$PWD/../tools/godot/Godot.app/Contents/MacOS/Godot}"
[ -x "$G" ] || { echo "Godot not found: $G"; exit 2; }
[ -n "$("$G" --version 2>/dev/null)" ] || { echo "gdcheck FAIL: Godot does not start, so nothing was checked"; exit 2; }          # silence must not look like success
"$G" --headless --path game --import >/dev/null 2>&1
# one Godot reads them all (CR-080); before, there was one for each, ten minutes in the queue of the gate. Three planted mistakes are read along with them: when they are not found, nothing else would be either
tmp=$(mktemp -d) || exit 2; trap 'rm -rf "$tmp"' EXIT; list="$tmp/list"; log="$tmp/log"; mkdir "$tmp/planted"
printf 'extends Node\nfunc a() -> void:\n\tif true\n\t\tpass\n' >"$tmp/planted/1.gd"; printf 'extends Node\nfunc a() -> int:\n\tvar x: int = "one"\n\treturn x\n' >"$tmp/planted/2.gd"; printf 'extends Node\nfunc a() -> void: not_there(3)\n' >"$tmp/planted/3.gd"
find "$PWD/game" "$PWD/tests" -name '*.gd' -not -path '*/.godot/*' | sed "s|^$PWD/game/|res://|" | sort >"$list"; ls "$tmp"/planted/*.gd >>"$list"
"$G" --headless --path game -s ../tools/gdcheck.gd -- "$list" >"$log" 2>&1
[ "$(grep -c "^gdcheck: cannot be used: $tmp/planted/" "$log")" = 3 ] && grep -q "^gdcheck: $(grep -c . "$list") scripts read, " "$log" || { tail -5 "$log"; echo "gdcheck FAIL: it does not find planted mistakes, or did not read every script"; exit 1; }
out=$(awk -v t="$tmp/planted/" '/Parse Error|Compile Error|SCRIPT ERROR/ {e = $0; if ((getline n) > 0 && index(n, t) == 0) print e "\n" n; next} /^gdcheck: cannot/ && index($0, t) == 0' "$log" | sort -u)
d=$(python3 tools/dangling.py --self-test && find game tests -name '*.gd' -not -path '*/.godot/*' -print0 | xargs -0 python3 tools/dangling.py) || { echo "$d"; echo "gdcheck FAIL"; exit 1; }          # an else that hangs on the wrong if compiles without a word
g=$(python3 tools/glyphs.py --self-test && python3 tools/glyphs.py) || { echo "$g"; echo "gdcheck FAIL"; exit 1; }          # alpha.26 and 27 went online with a character no font has
[ -z "$out" ] && { echo "gdcheck PASS"; exit 0; }
echo "$out"; echo "gdcheck FAIL"; exit 1
