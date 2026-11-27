#!/bin/bash
# Pushes the exported Web build to itch.io with butler: ./tools/itch_publish.sh <user>/<game>. Run from godot/ after exporting.
set -e
[ -n "$1" ] || { echo "usage: $0 <itch-user>/<game>"; exit 1; }
rm -f build/web/index.pck-* build/web/*.import
butler push build/web "$1:html5"
