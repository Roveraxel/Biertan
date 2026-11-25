#!/bin/bash
# Publishes build/web to GitHub Pages (gh-pages branch of Roveraxel/Biertan, plus the new repo). Run from godot/ after exporting the Web build.
set -e
T=$(mktemp -d)
git clone -q --branch gh-pages --single-branch https://github.com/Roveraxel/Biertan "$T"
cd "$T"; git rm -rq . 2>/dev/null || true
cp "$OLDPWD"/build/web/* . ; rm -f *.import index.pck-*
git add -A; git commit -qm "Deploy $(date +%F\ %H:%M)"
git push -q https://github.com/Roveraxel/Biertan HEAD:gh-pages
git push -q https://github.com/Roveraxel/Biertan-2026-10-17_12-50-44 HEAD:gh-pages || true
echo "deployed"
