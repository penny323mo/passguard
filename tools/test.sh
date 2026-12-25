#!/bin/zsh
# Rule and save tests. GODOT may point to another binary (CI). The exit code is the number of failures (0 = pass).
set -o pipefail; G=${GODOT:-/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot}; R=${0:a:h}/..
o=$($G --headless --path $R/game --script ${R:a}/tests/run_tests.gd 2>&1); print -r -- "$o" | grep -vE "^(Godot|$)"; print -r -- "$o" | grep -q "FAILED 0$"
