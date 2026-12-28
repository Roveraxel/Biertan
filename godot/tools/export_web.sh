#!/bin/sh
# The whole web build: the scene packs, then index.pck (it carries their sizes in data/build.json). from godot/: tools/export_web.sh
G=${GODOT:-/home/claude/gd/Godot_v4.7.2-stable_linux.x86_64}
rm -rf build/web/index.pck-* build/web/scene_*.pck build/web/sound; touch build/.gdignore   # nothing built is part of the game
$G --headless --import > /tmp/import_web.txt 2>&1
# the long recordings: as they are, and as mp3 for the Safaris that do not know ogg
mkdir -p .godot/sound/voice build/web/sound
for f in audio/music_*.ogg audio/amb_*.ogg; do o=.godot/sound/$(basename "$f" .ogg).mp3; [ "$o" -nt "$f" ] || ffmpeg -loglevel error -y -i "$f" -c:a libmp3lame -q:a 3 "$o"; done
cp audio/music_*.ogg audio/amb_*.ogg .godot/sound/*.mp3 build/web/sound/; mkdir -p build/web/sound/voice; cp audio/voice/*.mp3 build/web/sound/voice/
python3 tools/scene_webp.py.txt
$G --headless -s tools/pack_scenes.gd 2>&1 | grep "MB\|ERROR"
$G --headless --export-release Web build/web/index.html > /tmp/export_web.txt 2>&1
grep "SCRIPT ERROR" -A2 /tmp/export_web.txt
ls -la build/web/*.pck
