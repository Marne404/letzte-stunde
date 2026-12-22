#!/bin/bash
# Blender im Hintergrund: tools/real/bl.sh <zone> [preview|fast]
cd "$(dirname "$0")/../.."
nice -n 10 flatpak run --command=blender org.blender.Blender -b --python-exit-code 1 --python "$PWD/tools/real/$(case "$1" in outside) echo outside;; mem_s|mem_w|hallmem|void|rocket|bits) echo sets;; *) echo zones;; esac).py" -- "$@" 2>&1 | grep -vE "^Fra:|^Saved|Import|Primitives|^$|Blender 5|quit|glTF" | tail -${LINES_OUT:-25}
