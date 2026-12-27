#!/bin/zsh
# godot.sh <args...> : the only way tests and tools start Godot. It never touches the speakers. GODOT names another binary (CI).
exec ${GODOT:-/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot} --audio-driver Dummy "$@"
