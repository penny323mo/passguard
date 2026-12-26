#!/bin/zsh
# Unit meshes in the web renderer. Needs a screen, so it is not part of battle.sh. Run before every release.
R=${0:a:h}/..; $R/tools/limit.sh 200 ${GODOT:-$R/../tools/godot/Godot.app/Contents/MacOS/Godot} --path $R/game --rendering-method gl_compatibility --script ${R:a}/tests/skin_web.gd 2>&1 | grep -E "FAIL|SKIN|SCRIPT ERROR"
