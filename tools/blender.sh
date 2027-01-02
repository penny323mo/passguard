#!/bin/zsh
# blender.sh <args...> : the only way anything starts Blender. One Blender on the whole machine at a time; it waits for memory first.
# The lock belongs to this very process, which then becomes Blender, so it is let go the moment Blender ends, however it ends.
# BLENDER_LIMIT=<seconds> stops Blender after that long; waiting in the queue does not count. BLENDER_FREE is the free memory needed, in percent.
zmodload zsh/system || exit 75
T=/Volumes/Ext/GameProjects/PassGuard/tools; L=$T/blender.lock; B=${BLENDER:-$T/blender/Blender.app/Contents/MacOS/Blender}; N=${BLENDER_FREE:-40}
[[ -d $T ]] || { echo "blender.sh: $T is missing" >&2; exit 75 }
say() { [[ $1 == $last ]] || print -u2 "blender.sh $(date +%H:%M:%S): $1"; last=$1 }; last=""
: >> $L || exit 75
until zsystem flock -t 5 -e -f fd $L 2>/dev/null; do say "another Blender job has the lock, waiting"; done
while true; do
 o=($(pgrep -ix blender)); f=$(memory_pressure -Q 2>/dev/null | sed -n 's/.*free percentage: *\([0-9][0-9]*\)%.*/\1/p')
 if (( $#o )); then say "Blender is already open (pid $o), waiting"
 elif [[ -z $f ]]; then say "cannot read the free memory, waiting"
 elif (( f < N )); then say "free memory is under $N%, waiting"
 else break; fi
 sleep 10
done
print -u2 "blender.sh $(date +%H:%M:%S): start, $f% free"
[[ -n $BLENDER_LIMIT ]] && exec perl -e 'alarm shift; exec @ARGV' $BLENDER_LIMIT $B "$@"
exec $B "$@"
