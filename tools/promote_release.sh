#!/bin/zsh
# promote_release.sh <tag> [--both] : marks a release as the stable one, but only after the public address serves that very version and passes the touch test on it. GitHub Pages alone for now (DEC-024); --both when Vercel is back
set -e -o pipefail; T=$1; [[ $T == v* ]] || { echo "usage: promote_release.sh v..."; exit 1 }
cd ${0:a:h}/..; O=../evidence/m1/$T; mkdir -p $O; W=/Volumes/Ext/agent-tmp/PassGuard/live; U=(https://penny323mo.github.io/passguard/); C=(--pages); [[ $2 != --both ]] || { U+=(https://passguard-dun-xi.vercel.app/); C=() }
serving() { for u in $U; do v=$(curl -fsS "${u}version.json?t=$(date +%s)" | python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])'); [[ $v == ${T#v}.* ]] || { echo "STOP $u serves $v, not $T"; exit 1 }; echo "$u $v"; done }
serving; python3 tools/check_mirrors.py $C | tail -2
n=0; for u in $U; do n=$((n+1)); perl -e 'alarm 285; exec @ARGV' node tests/web/play.test.mjs $u $W > $O/live$n.txt 2>&1 || { grep '^FAIL' $O/live$n.txt; echo "STOP touch test failed on $u"; exit 1 }; echo "$u touch $(grep -c ^PASS $O/live$n.txt)"; done
PROFILE_DIR=${W:h} perl -e 'alarm 240; exec @ARGV' node tests/e2e/install.mjs $U[1] ${T#v} | tee $O/webkit.txt || { echo "STOP Safari's engine cannot install it"; exit 1 }
serving >/dev/null; gh release edit $T --prerelease=false --latest
