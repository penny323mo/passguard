#!/bin/zsh
# shot.sh <out-prefix> <times> [extra args]  : one low-priority windowed run that saves PNG frames
G=/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot; P=${0:a:h}/../game; o=$1; t=$2; shift 2
nice -n 5 $G --fixed-fps 60 --disable-vsync --quit-after 6000 --path $P --resolution ${RES:-603x1311} -- --shots=$t --out=$o --secs=$(( ${t##*,} + 0.3 )) $@ 2>&1 | grep -vE "^(Godot|Metal|Vulkan|$)" | head -30
