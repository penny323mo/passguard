#!/bin/zsh
/Volumes/Ext/GameProjects/PassGuard/tools/blender/Blender.app/Contents/MacOS/Blender -b --factory-startup --python ${0:a:h}/../tests/check_anim.py 2>&1 | grep -E "PASS|FAIL|INFO|Error|line"
