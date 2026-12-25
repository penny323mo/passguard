#!/bin/zsh
# bench.sh <outdir> <secs> <crowd:count:lod>...  : sequential windowed runs, iPhone 17 Pro class pixel count (1206x2622), vsync off
G=/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot; P=${0:a:h}/../game; mkdir -p $1; o=${1:a}; t=$2; shift 2; mkdir -p $o
for c in $@; do a=(${(s/:/)c}); $G --quit-after $(( t * 130 )) --path $P --resolution 603x1311 -- --mode=bench --crowd=$a[1] --count=$a[2] --lod=$a[3] --load=${a[4]:-1} --scale=${a[5]:-1.0} --secs=$t --out=$o/$a[1]_$a[2]_lod$a[3]_x${a[4]:-1}_s${a[5]:-1.0}.json 2>&1 | grep -E "BENCH|ERROR|Error|viewport"; done
