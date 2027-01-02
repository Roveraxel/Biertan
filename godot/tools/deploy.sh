#!/bin/bash
# Publishes build/web to GitHub Pages (gh-pages branch of Roveraxel/Biertan, the one repository since 2026-12-24). Run from godot/ after exporting the Web build.
set -e
T=$(mktemp -d)
git clone -q --branch gh-pages --single-branch https://github.com/Roveraxel/Biertan "$T"
cd "$T"; git rm -rq . ':!3d' 2>/dev/null || true
cp -r "$OLDPWD"/build/web/* . ; rm -f *.import index.pck-*
git add -A; git commit -qm "Deploy $(date +%F\ %H:%M)"
git push -q https://github.com/Roveraxel/Biertan HEAD:gh-pages
echo "deployed"
