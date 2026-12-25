#!/bin/zsh
# limit.sh <seconds> <command...> : stops the command and its children after the limit
exec perl -e '$t=shift; $p=fork; if(!$p){setpgrp; exec @ARGV} $SIG{ALRM}=sub{print "TIME LIMIT\n"; kill -9,$p; exit 124}; alarm $t; waitpid $p,0; exit $?>>8' "$@"
