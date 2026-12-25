#!/bin/zsh
G=/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot; R=${0:a:h}/..; $G --headless --path $R/game --script $R/tests/run_tests.gd 2>&1 | grep -vE "^(Godot|$)"
