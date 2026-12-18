#!/bin/bash
# Startet das Spiel unsichtbar (stilles Workspace) fuer automatische Tests.
# Aufruf: tools/run.sh "<testskript>" [timeout_s] [zeilen]
cd "$(dirname "$0")/.."
LOG=/tmp/letzte-stunde-test.log
JOB=/tmp/letzte-stunde-job.sh
rm -f "$LOG"
T=${2:-60}
cat > "$JOB" <<JOB
#!/bin/bash
cd "$(pwd)"
timeout $T godot --path . --display-driver x11 --windowed --resolution 1280x720 -- --test="$1" $EXTRA > $LOG 2>&1
echo "EXIT \$?" >> $LOG
JOB
chmod +x "$JOB"
hyprctl dispatch "hl.dsp.exec_cmd(\"$JOB\", { workspace = \"29 silent\", float = true })" >/dev/null
for i in $(seq 1 $((T*2+10))); do
  sleep 0.5
  if grep -q "^EXIT" "$LOG" 2>/dev/null; then break; fi
done
grep -v -E "^$|Godot Engine v|OpenGL API|^ *$" "$LOG" | head -${3:-60}
