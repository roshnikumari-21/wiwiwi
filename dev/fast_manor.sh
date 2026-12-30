#!/bin/bash
# World 10's test (m18_manor_test.gd) in four parts side by side and a fifth after them, each with its own save folder.
cd "$(dirname "$0")/.."
G=${GODOT:-C:/Godot/Godot_v4.7.2-stable_win64_console.exe}
T=$(mktemp -d)
part() {
	local n=$1; shift; mkdir -p "$T/$n"
	APPDATA="$(cygpath -w "$T/$n")" timeout 170 "$G" --headless --fixed-fps 60 --path . --script res://dev/m18_manor_test.gd -- "$@" > "$T/$n.log" 2>&1
	echo "== $* (exit $?): $(grep -c -a '^ok' "$T/$n.log") ok"; grep -a -E "^FAIL|^      [a-z]|^RESULT|SCRIPT ERROR" "$T/$n.log"
}
part a looks pumpkins & part b spiders chandeliers mirrors & part c ghosts books & part d boards chase & wait
part e king
rm -rf "$T"
