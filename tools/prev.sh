#!/bin/bash
# tools/prev.sh out.png "datei1,datei2,..." [zusatzargumente]
cd "$(dirname "$0")/.."
LOG=/tmp/ls-prev.log; JOB=/tmp/ls-prev-job.sh; rm -f "$LOG"
cat > "$JOB" <<JOB
#!/bin/bash
cd "$(pwd)"
timeout 120 godot --path . --display-driver x11 --windowed --resolution 320x240 res://tools/preview.tscn -- --out="$1" --files="$2" $3 $4 $5 > $LOG 2>&1
echo "EXIT \$?" >> $LOG
JOB
chmod +x "$JOB"
hyprctl dispatch "hl.dsp.exec_cmd(\"$JOB\", { workspace = \"29 silent\" })" >/dev/null
for i in $(seq 1 260); do sleep 0.5; grep -q "^EXIT" "$LOG" 2>/dev/null && break; done
grep -E "^[0-9]+ |FEHLER|ERROR" "$LOG" | cut -c1-${CUT:-600}
