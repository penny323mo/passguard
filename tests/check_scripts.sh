#!/bin/zsh
# Loads every script once, so that a parse error in a view or menu file fails at once
G=${GODOT:-/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot}; R=${0:a:h}/..; cd $R; n=0; T=$(mktemp -d)
for f in game/**/*.gd; do ( $G --headless --path game --check-only --script res://${f#game/} 2>&1 | grep -E "Parse Error|SCRIPT ERROR|at: GDScript" | grep -A1 "Parse Error" | sed "s#^#$f: #" > $T/${f//\//_} ) & (( ++n % 6 == 0 )) && wait; done; wait
cat $T/* | sort -u; [[ -z $(cat $T/*) ]] && echo "PASS scripts $n" || { echo "FAIL scripts"; exit 1 }
