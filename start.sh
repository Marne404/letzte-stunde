#!/bin/bash
# Startet "Letzte Stunde" im Vollbild. Kopfhörer auf, Licht aus.
cd "$(dirname "$0")"
exec godot --path . "$@"
