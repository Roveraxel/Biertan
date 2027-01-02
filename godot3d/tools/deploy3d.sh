#!/bin/bash
# Publishes the 3D trial to https://roveraxel.github.io/Biertan/3d/ and touches nothing else there. From godot3d/, after the Web export.
set -e
P=$(mktemp -d)/3d; python3 tools/pack_web.py "$P"
T=$(mktemp -d); git clone -q --depth 1 --branch gh-pages --single-branch https://github.com/Roveraxel/Biertan "$T"; cd "$T"
rm -rf 3d; cp -r "$P" 3d; git add -A 3d; git commit -qm "3D trial $(date +%F\ %H:%M)"; git diff --stat HEAD~1 -- . ':!3d' ; git push -q https://github.com/Roveraxel/Biertan HEAD:gh-pages; echo deployed
