#!/usr/bin/env python3
"""Erzeugt CREDITS.md und web/credits.html aus der Paketliste und dl/fs_lic.json (siehe tools/fs_lic.py)."""
import os, json, html
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PACKS = [
    ("PSX Animation Library (Free)", "LowPoly Lanka", "lowpolylanka.itch.io/psx-animation-library-free"),
    ("Forgotten Bedroom – PS1 Style Asset Pack", "Vicious Potato Studios", "vicious-potato-studio.itch.io/forgotten-bedroom-ps1-style-asset-pack"),
    ("PSX Style Cars", "GGBot", "ggbot.itch.io/psx-style-cars"),
    ("PSX Casual Male Character", "Vinrax", "vinrax.itch.io/psx-casual-male-character"),
    ("Cars", "Elbolilloduro", "elbolilloduro.itch.io/cars"),
    ("Characters PSX", "Elbolilloduro", "elbolilloduro.itch.io/characters-psx"),
    ("House", "Elbolilloduro", "elbolilloduro.itch.io/house"),
    ("Abandoned School", "Elbolilloduro", "elbolilloduro.itch.io/abandoned-school"),
    ("Free Low Poly Characters", "Core Systems Asset Factory", "csaf.itch.io/free-low-poly-characters"),
    ("PSX Characters Sampler", "Core Systems Asset Factory", "csaf.itch.io/psx-characters-sampler"),
    ("PSX Doors Pack", "iiShazlyii", "iishazlyii.itch.io/psx-doors-pack"),
    ("PSX Survivor Hands", "LESED", "lesed.itch.io/psx-survivor-hands"),
    ("PSX Home Interior Pack", "Approved Work", "approved-work.itch.io/psx-home-interior-pack"),
    ("Horror Texture Pack", "Screaming Brain Studios (CC0)", "screamingbrainstudios.itch.io/horror-texture-pack"),
    ("Tiny Texture Pack 1 & 2", "Screaming Brain Studios (CC0)", "screamingbrainstudios.itch.io/tiny-texture-pack"),
    ("Free PSX 90s House Sampler", "LowBitLab (CC0)", "lowbitlab.itch.io/free-psx-90s-house-sampler"),
    ("Free PSX Horror NPCs Sampler", "LowBitLab (CC0)", "lowbitlab.itch.io/free-psx-horror-npcs-sampler"),
    ("PSX Horror Interior LITE", "Avianda", "avianda.itch.io/psx-interior-lite"),
    ("Retro PSX Nature Pack", "Elegant Crow", "elegantcrow.itch.io/retro-psx-nature-pack"),
    ("PS1/PSX Playground", "Cursed Lake", "cursedlake.itch.io/ps1psx-playground"),
    ("PSX Horror School – Low Poly Modular Kit", "MeruStack", "merustack.itch.io/psx-horror-school-low-poly-pack-modular-kit"),
    ("PSX Horror SFX (Free)", "ahtu20", "ahtu20.itch.io/psx-horror-sfx-free"),
    ("PSX Horror Pack (Sounds)", "Pablo Alegria", "pabloalegria9.itch.io/psxhorrorpack"),
    ("Street Furniture", "kkryy", "kkryy.itch.io/streetfurniture"),
    ("PSX Streets (Free Sampler)", "The Atr0city", "the-atr0city.itch.io/psx-streets-free-sampler"),
    ("PSX Vehicles (Free Sampler)", "The Atr0city", "the-atr0city.itch.io/psx-vehicles-free-sampler"),
    ("A Suspicious Car for Your Projects", "MoiDev", "moidev.itch.io/a-suspicious-car-for-your-projects"),
    ("Retro Tree Pack", "Pizza Doggy", "pizzadoggy.itch.io/retro-tree-pack"),
    ("Impact Sounds, RPG Audio", "Kenney (CC0)", "kenney.nl/assets"),
    ("Texturen, 3D-Modelle und Himmel (realistische Grafik)", "Poly Haven (CC0)", "polyhaven.com"),
    ("Microsoft Rocketbox Avatar Library (Figuren der realistischen Grafik; MIT-Lizenz, Copyright (c) 2020 Microsoft)", "Microsoft Corporation", "github.com/microsoft/Microsoft-Rocketbox"),
]
FONTS = "Old Standard TT, Permanent Marker, Reenie Beanie, Schoolbell, Share Tech Mono, Silkscreen, Special Elite, VT323 (Google Fonts, OFL bzw. Apache 2.0)"
LIC = {"zero 1.0": "CC0 1.0", "by 4.0": "CC BY 4.0", "by 3.0": "CC BY 3.0", "by-nc 4.0": "CC BY-NC 4.0"}
LURL = {"zero 1.0": "https://creativecommons.org/publicdomain/zero/1.0/", "by 4.0": "https://creativecommons.org/licenses/by/4.0/", "by 3.0": "https://creativecommons.org/licenses/by/3.0/", "by-nc 4.0": "https://creativecommons.org/licenses/by-nc/4.0/"}
fs = json.load(open(os.path.join(ROOT, "dl", "fs_lic.json")))
rows = []
for i, v in fs.items():
    t = v["title"].replace("Freesound - ", "")
    t = t.rsplit(" by ", 1)[0]
    rows.append((v["lic"] == "zero 1.0", v["author"].lower(), t, v["author"], v["lic"], v["url"]))
