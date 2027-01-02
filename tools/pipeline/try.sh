#!/bin/zsh
# try.sh <workdir> unit...  : build units one after another at low priority and print the key log lines. Never in parallel: five at once took the Mac down.
S=$1; shift; mkdir -p $S/out; D=${0:a:h}; e=0
for u in $@; do f=units.py; [[ $u == lancer ]] && f=horse.py
 nice -n 10 $D/../blender.sh -b --factory-startup --python $D/$f -- $u $S/out $S/sh_$u.png > $S/log_$u.txt 2>&1 || { e=1; echo "== $u FAILED" }
 echo "== $u"; grep -E "BUILT|parts|unweighted|Error|line [0-9]+|cpu bake" $S/log_$u.txt | tail -6; done; exit $e
