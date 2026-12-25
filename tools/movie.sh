#!/bin/zsh
# movie.sh <out.mp4> <secs> [args]  : offline capture at a fixed 60 fps, so playback speed is true even if capture is slower
G=/Volumes/Ext/GameProjects/PassGuard/tools/godot/Godot.app/Contents/MacOS/Godot; P=${0:a:h}/../game; o=${1:a}; s=$2; shift 2; t=${o:r}.avi
nice -n 5 $G --quit-after $(( s * 60 + 120 )) --path $P --resolution 720x1566 --fixed-fps 60 --write-movie $t -- --mode=demo --secs=$s --scale=1.5 $@ 2>&1 | grep -iE "error|script" | head; ffmpeg -v error -y -i $t -an -c:v h264_videotoolbox -b:v 12M -pix_fmt yuv420p $o && rm -f $t; ffprobe -v error -show_entries stream=width,height,r_frame_rate,duration -of csv=p=0 $o
