#!/bin/bash
# Zonen nacheinander backen: tools/real/queue.sh <fast|""> zone zone ...   (wartet, bis kein anderer Backlauf aktiv ist)
cd "$(dirname "$0")/../.."; M=$1; shift
for f in tools/real/*.py; do python3 -m py_compile $f || exit 1; done
while pgrep -f "tools/real/(outside|zones|sets).py" >/dev/null; do sleep 3; done
for z in "$@"; do LINES_OUT=400 tools/real/bl.sh $z $M 2>&1 | grep -E "licht|GLB|rror|mess|lampe|^props|line" | cut -c1-200; done
