#!/bin/zsh
# deploy_release.sh <tag> : publishes the files of one GitHub release to the public Vercel address, after checking their SHA-256. Pages serves the same zip.
set -e; T=$1; [[ $T == v* ]] || { echo "usage: deploy_release.sh v..."; exit 1 }
V=/Volumes/Ext/GameProjects/PassGuard/tools/web/node_modules/.bin/vercel; D=/Volumes/Ext/GameProjects/PassGuard/builds/releases/$T
mkdir -p $D; [[ -e $D/PassGuard-web.zip && -e $D/SHA256SUMS.txt ]] || gh release download $T -R penny323mo/passguard -D $D --clobber # an earlier try may have left the folder empty
cd $D; shasum -a 256 -c SHA256SUMS.txt; [[ -d site ]] || unzip -q PassGuard-web.zip -d site
export VERCEL_ORG_ID=team_90RMZrshtxBeZzIhnyIHvEEC VERCEL_PROJECT_ID=prj_RA2OvY8aahkiF5tW8Opg1QwxuJ93
cd site; [[ ! -e .env.local ]]; $V deploy --prod --yes 2>&1 | grep -oE 'https://passguard-[a-z0-9-]+\.vercel\.app' | sort -u
