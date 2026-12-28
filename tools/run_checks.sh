#!/usr/bin/env bash
# Run every headless regression. Set GODOT to a Godot 4.4.1 executable.
# Godot can exit with 0 after a script error, so the output is searched as well.
set -u
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
"$godot" --headless --path . --import >/dev/null 2>&1
failed=0
for name in saves runs gear drops scavenge settlements factions contracts cases guide controls settings kit menus boss start hud truck records daily board motion fieldwork environment water first_person near valley vista lighting weather fire brigade relay irrigation reservoir flood fleet helm wreck performance; do
	echo "== $name"
	output="$("$godot" --headless --path . --script "res://tools/check_$name.gd" 2>&1)"
	code=$?
	echo "$output"
	if [ "$code" -ne 0 ] || grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script' <<<"$output"; then
		echo "FAILED: $name"
		failed=1
	fi
done
exit "$failed"
