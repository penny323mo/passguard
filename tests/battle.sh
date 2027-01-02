#!/bin/zsh
# Rules of the real game, then every stage with three players, split over processes. Not zero when anything fails or a script breaks.
G=(perl -e 'alarm 500; exec @ARGV' ${0:a:h}/../tools/godot.sh); R=${0:a:h}/..; T=$(mktemp -d)
run() { $G --headless --path $R/game --script ${R:a}/tests/battle_tests.gd -- $@ > $T/${1:-0} 2>&1; }
for g in "A01 A02 A03" "A04 A05 A06" "B01 B02 B03" "B04 B05" "B06" "C01 C02 C03" "C04 C05 C06"; do run ${=g} & done; wait
$G --headless --path $R/game --script ${R:a}/tests/app_tests.gd > $T/app 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/realm_tests.gd > $T/realm 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/arena_tests.gd > $T/arena 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/tale_tests.gd > $T/tale 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/camp_tests.gd > $T/camp 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/saga_tests.gd > $T/saga 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/grand_tests.gd > $T/grand 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/march_tests.gd > $T/march 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/clock_tests.gd > $T/clock 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/anim_live.gd > $T/live 2>&1 &
$G --headless --path $R/game --script ${R:a}/tests/battle_tests.gd > $T/rules 2>&1; wait; cat $T/* | grep -vE "^(Godot|$)"
n=$(cat $T/* | grep -c "^FAIL"); k=$(cat $T/* | grep -c "^PASS"); e=$(cat $T/* | grep -c "SCRIPT ERROR"); print "BATTLE $k passed, $n failed, $e script errors"; (( n == 0 && k >= 575 )) && ! grep -q "SCRIPT ERROR" $T/*
