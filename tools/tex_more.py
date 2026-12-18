# Zusatztexturen: Tank-Schilder, Platzhalter fuer Fotos (werden spaeter aus dem Spiel fotografiert).
import os, sys
from PIL import Image, ImageDraw, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = os.path.join(ROOT, "assets", "textures"); F = os.path.join(ROOT, "assets", "fonts")
def font(n, s):
    for f in os.listdir(F):
        if f.lower().startswith(n.lower()) and f.endswith(".ttf"):
            return ImageFont.truetype(os.path.join(F, f), s)
    raise SystemExit("font " + n)
def label(name, l1, l2, col):
    im = Image.new("RGB", (128, 32), (8, 12, 14)); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 127, 31), outline=col)
    d.text((5, 2), l1, font=font("Silkscreen", 8), fill=col)
    d.text((5, 15), l2, font=font("Silkscreen", 8), fill=(230, 230, 220))
    im.save(os.path.join(T, name + ".png"))
label("label_a", "SUBSTRAT A  TRAUMA", "J. MERCER  13 J.", (255, 110, 90))
label("label_b", "SUBSTRAT B  STABIL", "T. HALE  17 J.", (110, 255, 190))
for n in ["photo_family", "photo_swing"]:
    p = os.path.join(T, n + ".png")
    if not os.path.exists(p):
        im = Image.new("RGB", (64, 80), (70, 60, 50)); ImageDraw.Draw(im).rectangle((0, 0, 63, 79), outline=(30, 24, 20), width=4); im.save(p)
print("ok")
# eingeritzte Buchstaben auf Johns Pult
im = Image.new("RGBA", (48, 48), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.text((6, 10), "J + T", font=font("ReenieBeanie", 22), fill=(40, 26, 18, 255))
d.line((6, 36, 40, 34), fill=(40, 26, 18, 255))
im.save(os.path.join(T, "carve.png"))
# Fotos aus dem Spiel (dl/photo_*.png) -> Texturen
from PIL import ImageOps, ImageEnhance
def lift(im, gain=2.6):
    im = ImageEnhance.Brightness(im.convert("RGB")).enhance(gain)
    return ImageEnhance.Contrast(im).enhance(1.15)
D = os.path.join(ROOT, "dl")
if os.path.exists(os.path.join(D, "photo_face_john.png")):
    f = lift(Image.open(os.path.join(D, "photo_face_john.png")), 3.0).crop((24, 40, 104, 140))
    f.save(os.path.join(T, "face_john.png"))
    def framed(src, name, crop, size=(64, 80), tone=(1.0, 0.9, 0.72)):
        im = lift(Image.open(os.path.join(D, src)), 2.8).crop(crop).resize((size[0] - 12, size[1] - 12), Image.LANCZOS)
        g = ImageOps.grayscale(im)
        im = Image.blend(im, Image.merge("RGB", [g.point(lambda v, k=k: int(min(255, v * k))) for k in tone]), 0.6)
        out = Image.new("RGB", size, (58, 40, 28)); out.paste(im, (6, 6))
        d = ImageDraw.Draw(out); d.rectangle((0, 0, size[0] - 1, size[1] - 1), outline=(30, 20, 14)); d.rectangle((5, 5, size[0] - 6, size[1] - 6), outline=(200, 190, 160))
        out.save(os.path.join(T, name + ".png"))
    framed("photo_family.png", "photo_family", (10, 34, 118, 152))
    framed("photo_boys.png", "photo_swing", (0, 30, 128, 160))
    print("fotos ok")
# Gehirn als Sprite (schwarzer Rand = durchsichtig im additiven Shader)
import math, random
rr = random.Random(7)
W, H = 64, 48
br = Image.new("RGBA", (W, H), (0, 0, 0, 0)); px = br.load()
for y in range(H):
    for x in range(W):
        u = (x - 31.5) / 27.0; v = (y - 21.0) / 19.0
        inside = u * u + v * v < 1.0 - 0.12 * math.sin(u * 9.0) * (1 if v < 0 else 0.3)
        cer = ((x - 46) / 11.0) ** 2 + ((y - 37) / 7.0) ** 2 < 1.0
        stem = abs(x - 36) < 3 and 34 < y < 47
        if inside or cer or stem:
            fold = math.sin(x * 0.9 + math.sin(y * 0.7) * 2.2) * math.sin(y * 1.1 + math.cos(x * 0.5) * 1.8)
            shade = 0.62 + 0.3 * fold - 0.35 * (u * u + v * v) + rr.uniform(-0.05, 0.05)
            if cer: shade *= 0.8
            if stem and not inside and not cer: shade *= 0.6
            if abs(v + 0.02 * math.sin(x)) < 0.05 and inside and abs(u) < 0.8: shade *= 0.55
            shade = max(0.12, min(1.0, shade))
            px[x, y] = (int(235 * shade), int(160 * shade), int(160 * shade), 255)
br.save(os.path.join(T, "brain_sprite.png"))
