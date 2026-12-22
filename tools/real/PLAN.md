# Realistische Grafik: Stand und Fahrplan
(Ziel: Bodycam-Niveau in der ganzen Geschichte, umschaltbar im Pausemenue unter "Grafik". Veroeffentlichen ist erlaubt, wenn getestet.)

## Ablauf
- Backen: `tools/real/queue.sh fast zone ...` (Probe) oder `tools/real/queue.sh "" zone ...` (Endfassung). Zonen: outside, class, hall, house_in, doors, mem_s, mem_w, hallmem, void, rocket, bits
- Danach: `python3 tools/real/used.py && tools/.venv/bin/python -W ignore tools/real/materials_gen.py && godot --headless --path . --import`
- Bilder: `tools/run.sh "<befehle>" 40`, dann `tools/.venv/bin/python tools/real/sheet.py aus.png 2 960 540 shots/...`
- queue.sh NIE aendern, waehrend es laeuft. Nie zwei Backlaeufe gleichzeitig (Speicher).
- Figuren people.py + people_tex.py, Haende hands.py, Fotos photos.py -> signs.py

## Fertig (22.12.2026, veroeffentlicht mit a9ad851)
Alle Schauplaetze, Figuren, Haende, Spiegel, Menue-Option, Browser-Pakete. Live getestet in Chromium (56-60 Bilder/s) und mit dem Tablet-Paket in der iPad-Nachbildung.

## Bei Aenderungen
1. Zone backen, used.py, materials_gen.py, Import (siehe Ablauf), im Spiel ansehen
2. `tools/.venv/bin/python tools/real/pack.py`, dann `tools/build_web.sh`, Browsertest, Commit + Push. Jedes neue Paket vergroessert das Repo um bis zu 165 MB, also selten.

## Fallen
- Architektur-Netze heissen nach dem Export `<zone>__N`; real.gd vergleicht ohne das `__N`, sonst fehlt die Lichtkarte
- Durchsichtige Karten (Laub, Gras) brauchen bake_mode(), sonst bekommen ihre Ecken kein Licht
- export_keep() muss die Materialien zurueckgeben, sonst werfen Karten in spaeteren Zonen volle Schatten

## Ungeprueft / Ideen
- echtes iPad (Tempo, Speicher); ein ununterbrochener Durchlauf der Geschichte
- in der Kollaps-Schleife sieht man unter verschobenen Zetteln schwarze Flecken; zwei Strassenflicken ueberlappen sich im Birkenweg
