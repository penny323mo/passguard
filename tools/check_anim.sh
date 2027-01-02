#!/bin/zsh
${0:a:h}/blender.sh -b --factory-startup --python ${0:a:h}/../tests/check_anim.py 2>&1 | grep -E "PASS|FAIL|INFO|Error|line"
