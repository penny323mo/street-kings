#!/bin/sh
# Verifies the project volume before any write. Exit 1 on mismatch.
want=360D7A4A-C608-4682-83A6-F846453A166D
got=$(diskutil info /Volumes/Ext 2>/dev/null | awk -F': *' '/Volume UUID/{print $2}')
[ "$got" = "$want" ] || { echo "FAIL volume UUID '$got'"; exit 1; }
[ -w /Volumes/Ext/GameProjects/StreetKings ] || { echo "FAIL not writable"; exit 1; }
echo "PASS storage"
