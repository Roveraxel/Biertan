#!/bin/sh
# The whole web build: index.pck and the scene packs. from godot/: tools/export_web.sh
G=${GODOT:-/home/claude/gd/Godot_v4.7.2-stable_linux.x86_64}
rm -f build/web/index.pck-* build/web/scene_*.pck
$G --headless --export-release Web build/web/index.html > /tmp/export_web.txt 2>&1
grep "SCRIPT ERROR" -A2 /tmp/export_web.txt
$G --headless -s tools/pack_scenes.gd 2>&1 | grep "MB\|ERROR"
ls -la build/web/*.pck
