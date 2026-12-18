#!/usr/bin/env python3
"""Montage: tools/mont.py out.png cols breite datei..."""
import sys
from PIL import Image, ImageDraw
out, cols, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); files = sys.argv[4:]
ims = []
for f in files:
    try:
        im = Image.open(f).convert("RGB"); h = int(w * im.height / im.width); ims.append((f, im.resize((w, h), Image.LANCZOS)))
    except Exception as e:
        print("fehlt", f)
if not ims: sys.exit(1)
h = ims[0][1].height; rows = (len(ims) + cols - 1) // cols
sheet = Image.new("RGB", (cols * w, rows * h), (0, 0, 0)); d = ImageDraw.Draw(sheet)
for i, (f, im) in enumerate(ims):
    x, y = (i % cols) * w, (i // cols) * h; sheet.paste(im, (x, y)); d.text((x + 4, y + 4), f.split("/")[-1][:-4], fill=(255, 255, 0))
sheet.save(out)
