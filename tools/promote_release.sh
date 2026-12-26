#!/bin/zsh
# promote_release.sh <tag> : marks a release as the stable one, but only after both addresses serve that very version and pass the touch test on it
set -e -o pipefail; T=$1; [[ $T == v* ]] || { echo "usage: promote_release.sh v..."; exit 1 }
cd ${0:a:h}/..; O=../evidence/m1/$T; mkdir -p $O; W=/Volumes/Ext/agent-tmp/PassGuard/live
serving() { for u in https://penny323mo.github.io/passguard/ https://passguard-dun-xi.vercel.app/; do v=$(curl -fsS "${u}version.json?t=$(date +%s)" | python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])'); [[ $v == ${T#v}.* ]] || { echo "STOP $u serves $v, not $T"; exit 1 }; echo "$u $v"; done }
serving; python3 tools/check_mirrors.py | tail -2
n=0; for u in https://penny323mo.github.io/passguard/ https://passguard-dun-xi.vercel.app/; do n=$((n+1)); perl -e 'alarm 285; exec @ARGV' node tests/web/play.test.mjs $u $W > $O/live$n.txt 2>&1 || { grep '^FAIL' $O/live$n.txt; echo "STOP touch test failed on $u"; exit 1 }; echo "$u touch $(grep -c ^PASS $O/live$n.txt)"; done
serving >/dev/null; gh release edit $T --prerelease=false --latest
