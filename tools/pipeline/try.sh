#!/bin/zsh
# try.sh <workdir> unit...  : build units in parallel at low priority and print the key log lines
S=$1; shift; mkdir -p $S/out; BL=/Volumes/Ext/GameProjects/PassGuard/tools/blender/Blender.app/Contents/MacOS/Blender; D=${0:a:h}
for u in $@; do f=units.py; [[ $u == lancer ]] && f=horse.py
 (nice -n 10 $BL -b --factory-startup --python $D/$f -- $u $S/out $S/sh_$u.png > $S/log_$u.txt 2>&1; echo "== $u"; grep -E "BUILT|parts|unweighted|Error|line [0-9]+|cpu bake" $S/log_$u.txt | tail -6) & done; wait
