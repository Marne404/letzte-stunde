# Letzte Stunde

Ein kurzes First-Person-Horrorspiel mit Bodycam-Kamera, wahlweise im PSX-Look oder realistisch (Pausemenü → Grafik). Der Schultag geht zu Ende, der Heimweg ist ein bisschen zu leise – und kaum stehst du vor der Haustür, klingelt schon wieder die letzte Stunde.

**Im Browser spielen:** https://marne404.github.io/letzte-stunde/

Kopfhörer aufsetzen, Licht aus. Gespielt wird mit Tastatur und Maus in einem Desktop-Browser (Chrome, Edge oder Firefox) oder auf dem iPad – rein per Touch oder mit Tastatur und Touch.

| Taste | Aktion |
| --- | --- |
| W A S D | laufen |
| Maus | umsehen |
| Shift | rennen |
| E | benutzen / halten |
| F | zweite Auswahl |
| Esc | Pause, Einstellungen |

### Drei Steuerungen

Umschaltbar im Pausemenü unter „Steuerung“ (Esc oder die Taste **II** oben links):

- **Tastatur + Maus** – wie in der Tabelle oben, ohne Bildschirmtasten.
- **Touchscreen** – alles am Bildschirm: links der Steuerknüppel zum Laufen, rechts wischen zum Umsehen, kurz tippen oder **E** zum Benutzen (E gedrückt halten für „halten“), **F**, **»** schaltet das Rennen ein und aus.
- **Tastatur + Touchscreen** – die Tastatur bleibt wie am Desktop, umgesehen wird durch Wischen, kurz tippen = benutzen.

Beim ersten Start wählt das Spiel selbst: Tippen auf einem Touch-Gerät startet mit „Touchscreen“, die Enter-Taste dort mit „Tastatur + Touchscreen“, am Desktop „Tastatur + Maus“. Das Pausemenü lässt sich antippen; knackt der Ton, dort „Ton“ auf „einfach“ stellen.

„Daten löschen“ im Pausemenü entfernt Spielstand und Einstellungen (zweimal bestätigen).

Der Spielstand wird pro Schleife im Browser gespeichert. Sprache: Deutsch.

## Aufbau

- `src/` – Spiellogik in GDScript (Godot 4.7, Compatibility-Renderer). Die Welt wird vollständig im Code gebaut.
- `src/real.gd`, `shaders/real/` – realistische Grafik: Foto-Texturen, vorberechnetes Licht, Körperkamera-Linse. Im Browser wird sie erst beim Einschalten nachgeladen (`docs/real_*.pck.gz`).
- `tools/real/` – baut die realistische Welt in Blender (`queue.sh`, `bl.sh`), Figuren, Texturen und die Browser-Pakete (`pack.py`).
- `shaders/` – PSX-Material (Vertex-Snapping, affine Texturen), Himmel, Kamera-/Linsen-Effekte.
- `tools/` – Hilfsskripte: Asset-Aufbereitung, automatische Testläufe, Web-Build.
- `web/` – Startseite für den Web-Export.
- `docs/` – der fertige Web-Build, den GitHub Pages ausliefert: eine Variante mit Threads für Desktop-Browser und eine ohne Threads (`docs/nt/`) für iPad/iPhone und als Rückfall. Beide benutzen dasselbe Spielpaket.

## Assets

Das Spiel benutzt freie Assets vieler Urheber, siehe [CREDITS.md](CREDITS.md). Deren Lizenzen erlauben die Weitergabe im fertigen Spiel, aber nicht als Rohdateien. Der Ordner `assets/` liegt deshalb nicht in diesem Repository – aus dem Quelltext allein lässt sich das Spiel also nicht neu bauen.

## Lokal bauen (mit vorhandenem `assets/`-Ordner)

```sh
./start.sh              # Desktop-Version starten
tools/build_web.sh      # Web-Export nach docs/
python3 tools/serve.py  # lokal testen: http://localhost:8377/letzte-stunde/
```
