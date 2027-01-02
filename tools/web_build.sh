#!/bin/zsh
# web_build.sh <outdir> : release web build + app shell + version.json with SHA-256 of every file. GODOT may point to another binary (CI).
set -e; R=${0:a:h}/..; O=${1:a}; G=${0:a:h}/godot.sh; cd $R
sha=${SOURCE_SHA:-}; [[ -z $sha ]] && { sha=$(git rev-parse --short=8 HEAD); [[ -n $(git status --porcelain -- game web) ]] && sha=$sha.dirty } || true; V=1.111.0.$sha
[[ -e $O && ! -e $O/version.json && -n $(ls -A $O) ]] && { echo "refusing to clear $O"; exit 1 }; rm -rf $O; mkdir -p $O
cp game/project.godot $O.project; trap 'cp $O.project $R/game/project.godot; rm -f $O.project' EXIT
sed -i.bak "s/^config\/version=.*/config\/version=\"$V\"/" game/project.godot; rm -f game/project.godot.bak
$G --headless --path game --import >/dev/null 2>&1 || true
tests/check_scripts.sh || { echo "BUILD STOPPED: a script does not load"; exit 1 }
$G --headless --path game --export-release Web $O/index.html > $O.log 2>&1 || true
if grep -E "ERROR" $O.log; then echo "BUILD STOPPED: the export reported errors"; rm -rf $O $O.log; exit 1; fi; rm -f $O.log
cp web/static/* $O/; cp web/vercel.json $O/; touch $O/.nojekyll
python3 tools/engine_fix.py $O/index.js
V=$V python3 - $O <<'P'
import hashlib, json, os, sys; sys.path.insert(0, 'tools'); from pck_parts import parts
o = sys.argv[1]; F = []
assert os.path.getsize(o + '/index.wasm') > 1e7 and os.path.getsize(o + '/index.pck') > 1e6, 'export incomplete'
import re; icons = re.findall(r'rel="(?:apple-touch-)?icon" href="([^"]+)', open(o + '/index.html').read()) + [i['src'] for i in json.load(open(o + '/manifest.webmanifest'))['icons']]; assert len(icons) >= 4 and all(os.path.getsize(f'{o}/{i}') > 9000 for i in icons), 'home screen icon missing'
for n in sorted(os.listdir(o)):
    if n in ('sw.js', 'version.json', 'vercel.json', '.nojekyll') or n.startswith('._'): continue
    b = open(f'{o}/{n}', 'rb').read(); F.append({'path': n, 'size': len(b), 'sha256': hashlib.sha256(b).hexdigest(), **({'parts': parts(f'{o}/{n}')} if n.endswith('.pck') else {})})
json.dump({'version': os.environ['V'], 'files': F}, open(o + '/version.json', 'w'), separators=(',', ':')); print(os.environ['V'], round(sum(f['size'] for f in F) / 1e6, 1), 'MB', [(f['path'], f['size']) for f in F])
P
