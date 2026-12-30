#!/bin/zsh
# fxpack.sh <boom frames dir> <fxart sheet.png> : game/assets/fx_sheet.png, 2048 x 2560
# then: firegrade.py <frames dir> game/assets/fx_sheet.png gives explosion and dust their colours
# rows from the top: explosion 8x4 of 256, dust 8x2 of 256 (fluidart.py), flame 8x4 of 128, stills 8x2 of 256 (fxart.py)
R=${0:a:h}/../..; T="format=rgba,tile"
ffmpeg -v error -y -pattern_type glob -i "$1/boom_*.png" -pattern_type glob -i "$1/dust_*.png" -i $2 -filter_complex \
 "[0]format=rgba,tile=8x4:color=black@0[a];[1]format=rgba,tile=8x2:color=black@0[b];[2]format=rgba,split[p][q];[p]crop=1024:512:1024:0,pad=2048:512:0:0:black@0[c];[q]crop=2048:512:0:1024[d];[a][b][c][d]vstack=4" -frames:v 1 -update 1 $R/game/assets/fx_sheet.png
