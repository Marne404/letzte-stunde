#!/usr/bin/env python3
"""Kontaktbogen: tools/sheet.py out.png datei1 datei2 ... (jeweils 128px, beschriftet)"""
import sys, os
from PIL import Image, ImageDraw
out = sys.argv[1]; files = sys.argv[2:]
cell = int(os.environ.get("CELL", "128")); cols = int(os.environ.get("COLS", "8"))
rows = (len(files) + cols - 1) // cols
sheet = Image.new("RGB", (cols * (cell + 4), rows * (cell + 16)), (30, 30, 30))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    try:
        im = Image.open(f).convert("RGBA")
    except Exception as e:
        continue
    bg = Image.new("RGBA", im.size, (255, 0, 255, 255)); bg.alpha_composite(im); im = bg.convert("RGB")
    im.thumbnail((cell, cell), Image.NEAREST if im.width <= cell else Image.LANCZOS)
    if im.width < cell:
        s = cell // max(im.width, im.height); im = im.resize((im.width * s, im.height * s), Image.NEAREST)
    x = (i % cols) * (cell + 4); y = (i // cols) * (cell + 16)
    sheet.paste(im, (x, y))
    d.text((x + 2, y + cell + 2), os.path.basename(f)[:20], fill=(230, 230, 230))
sheet.save(out)
