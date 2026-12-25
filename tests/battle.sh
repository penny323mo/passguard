#!/bin/zsh
# Rules of the real game. The exit code is not zero when anything fails or the script breaks.
G=${GODOT:-/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot}; R=${0:a:h}/..
o=$($G --headless --path $R/game --script ${R:a}/tests/battle_tests.gd 2>&1); print -r -- "$o" | grep -vE "^(Godot|$)"; print -r -- "$o" | grep -q "FAILED 0$" && ! print -r -- "$o" | grep -q "SCRIPT ERROR"
