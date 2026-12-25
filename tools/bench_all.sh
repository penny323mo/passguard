#!/bin/zsh
# bench_all.sh <outdir> : unit-count matrix, renderer comparison, GPU headroom (x3 views), then the 20-minute P02 endurance run
cd ${0:a:h}/..; B=$1; mkdir -p $B
{ date; sw_vers; sysctl -n machdep.cpu.brand_string hw.memsize vm.loadavg; echo "game sources sha256:"; find game -type f \( -name '*.gd' -o -name '*.gdshader' -o -name '*.json' \) | sort | xargs shasum -a 256 | shasum -a 256; echo "other busy processes:"; ps -Aro %cpu,comm | head -8 | awk '{n=split($0,p,"/"); print $1, p[n]}'; } > $B/host-before.txt
tools/bench.sh $B 28 r3:30:1 r3:60:1 r3:120:1 r3:160:1 r3:200:1 r1:160:1 r1:200:1 r3:160:1:3 r1:160:1:3; echo MATRIX_DONE
tools/endurance.sh $B/endurance 1215
