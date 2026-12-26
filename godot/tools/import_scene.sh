#!/bin/sh
# Imports the pictures of sprites/Scenes/<name>/ without loss. from godot/: tools/import_scene.sh crit
G=${GODOT:-/home/claude/gd/Godot_v4.7.2-stable_linux.x86_64}
$G --headless --import >/dev/null 2>&1
for n in "$@"; do find sprites/Scenes/$n -name '*.import' | xargs sed -i 's#compress/mode=.#compress/mode=0#;s#mipmaps/generate=false#mipmaps/generate=true#;s#detect_3d/compress_to=.#detect_3d/compress_to=0#'; done
$G --headless --import 2>&1 | grep -i error
exit 0
