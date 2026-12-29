#!/bin/bash
# Play-throughs at simulated speed (--fixed-fps: same results as real time, ~15 s a level), several at once,
# each with its own user folder. Run from the game folder: bash dev/fast_levels.sh w9_01 w9_02 …
OUT="${TMPDIR:-/tmp}/wiwiwi_fast"; mkdir -p "$OUT"
one() { t=$1; mkdir -p "$OUT/ud_$t"
  APPDATA="$(cygpath -w "$OUT/ud_$t")" timeout 280 C:/Godot/Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://dev/m1_levels_test.gd -- $t > "$OUT/$t.log" 2>&1
  code=$?; { echo "== $t (exit $code)"; grep -a -E "^FAIL|^RESULT|SCRIPT ERROR|DBG" "$OUT/$t.log" | head -${LINES_MAX:-8}; } ; }
export -f one; export OUT LINES_MAX
# (each copy of the game wants ~1 GB: only as many at once as fit in the free memory, 1 to 4)
FREE=$(powershell -NoProfile -Command "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1MB)" | tr -d '\r')
JOBS=$(( FREE - 1 )); [ "$JOBS" -lt 1 ] && JOBS=1; [ "$JOBS" -gt 4 ] && JOBS=4
printf '%s\n' "$@" | xargs -P $JOBS -I{} bash -c 'one {}'