rows.sort()
INTRO = ("„Letzte Stunde“ ist ein nicht-kommerzielles Hobbyprojekt. Es benutzt freie Assets der folgenden Urheber – vielen Dank! "
         "Die Rohdateien dieser Pakete liegen nicht in diesem Repository; sie sind nur im fertigen Spiel enthalten. "
         "Die Klänge wurden für das Spiel geschnitten, gefiltert und im Pegel angepasst.")
md = ["# Credits", "", INTRO, "", "## Engine", "", "[Godot Engine](https://godotengine.org) (MIT)", "", "## Modelle, Texturen, Animationen, Soundpakete", ""]
for n, a, u in PACKS: md.append("- **%s** – %s – <https://%s>" % (n, a, u))
md += ["", "## Schriften", "", FONTS, "", "## Einzelklänge von freesound.org", "", "Mit Namensnennung (bearbeitet):", ""]
for cc0, _, t, a, l, u in rows:
    if not cc0: md.append("- „%s“ von **%s** – [%s](%s) – <%s>" % (t, a, LIC[l], LURL[l], u))
md += ["", "Gemeinfrei (CC0 1.0):", ""]
for cc0, _, t, a, l, u in rows:
    if cc0: md.append("- „%s“ von %s – <%s>" % (t, a, u))
open(os.path.join(ROOT, "CREDITS.md"), "w").write("\n".join(md) + "\n")
e = html.escape
h = ['<!DOCTYPE html><html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Letzte Stunde – Credits</title>',
     '<style>body{background:#0b0b0a;color:#bdb8ab;font:16px/1.55 Georgia,serif;max-width:46em;margin:3em auto;padding:0 1.2em}h1,h2{color:#e8e2d2;font-weight:normal;letter-spacing:.06em}a{color:#c9b98a}li{margin:.25em 0}</style></head><body>',
     '<p><a href="./">← zurück zum Spiel</a></p><h1>Credits</h1><p>%s</p>' % e(INTRO),
     '<h2>Engine</h2><p><a href="https://godotengine.org">Godot Engine</a> (MIT)</p><h2>Modelle, Texturen, Animationen, Soundpakete</h2><ul>']
for n, a, u in PACKS: h.append('<li><b>%s</b> – %s – <a href="https://%s">%s</a></li>' % (e(n), e(a), e(u), e(u)))
h.append('</ul><h2>Schriften</h2><p>%s</p><h2>Einzelklänge von freesound.org</h2><p>Mit Namensnennung (bearbeitet):</p><ul>' % e(FONTS))
for cc0, _, t, a, l, u in rows:
    if not cc0: h.append('<li>„%s“ von <b>%s</b> – <a href="%s">%s</a> – <a href="%s">Quelle</a></li>' % (e(t), e(a), LURL[l], LIC[l], e(u)))
h.append('</ul><p>Gemeinfrei (CC0 1.0):</p><ul>')
for cc0, _, t, a, l, u in rows:
    if cc0: h.append('<li>„%s“ von %s – <a href="%s">Quelle</a></li>' % (e(t), e(a), e(u)))
h.append('</ul></body></html>')
open(os.path.join(ROOT, "web", "credits.html"), "w").write("\n".join(h) + "\n")
print("ok", len(PACKS), len(rows))
