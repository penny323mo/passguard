#!/bin/zsh
# tune.sh [seeds] [stage...] : balance table of the stages, side by side
G=/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot; R=${0:a:h}/..; n=${1:-5}; shift; L=(${@:-A01 A02 A03 A04 A05 A06 B01 B02 B03 B04 B05 B06}); T=$(mktemp -d)
for x in $=L; do (nice $G --headless --path $R/game --script ${R:a}/tests/tune.gd -- $x $n 2>&1 | grep -E "^[AB]0|ERROR" > $T/$x) & done; wait; cat $T/*
