# Realistische Grafik: Stand und Fahrplan
(Stand 22.12.2026, 02:45. Ziel: Bodycam-Niveau in der ganzen Geschichte, umschaltbar im Pausemenue unter "Grafik". Veroeffentlichen ist erlaubt, wenn getestet.)

## Ablauf
- Backen: `tools/real/queue.sh fast zone ...` (Probe) oder `tools/real/queue.sh "" zone ...` (Endfassung). Zonen: outside, class, hall, house_in, doors, mem_s, mem_w, hallmem, void, rocket, bits
- Danach: `python3 tools/real/used.py && tools/.venv/bin/python -W ignore tools/real/materials_gen.py && godot --headless --path . --import`
- Bilder: `tools/run.sh "<befehle>" 40`, dann `tools/.venv/bin/python tools/real/sheet.py aus.png 2 960 540 shots/...`
- queue.sh NIE aendern, waehrend es laeuft. Nie zwei Backlaeufe gleichzeitig (Speicher).
- Figuren people.py + people_tex.py, Haende hands.py, Fotos photos.py -> signs.py

## Fertig
Klasse, Stadt, Spielplatz (Sommer/Herbst), Figuren, Haende, Tueren, Menue-Option, Lader fuer den Browser (main.gd choose_gfx/_fetch_real), Paketbauer pack.py (noch nie gelaufen), Credits, README

## Offen (Stand 03:40)
- Endfassung aller Zonen ist gebacken und importiert (03:36), aber noch NICHT im Spiel angesehen.
1. Alle Schauplaetze ansehen (Rakete: neue Wandfarbe + Gehirne; Haus: Couchtisch, Gemaelde, Teppich; Flur: Wandspalt; Stadt: Einfahrten)
2. `tools/.venv/bin/python tools/real/pack.py` (d + m, schreibt nach docs/), Ziel d+g unter 150 MB; dann `tools/build_web.sh`
3. Browsertest: `SERVE_ROOT=... tools/serve.py 8391`, `tools/webtest.js` mit NODE_PATH/PW_EXE/ANGLE=gl-egl LIVE=1 (Probe in dl/real/pack/docs_probe lief: Laden, Umschalten, Weiterspielen ok). Noch offen: Bilder je Sekunde, DEVICE=ipad (ETC2-Paket "m")
4. Einen ganzen Durchlauf der Geschichte im realistischen Modus spielen (beat/scene), Enden, Abspann, Fotos
5. Commit + Push auf main, Live-Seite pruefen, Gedaechtnisnotiz letzte-stunde-project.md, Zeitplan loeschen
PSX nach dem Umschalten ist gegen die alte Fassung verglichen: gleich.
