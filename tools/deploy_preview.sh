#!/bin/zsh
# deploy_preview.sh [dist] : uploads a finished build to Vercel as a PREVIEW. The environment is always named, because Vercel makes the first deployment of a project production by default.
set -e; D=${1:-/Volumes/Ext/GameProjects/PassGuard/builds/m0-web/dist}; V=/Volumes/Ext/GameProjects/PassGuard/tools/web/node_modules/.bin/vercel
grep -q dirty $D/version.json && { echo "commit first: this build does not match a commit"; exit 1 }; [[ -e $D/.env.local ]] && { echo "secret file in build"; exit 1 }
export VERCEL_ORG_ID=team_90RMZrshtxBeZzIhnyIHvEEC VERCEL_PROJECT_ID=prj_RA2OvY8aahkiF5tW8Opg1QwxuJ93
cd $D; $V deploy --environment preview --yes 2>/dev/null | grep -oE 'https://passguard-[a-z0-9]+-[a-z0-9-]+\.vercel\.app' | head -1
