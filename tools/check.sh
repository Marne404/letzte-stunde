#!/bin/bash
# Importiert Assets und zeigt Skriptfehler mit Fundstelle.
cd "$(dirname "$0")/.."
timeout 300 godot --headless --path . --import 2>&1 | grep -E -A1 "SCRIPT ERROR|^ERROR|WARNING" | grep -v "^--" | head -${1:-40}
