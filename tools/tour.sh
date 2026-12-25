#!/bin/zsh
# tour.sh <outdir> <stage> <plan> [speed] [every] [menus] : automatic play with screenshots at phone size
G=/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot; R=${0:a:h}/..; mkdir -p $1; rm -f $1/*.png(N)
$R/tools/limit.sh 110 $G --path $R/game -- --phone=1 --tour=$2 --plan=$3 --shots=${1:a} --speed=${4:-3} --every=${5:-8} --menus=${6:-1} 2>&1 | grep -E "ERROR|TIME LIMIT" -A5 | head -30
