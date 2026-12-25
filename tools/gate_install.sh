#!/bin/sh
# AMENDMENT-005: puts tools/godot_gate.py in front of the Godot of this project. usage: tools/gate_install.sh [--check | --remove]
# The app itself is moved to real/ beside it as it is: macOS stops a signed program that was renamed inside its app. At its old place stands a script that everybody already calls.
# --check: exit 1 when the gate is missing, is not the one of this commit, or Godot does not answer through it. --remove puts everything back.
cd "$(dirname "$0")/.." || exit 2
D="${SK_TOOLS:-/Volumes/Ext/GameProjects/StreetKings/tools/godot}"; M="Godot.app/Contents/MacOS"; V="$(awk '$1 == "godot" { print $2; exit }' toolchain.lock)"
want() { printf '#!/bin/sh\n# AMENDMENT-005, installed by tools/gate_install.sh. The program is in real/.\nexec /usr/bin/python3 -I "%s/godot_gate.py" "%s/real/%s/Godot" "%s/places" "$@"\n' "$D" "$D" "$M" "$D"; }
gate() { [ "$(head -c 2 "$D/$M/Godot" 2>/dev/null)" = '#!' ]; }
case "$1" in
--check) gate && [ "$(cat "$D/$M/Godot")" = "$(want)" ] && cmp -s tools/godot_gate.py "$D/godot_gate.py" || { echo "FAIL the gate is missing or old: tools/gate_install.sh"; exit 1; }
  got="$("$D/$M/Godot" --version 2>/dev/null)"; [ "$got" = "$V" ] || { echo "FAIL Godot does not answer through the gate: '$got', not '$V'"; exit 1; }; echo "PASS gate, Godot $got"; exit 0;;
--remove) gate && [ -x "$D/real/$M/Godot" ] && rm "$D/$M/Godot" && rmdir "$D/$M" "$D/Godot.app/Contents" "$D/Godot.app" && mv "$D/real/Godot.app" "$D/Godot.app" && rm "$D/real/_sc_" "$D/real/editor_data" && rmdir "$D/real"; echo "gate removed"; exit 0;;
esac
tools/storage_check.sh >/dev/null || exit 1
mkdir -p "$D/places" "$D/real"
if ! gate; then [ -x "$D/$M/Godot" ] && [ ! -e "$D/real/Godot.app" ] || { echo "FAIL no program found"; exit 1; }; mv "$D/Godot.app" "$D/real/Godot.app"; fi
[ -e "$D/real/_sc_" ] || : > "$D/real/_sc_"; [ -e "$D/real/editor_data" ] || ln -s ../editor_data "$D/real/editor_data"          # the settings and export templates stay where they are
cp tools/godot_gate.py "$D/godot_gate.py.new" && mv -f "$D/godot_gate.py.new" "$D/godot_gate.py"
mkdir -p "$D/$M"; want > "$D/$M/Godot.new" && chmod 755 "$D/$M/Godot.new" && mv -f "$D/$M/Godot.new" "$D/$M/Godot"
exec "$0" --check
