#!/bin/zsh
# endurance.sh <outdir> [secs] : 160 units, unthrottled, with a thermal log every 30 s
cd ${0:a:h}/..; B=$1; t=${2:-1200}; mkdir -p $B
( while true; do echo "$(date +%T) $(pmset -g therm 2>&1 | tr '\n' ' ') load $(sysctl -n vm.loadavg) rss_kb $(ps -axo rss,command | grep 'mode=bench' | grep -v grep | head -1 | awk '{print $1}')"; sleep 30; done > $B/thermal.txt ) & W=$!
tools/bench.sh $B $t r3:160:1; kill $W; echo ENDURANCE_DONE
