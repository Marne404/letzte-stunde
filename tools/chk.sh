#!/bin/bash
# Schnelle Pruefung, ob alle Skripte uebersetzen (ohne Fenster)
cd "$(dirname "$0")/.."; timeout 60 godot --headless --path . --quit-after 3 2>&1 | grep -E "Parse Error|Compile Error|at: .*gdscript|res://src.*:[0-9]+\)" | grep -A1 "Error" | sort | uniq | head -12
