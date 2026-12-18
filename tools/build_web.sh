#!/bin/bash
# Baut den Web-Export nach docs/ (GitHub Pages). Aufruf: tools/build_web.sh
set -e
cd "$(dirname "$0")/.."
python3 tools/credits.py
mkdir -p docs
touch docs/.gdignore docs/.nojekyll
godot --headless --path . --export-release "Web" docs/index.html 2>&1 | grep -i -E "error|warning" || true
cp web/credits.html docs/credits.html
ls -la docs/index.html docs/index.pck docs/index.wasm
