# Letzte Stunde

Ein kurzes First-Person-Horrorspiel im PSX-Look mit Bodycam-Kamera. Der Schultag geht zu Ende, der Heimweg ist ein bisschen zu leise – und kaum stehst du vor der Haustür, klingelt schon wieder die letzte Stunde.

**Im Browser spielen:** https://marne404.github.io/letzte-stunde/

Kopfhörer aufsetzen, Licht aus. Gespielt wird mit Tastatur und Maus in einem Desktop-Browser (Chrome, Edge oder Firefox) oder auf dem iPad mit Tastatur und Touch.

| Taste | Aktion |
| --- | --- |
| W A S D | laufen |
| Maus | umsehen |
| Shift | rennen |
| E | benutzen / halten |
| F | zweite Auswahl |
| Esc | Pause, Einstellungen |

Auf dem iPad: wischen = umsehen, kurz tippen = benutzen. Für „halten“ gibt es die Taste **E** auf dem Bildschirm, dazu **F** und Pause (oben links). Laufen und Rennen gehen über die Tastatur. Das Pausemenü lässt sich antippen; knackt der Ton, dort „Ton“ auf „einfach“ stellen.

Der Spielstand wird pro Schleife im Browser gespeichert. Sprache: Deutsch.

## Aufbau

- `src/` – Spiellogik in GDScript (Godot 4.7, Compatibility-Renderer). Die Welt wird vollständig im Code gebaut.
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
