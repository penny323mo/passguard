#!/bin/zsh
# install.sh <workdir> : rebuild every soldier, make the middle level of detail, reorder the meshes and put all of it into the game
set -e; D=${0:a:h}; R=$D/../..; W=${1:?workdir}; BA=$R/../tools/blender/Blender.app/Contents
for u in light axe archer guard giant general lancer; do $D/try.sh $W $u; done
for u in light axe archer guard giant general lancer; do cp $W/out/${u}_{albedo,orm,normal}.png $W/out/${u}_anim.{bin,json} $W/out/${u}_lod{0,1,2}.mesh.bin $R/game/assets/units/; done
nice $BA/MacOS/Blender -b --factory-startup --python $D/midlod.py -- ${R:a}/game/assets/units > $W/midlod.txt 2>&1
nice $BA/Resources/*/python/bin/python3.* $D/reorder.py $R/game/assets/units/*.mesh.bin | tail -1
