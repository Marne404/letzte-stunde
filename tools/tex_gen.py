#!/usr/bin/env python3
"""Erzeugt die Texturen, die es nicht als Foto gibt: Tafel, Tueren, Fenster, Spinde, Plakate, Schilder."""
import os, sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = os.path.join(ROOT, "assets", "textures")
F = os.path.join(ROOT, "assets", "fonts")
rnd = random.Random(1812)
nrng = np.random.default_rng(1812)

def font(name, size):
    return ImageFont.truetype(os.path.join(F, name), size)

CHALK = "Schoolbell-Regular.ttf"
MARK = "PermanentMarker-Regular.ttf"
TYPE = "SpecialElite-Regular.ttf"
HAND = "ReenieBeanie.ttf"
MONO = "ShareTechMono-Regular.ttf"
PIX = "VT323-Regular.ttf"
SERIF = "OldStandard-Regular.ttf"

def load(name):
    return Image.open(os.path.join(T, name + ".png")).convert("RGB")

def save(img, name, colors=0):
    if colors:
        if img.mode == "RGBA":
            a = img.getchannel("A").point(lambda v: 255 if v > 127 else 0)
            rgb = img.convert("RGB").quantize(colors, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
            img = Image.merge("RGBA", (*rgb.split(), a))
        else:
            img = img.convert("RGB").quantize(colors, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    img.save(os.path.join(T, name + ".png"))

def noise(w, h, scale=1.0, blur=0.0, lo=0, hi=255):
    a = nrng.random((max(1, int(h / scale)), max(1, int(w / scale))))
    im = Image.fromarray((lo + a * (hi - lo)).astype(np.uint8), "L").resize((w, h), Image.BILINEAR if scale > 1 else Image.NEAREST)
    if blur > 0:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    return im

def tile_noise(w, h, octaves=4):
    """Kachelbares Wolkenrauschen."""
    out = np.zeros((h, w))
    for o in range(octaves):
        n = 2 ** (o + 2)
        g = nrng.random((n, n))
        g = np.tile(g, (2, 2))
        im = Image.fromarray((g * 255).astype(np.uint8), "L").resize((w * 2, h * 2), Image.BICUBIC)
        out += np.asarray(im, dtype=float)[:h, :w] / 255.0 / (2 ** o)
    out -= out.min(); out /= out.max()
    return out

def grime(img, amount=0.25, scale=6):
    n = noise(img.width, img.height, scale, 1.5, 0, 255)
    dark = Image.new("RGB", img.size, (20, 18, 16))
    mask = n.point(lambda v: int(max(0, v - 120) * amount * 2))
    return Image.composite(dark, img, mask)

def rect(d, box, fill=None, outline=None, w=1):
    d.rectangle(box, fill=fill, outline=outline, width=w)

def text_c(d, cx, y, s, f, fill):
    bb = d.textbbox((0, 0), s, font=f)
    d.text((cx - (bb[2] - bb[0]) / 2 - bb[0], y), s, font=f, fill=fill)

# ---------------------------------------------------------------------------
def basics():
    save(Image.new("RGB", (8, 8), (255, 255, 255)), "white")
    c = tile_noise(128, 64, 4)
    c = np.clip((c - 0.45) * 2.6, 0, 1)
    save(Image.fromarray((c * 255).astype(np.uint8), "L").convert("RGB"), "clouds")
    g = Image.new("RGB", (32, 32), (0, 0, 0)); d = ImageDraw.Draw(g)
    d.line([(0, 0), (31, 0)], fill=(255, 255, 255)); d.line([(0, 0), (0, 31)], fill=(255, 255, 255))
    save(g, "grid")
    n = noise(64, 64, 1, 0.0, 0, 255)
    save(n.convert("RGB"), "tvnoise")
    # Lichthof
    gl = Image.new("L", (64, 64)); px = gl.load()
    for y in range(64):
        for x in range(64):
            r = math.hypot(x - 31.5, y - 31.5) / 32
            px[x, y] = int(255 * max(0, 1 - r) ** 2.2)
    save(Image.merge("RGBA", (gl, gl, gl, gl)), "glow")
    # schlichtes Metall
    m = noise(128, 128, 1, 0.0, 120, 150).convert("RGB")
    streak = noise(128, 4, 1, 0, 0, 255).resize((128, 128), Image.NEAREST).rotate(90)
    m = Image.blend(m, streak.convert("RGB"), 0.08)
    save(grime(m, 0.15), "metal", 16)
    # Schullinoleum gesprenkelt
    base = Image.new("RGB", (128, 128), (104, 112, 100))
    sp = nrng.random((128, 128)); arr = np.asarray(base).copy()
    arr[sp > 0.86] = (140, 146, 130); arr[sp < 0.1] = (70, 78, 72); arr[(sp > 0.5) & (sp < 0.53)] = (120, 100, 80)
    l = Image.fromarray(arr); d = ImageDraw.Draw(l)
    d.line([(0, 0), (127, 0)], fill=(60, 66, 60)); d.line([(0, 0), (0, 127)], fill=(60, 66, 60))
    save(grime(l, 0.2, 10), "lino_speck", 20)

def walls():
    # Schulwand: unten Oelsockel, oben Putz
    w = Image.new("RGB", (64, 128)); d = ImageDraw.Draw(w)
    rect(d, (0, 0, 63, 76), fill=(196, 188, 160)); rect(d, (0, 77, 63, 127), fill=(92, 118, 104))
    d.line([(0, 77), (63, 77)], fill=(50, 60, 52), width=2)
    n = noise(64, 128, 2, 1.0, 100, 156).convert("RGB")
    w = ImageChops.multiply(w, ImageEnhance.Brightness(n).enhance(1.9))
    d = ImageDraw.Draw(w); rect(d, (0, 120, 63, 127), fill=(48, 48, 44))
    save(grime(w, 0.3, 8), "schoolwall", 24)
    # Holzverschalung weiss
    s = Image.new("RGB", (64, 64), (190, 188, 178)); d = ImageDraw.Draw(s)
    for y in range(0, 64, 8):
        d.line([(0, y + 7), (63, y + 7)], fill=(96, 94, 88)); d.line([(0, y), (63, y)], fill=(214, 212, 204))
    save(grime(ImageChops.multiply(s, noise(64, 64, 1, 0.5, 215, 255).convert("RGB")), 0.3, 5), "siding", 16)
    # Tapeten
    wp = Image.new("RGB", (64, 64), (168, 148, 104)); d = ImageDraw.Draw(wp)
    for x in range(0, 64, 16):
        rect(d, (x, 0, x + 3, 63), fill=(140, 118, 80))
        for y in (8, 40):
            d.ellipse((x + 6, y, x + 13, y + 9), outline=(122, 98, 62)); d.line([(x + 9, y + 9), (x + 9, y + 18)], fill=(122, 98, 62))
            d.point((x + 9, y + 4), fill=(196, 170, 110))
    save(grime(ImageChops.multiply(wp, noise(64, 64, 2, 1, 210, 255).convert("RGB")), 0.35, 7), "wallpaper", 16)
    wp = Image.new("RGB", (64, 64), (104, 122, 104)); d = ImageDraw.Draw(wp)
    for x in range(0, 64, 8):
        d.line([(x, 0), (x, 63)], fill=(86, 104, 88))
    for i in range(0, 64, 32):
        for j in range(0, 64, 32):
            d.polygon([(i + 16, j + 6), (i + 22, j + 16), (i + 16, j + 26), (i + 10, j + 16)], outline=(132, 148, 120))
    save(grime(wp, 0.35, 7), "wallpaper2", 16)
    # Hecke + Laub
    h = tile_noise(64, 64, 4)
    arr = np.zeros((64, 64, 3), dtype=np.uint8)
    arr[..., 0] = 18 + h * 40; arr[..., 1] = 34 + h * 62; arr[..., 2] = 16 + h * 26
    sp = nrng.random((64, 64)); arr[sp > 0.9] = (70, 104, 44); arr[sp < 0.12] = (8, 14, 8)
    save(Image.fromarray(arr), "hedge", 16)
    lv = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(lv)
    for _ in range(170):
        x = rnd.randrange(64); y = rnd.randrange(64); r = rnd.randrange(2, 6)
        g = rnd.randrange(50, 110)
        d.ellipse((x - r, y - r // 2, x + r, y + r // 2 + 1), fill=(g // 2, g, g // 3, 255))
    save(lv, "leaves", 12)
    lv = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(lv)
    for _ in range(140):
        x = rnd.randrange(64); y = rnd.randrange(64); r = rnd.randrange(2, 6)
        g = rnd.randrange(90, 160)
        d.ellipse((x - r, y - r // 2, x + r, y + r // 2 + 1), fill=(g // 2 + 30, g, g // 3, 255))
    save(lv, "leaves_summer", 12)
    cl = Image.new("RGBA", (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(cl)
    for i in range(-32, 64, 8):
        d.line([(i, 0), (i + 32, 32)], fill=(150, 154, 150, 255)); d.line([(i + 32, 0), (i, 32)], fill=(110, 114, 112, 255))
    save(cl, "chainlink")
    # Vorhang
    cu = Image.new("RGB", (32, 64), (150, 110, 80)); d = ImageDraw.Draw(cu)
    for x in range(0, 32, 4):
        d.line([(x, 0), (x, 63)], fill=(104, 74, 54)); d.line([(x + 1, 0), (x + 1, 63)], fill=(176, 134, 100))
    save(cu, "curtain", 8)

def locker_tex():
    l = Image.new("RGB", (32, 128), (88, 112, 126)); d = ImageDraw.Draw(l)
    rect(d, (0, 0, 31, 127), outline=(44, 58, 66), w=1)
    rect(d, (2, 2, 29, 125), outline=(116, 140, 152))
    for y in range(12, 30, 4):
        d.line([(8, y), (23, y)], fill=(40, 52, 60)); d.line([(8, y + 1), (23, y + 1)], fill=(126, 150, 160))
    for y in range(100, 116, 4):
        d.line([(8, y), (23, y)], fill=(40, 52, 60)); d.line([(8, y + 1), (23, y + 1)], fill=(126, 150, 160))
    rect(d, (24, 60, 27, 70), fill=(190, 190, 184)); rect(d, (25, 66, 26, 69), fill=(30, 30, 30))
    rect(d, (10, 36, 21, 41), fill=(214, 210, 190))
    save(grime(ImageChops.multiply(l, noise(32, 128, 1, 0.5, 220, 255).convert("RGB")), 0.4, 6), "locker", 16)

def board(name, lines, col=(226, 228, 216), extra=None):
    b = Image.new("RGB", (512, 256), (30, 52, 42))
    sm = noise(512, 256, 16, 6, 0, 255)
    b = Image.composite(Image.new("RGB", b.size, (58, 82, 70)), b, sm.point(lambda v: max(0, v - 110)))
    d = ImageDraw.Draw(b)
    for (x, y, s, size) in lines:
        f = font(CHALK, size)
        d.text((x, y), s, font=f, fill=col)
    if extra:
        extra(d)
    b = b.filter(ImageFilter.GaussianBlur(0.6))
    dust = noise(512, 256, 1, 0, 0, 255).point(lambda v: 255 if v > 150 else 0)
    b = Image.composite(b, Image.new("RGB", b.size, (30, 52, 42)), dust.point(lambda v: 255 - v // 4))
    b = b.resize((256, 128), Image.LANCZOS)
    d = ImageDraw.Draw(b); rect(d, (0, 0, 255, 127), outline=(110, 84, 50), w=3); rect(d, (0, 121, 255, 127), fill=(120, 92, 56))
    save(b, name, 24)

def boards():
    board("board_a", [(24, 14, "Fr., 18.12.", 30), (300, 14, "Ethik  ·  6. Std.", 30), (40, 76, "Was macht einen", 46), (40, 124, "Menschen aus?", 46), (40, 196, "HA:  S. 112, Nr. 3 – 5", 28)])
    def ul(d):
        d.line([(40, 176), (330, 180)], fill=(226, 228, 216), width=3); d.line([(44, 184), (326, 187)], fill=(226, 228, 216), width=2)
    board("board_b", [(24, 14, "Fr., 18.12.", 30), (300, 14, "Ethik  ·  6. Std.", 30), (40, 76, "Was macht einen", 46), (40, 124, "Menschen aus?", 46), (270, 200, "… und was fehlt ihm?", 26)], extra=ul)
    def scr(d):
        for i in range(26):
            x = rnd.randrange(10, 420); y = rnd.randrange(10, 220)
            d.text((x, y), rnd.choice(["John", "JOHN", "John?", "wo ist John", "J."]), font=font(CHALK, rnd.choice([18, 22, 28, 36])), fill=(226, 228, 216))
    board("board_c", [(24, 14, "Fr., 18.12.", 30), (300, 14, "Fr., 18.12.", 30), (60, 90, "ERINNERST DU DICH", 44)], extra=scr)
    board("board_d", [(24, 14, "Fr., 18.12.", 30), (56, 70, "Zwei Gehirne.", 52), (56, 132, "Ein Mensch.", 52), (240, 206, "— Dr. Hale", 26)])
    board("board_e", [(24, 14, "Fr., 18.12.", 30), (300, 14, "Ethik  ·  6. Std.", 30), (40, 76, "Was macht einen", 46), (40, 124, "Menschen aus?", 46), (60, 192, "Dass er vergisst.", 34)])

def door(name, col, panel, handle=(180, 160, 90), window=None, kick=False, size=(64, 128)):
    w, h = size
    im = Image.new("RGB", size, col); d = ImageDraw.Draw(im)
    dark = tuple(int(c * 0.6) for c in col); light = tuple(min(255, int(c * 1.25)) for c in col)
    rect(d, (0, 0, w - 1, h - 1), outline=dark, w=2)
    if panel:
        for (a, b2, c2, e) in panel:
            rect(d, (a, b2, c2, e), outline=dark); d.line([(a + 1, e - 1), (c2 - 1, e - 1)], fill=light); d.line([(c2 - 1, b2 + 1), (c2 - 1, e - 1)], fill=light)
    if window:
        a, b2, c2, e = window[:4]
        rect(d, (a, b2, c2, e), fill=window[4], outline=(30, 30, 30))
        d.line([(a + 2, e - 2), (c2 - 2, b2 + 2)], fill=tuple(min(255, v + 40) for v in window[4]))
    if kick:
        rect(d, (4, h - 22, w - 5, h - 4), fill=(120, 124, 124), outline=(70, 72, 72))
    rect(d, (w - 12, h // 2 - 2, w - 6, h // 2 + 1), fill=handle); rect(d, (w - 11, h // 2 + 4, w - 9, h // 2 + 8), fill=(30, 28, 20))
    im = ImageChops.multiply(im, noise(w, h, 1, 0.6, 205, 255).convert("RGB"))
    save(grime(im, 0.3, 6), name, 20)

def doors():
    door("door_class", (92, 116, 132), None, window=(40, 18, 56, 60, (40, 50, 58)), kick=True)
    door("door_class_dark", (92, 116, 132), None, window=(40, 18, 56, 60, (12, 14, 18)), kick=True)
    door("door_front", (58, 76, 56), [(8, 44, 28, 80), (36, 44, 56, 80), (8, 88, 28, 120), (36, 88, 56, 120)], window=(18, 10, 46, 34, (70, 60, 40)))
    door("door_int", (196, 190, 172), [(8, 8, 56, 56), (8, 66, 56, 120)])
    door("door_int_dark", (132, 110, 84), [(8, 8, 56, 56), (8, 66, 56, 120)])
    # Schulausgang: Doppeltuer mit Glas
    e = Image.new("RGB", (128, 128), (70, 76, 80)); d = ImageDraw.Draw(e)
    for x0 in (4, 66):
        rect(d, (x0, 4, x0 + 57, 123), outline=(30, 34, 36), w=2)
        rect(d, (x0 + 6, 10, x0 + 51, 78), fill=(150, 96, 70), outline=(24, 26, 28))
        for yy in range(12, 78, 6):
            d.line([(x0 + 7, yy), (x0 + 50, yy)], fill=(170 - yy, 104 - yy // 2, 72))
        d.line([(x0 + 28, 10), (x0 + 28, 78)], fill=(40, 44, 46))
        rect(d, (x0 + 4, 88, x0 + 53, 92), fill=(176, 178, 176))
    save(grime(e, 0.25, 6), "door_exit", 24)
    g = Image.new("RGB", (128, 64), (176, 172, 160)); d = ImageDraw.Draw(g)
    for y in range(0, 64, 16):
        rect(d, (2, y + 1, 125, y + 14), outline=(110, 108, 100)); d.line([(3, y + 13), (124, y + 13)], fill=(206, 202, 190))
    save(grime(g, 0.4, 6), "garage_door", 16)

def window(name, glass, frame=(214, 210, 198), curtain=None, glow=None, cross=True):
    im = Image.new("RGB", (64, 64), glass); d = ImageDraw.Draw(im)
    if glow:
        for y in range(64):
            for x in range(64):
                r = math.hypot(x - 32, y - 40) / 46
                c = tuple(int(glass[i] * (1 - r * 0.55) + glow[i] * max(0, 0.5 - r)) for i in range(3))
                im.putpixel((x, y), tuple(max(0, min(255, v)) for v in c))
        d = ImageDraw.Draw(im)
    else:
        d.polygon([(6, 58), (30, 6), (40, 6), (16, 58)], fill=tuple(min(255, v + 16) for v in glass))
    if curtain:
        rect(d, (4, 4, 18, 60), fill=curtain); rect(d, (46, 4, 60, 60), fill=curtain)
        for x in (8, 13, 50, 55):
            d.line([(x, 4), (x, 60)], fill=tuple(int(v * 0.7) for v in curtain))
    rect(d, (0, 0, 63, 63), outline=frame, w=4)
    if cross:
        rect(d, (30, 0, 33, 63), fill=frame); rect(d, (0, 30, 63, 33), fill=frame)
    d.line([(0, 62), (63, 62)], fill=tuple(int(v * 0.6) for v in frame)); d.line([(0, 63), (63, 63)], fill=tuple(int(v * 0.5) for v in frame))
    save(im, name, 16)

def windows():
    window("window_dark", (22, 28, 40))
    window("window_lit", (232, 180, 96), curtain=(176, 120, 70), glow=(255, 236, 170))
    window("window_lit2", (214, 150, 80), curtain=(120, 80, 60), glow=(255, 220, 150))
    window("window_tv", (60, 96, 150), glow=(170, 210, 255))
    window("window_school", (30, 38, 50), frame=(150, 150, 146), cross=False)
    window("window_school_lit", (196, 206, 180), frame=(150, 150, 146), glow=(240, 250, 220), cross=False)

def signs():
    def sign(name, text, size, bg, fg, f=PIX, fs=16, border=None):
        im = Image.new("RGB", size, bg); d = ImageDraw.Draw(im)
        if border: rect(d, (0, 0, size[0] - 1, size[1] - 1), outline=border, w=2)
        ft = font(f, fs)
        bb = d.textbbox((0, 0), text, font=ft)
        d.text(((size[0] - (bb[2] - bb[0])) / 2 - bb[0], (size[1] - (bb[3] - bb[1])) / 2 - bb[1]), text, font=ft, fill=fg)
        save(im, name)
    sign("sign_birkenweg", "Birkenweg", (128, 32), (24, 44, 110), (236, 236, 230), SERIF, 20, (236, 236, 230))
    sign("sign_schulstr", "Schulstraße", (128, 32), (24, 44, 110), (236, 236, 230), SERIF, 20, (236, 236, 230))
    sign("sign_ausgang", "AUSGANG", (64, 24), (16, 120, 60), (240, 250, 240), PIX, 16)
    sign("sign_17", "17", (32, 32), (30, 30, 30), (220, 200, 130), SERIF, 24)
    sign("sign_mercer", "MERCER", (64, 16), (176, 160, 110), (30, 26, 16), PIX, 16, (90, 76, 40))
    sign("sign_2b", "2.14   9b", (64, 24), (220, 220, 210), (20, 20, 20), PIX, 16, (60, 60, 60))
    sign("sign_school", "GESAMTSCHULE NORDFELD", (256, 32), (60, 62, 66), (220, 220, 214), PIX, 22)
    sign("sign_dead", "Sackgasse", (64, 32), (236, 236, 230), (20, 20, 20), PIX, 14, (20, 20, 20))
    sign("sign_plate", "NF·JM 1812", (64, 16), (236, 236, 230), (16, 16, 16), PIX, 14, (16, 16, 16))
    # Uhr 16:10
    c = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(c)
    d.ellipse((1, 1, 62, 62), fill=(236, 234, 222, 255), outline=(30, 30, 30, 255), width=3)
    for i in range(12):
        a = i * math.pi / 6
        d.line([(32 + 24 * math.sin(a), 32 - 24 * math.cos(a)), (32 + 28 * math.sin(a), 32 - 28 * math.cos(a))], fill=(20, 20, 20, 255), width=2)
    ah = (4 + 10 / 60) * math.pi / 6; am = 10 * math.pi / 30
    d.line([(32, 32), (32 + 14 * math.sin(ah), 32 - 14 * math.cos(ah))], fill=(10, 10, 10, 255), width=3)
    d.line([(32, 32), (32 + 22 * math.sin(am), 32 - 22 * math.cos(am))], fill=(10, 10, 10, 255), width=2)
    save(c, "clock")
    # Fahrbahnmarkierung
    r = load("asphalt"); d = ImageDraw.Draw(r)
    rect(d, (58, 0, 69, 70), fill=(190, 188, 176))
    save(grime(r, 0.4, 5), "asphalt_line", 24)
    # Kanaldeckel
    m = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(m)
    d.ellipse((2, 2, 61, 61), fill=(52, 50, 48, 255), outline=(24, 24, 24, 255), width=2)
    for i in range(10, 56, 8):
        d.line([(i, 14), (i, 50)], fill=(80, 78, 74, 255))
    save(m, "manhole")

def paper(w, h, tone=(226, 218, 196)):
    p = Image.new("RGB", (w, h), tone)
    return ImageChops.multiply(p, noise(w, h, 3, 1.2, 222, 255).convert("RGB"))

def posters():
    p = paper(128, 180, (220, 214, 190)); d = ImageDraw.Draw(p)
    text_c(d, 64, 6, "KLASSENREGELN", font(MARK, 13), (120, 30, 30))
    for i, s in enumerate(["1. Wir hören zu.", "2. Wir bleiben sitzen.", "3. Wir gehen direkt", "    nach Hause.", "4. Wir sehen uns", "    nicht um.", "5. Wir vergessen", "    nichts."]):
        d.text((10, 30 + i * 17), s, font=font(HAND, 19), fill=(30, 30, 50))
    save(p.resize((96, 135), Image.LANCZOS), "poster_rules", 24)
    p = paper(128, 180, (228, 226, 214)); d = ImageDraw.Draw(p)
    rect(d, (0, 0, 127, 30), fill=(170, 30, 30)); text_c(d, 64, 6, "IM BRANDFALL", font(PIX, 22), (250, 240, 230))
    for i, s in enumerate(["Ruhe bewahren", "Fenster schließen", "Sammelplatz: Hof", "Nicht zurückgehen"]):
        d.text((10, 44 + i * 26), "▸ " + s, font=font(PIX, 16), fill=(30, 30, 30))
    save(p.resize((96, 135), Image.LANCZOS), "poster_fire", 16)
    p = paper(128, 180, (40, 50, 90)); d = ImageDraw.Draw(p)
    text_c(d, 64, 14, "WINTER", font(MARK, 26), (240, 236, 210)); text_c(d, 64, 44, "KONZERT", font(MARK, 26), (240, 236, 210))
    text_c(d, 64, 96, "20. Dezember", font(PIX, 20), (250, 220, 130)); text_c(d, 64, 120, "Aula  ·  18 Uhr", font(PIX, 18), (220, 220, 230))
    for _ in range(40):
        d.point((rnd.randrange(128), rnd.randrange(180)), fill=(250, 250, 250))
    save(p.resize((96, 135), Image.LANCZOS), "poster_concert", 16)
    # Projektplakat (Hinweis auf das Projekt)
    p = paper(128, 180, (214, 222, 226)); d = ImageDraw.Draw(p)
    text_c(d, 64, 8, "PROJEKT ARCHE", font(PIX, 22), (20, 40, 80))
    d.ellipse((34, 40, 94, 100), outline=(20, 40, 80), width=2); d.arc((20, 56, 108, 84), 0, 360, fill=(20, 40, 80))
    text_c(d, 64, 110, "Der Mensch von morgen.", font(PIX, 14), (20, 40, 80))
    text_c(d, 64, 132, "Vortrag: Dr. A. Hale", font(PIX, 14), (60, 60, 60)); text_c(d, 64, 150, "Dr. J. Mercer", font(PIX, 14), (60, 60, 60))
    save(p.resize((96, 135), Image.LANCZOS), "poster_arche", 16)
    # Kork
    k = noise(64, 64, 1, 0.4, 110, 170).convert("RGB")
    k = ImageChops.multiply(k, Image.new("RGB", (64, 64), (230, 180, 120)))
    save(k, "cork", 12)

def missing(face_path=None):
    for name, glitch in (("missing", False), ("missing_glitch", True)):
        p = paper(256, 360, (232, 228, 214)); d = ImageDraw.Draw(p)
        rect(d, (0, 0, 255, 54), fill=(20, 20, 20)); text_c(d, 128, 4, "VERMISST", font(MARK, 40), (236, 230, 214))
        rect(d, (58, 66, 198, 216), fill=(70, 72, 76), outline=(20, 20, 20), w=2)
        if face_path and os.path.exists(face_path):
            f = Image.open(face_path).convert("RGB").resize((136, 146), Image.LANCZOS)
            f = ImageEnhance.Color(f).enhance(0.0); f = ImageEnhance.Contrast(f).enhance(1.4)
            p.paste(f, (60, 68))
        else:
            d.ellipse((98, 92, 158, 162), fill=(40, 42, 46)); d.pieslice((70, 160, 186, 290), 180, 360, fill=(40, 42, 46))
        d = ImageDraw.Draw(p)
        nm = "JOHN MERCER" if not glitch else "TH0MAS HALE"
        text_c(d, 128, 224, nm, font(TYPE, 26), (16, 16, 16))
        text_c(d, 128, 256, "13 Jahre  ·  1,58 m  ·  blaue Weste", font(TYPE, 12), (30, 30, 30))
        text_c(d, 128, 276, "Zuletzt gesehen am 18.12.", font(TYPE, 14), (30, 30, 30))
        text_c(d, 128, 294, "auf dem Heimweg von der Schule.", font(TYPE, 14), (30, 30, 30))
        text_c(d, 128, 324, "Hinweise bitte an die Polizei Nordfeld", font(TYPE, 11), (60, 60, 60))
        if glitch:
            arr = np.asarray(p).copy()
            for _ in range(14):
                y = rnd.randrange(60, 340); hh = rnd.randrange(2, 9); sh = rnd.randrange(-40, 40)
                arr[y:y + hh] = np.roll(arr[y:y + hh], sh, axis=1)
            p = Image.fromarray(arr)
        save(p.resize((128, 180), Image.LANCZOS), name, 20)
        if not glitch:
            save(p, "missing_big")

def note():
    p = paper(512, 640, (232, 226, 204)); d = ImageDraw.Draw(p)
    for y in range(70, 620, 34):
        d.line([(30, y), (482, y)], fill=(170, 186, 204))
    d.line([(64, 0), (64, 640)], fill=(214, 150, 150))
    lines = ["Thomas,", "", "ich darf nicht mehr mit dir reden.", "Papa sagt, dein Vater ist gefährlich.", "Er sagt, ich soll so tun,", "als würde ich dich nicht kennen.", "", "Ich weiß, dass du nichts dafür kannst.", "Es tut mir leid.", "", "Wenn das alles vorbei ist,", "treffen wir uns bei der Schaukel.", "", "                                       — J."]
    f = font(HAND, 40)
    for i, s in enumerate(lines):
        d.text((78, 38 + i * 34 + rnd.randrange(-2, 3)), s, font=f, fill=(34, 40, 96))
    save(p, "note_john")
    save(p.resize((64, 80), Image.LANCZOS), "note_small", 12)
    # Heft auf dem Pult
    h = Image.new("RGB", (64, 80), (40, 70, 120)); d = ImageDraw.Draw(h)
    rect(d, (8, 12, 55, 40), fill=(232, 228, 214)); d.text((11, 13), "Thomas Hale", font=font(HAND, 13), fill=(20, 20, 40)); d.text((11, 25), "Ethik  9b", font=font(HAND, 13), fill=(20, 20, 40))
    save(h, "notebook", 12)

def space():
    # ertrunkene Erde
    n = tile_noise(128, 64, 5)
    arr = np.zeros((64, 128, 3), dtype=np.uint8)
    arr[..., 0] = 14 + n * 30; arr[..., 1] = 34 + n * 50; arr[..., 2] = 70 + n * 70
    cl = tile_noise(128, 64, 5)
    m = cl > 0.62
    arr[m] = (170, 178, 184)
    arr[(cl > 0.56) & ~m] = (96, 112, 132)
    save(Image.fromarray(arr), "earth", 20)
    b = tile_noise(64, 64, 5)
    arr = np.zeros((64, 64, 3), dtype=np.uint8)
    ridge = np.abs(np.sin(b * 28))
    arr[..., 0] = 150 + ridge * 70; arr[..., 1] = 104 + ridge * 60; arr[..., 2] = 110 + ridge * 56
    save(Image.fromarray(arr), "brain", 12)
    def screen(name, lines, col=(110, 255, 170), size=(256, 160), fs=14):
        s = Image.new("RGB", size, (4, 14, 10)); d = ImageDraw.Draw(s)
        for i, t in enumerate(lines):
            d.text((8, 6 + i * (fs + 2)), t, font=font(MONO, fs), fill=col)
        for y in range(0, size[1], 2):
            d.line([(0, y), (size[0], y)], fill=(0, 6, 4))
        save(s, name)
    screen("screen_a", ["ARCHE-7  //  SUBSTRAT A", "ID: MERCER, J.   ALTER: 13", "ROLLE: TRAUMA-KERN", "QUELLE: ERINNERUNG 18.12.", "ZUGRIFFE: 48 219", "STATUS: STABIL (GEBUNDEN)"])
    screen("screen_b", ["ARCHE-7  //  SUBSTRAT B", "ID: HALE, T.     ALTER: 17", "ROLLE: STABILISATOR", "BEWUSSTSEIN: AKTIV", "TRAUER-INDEX: 0.00", "STATUS: REIN"])
    screen("screen_b2", ["ARCHE-7  //  SUBSTRAT B", "ID: HALE, T.     ALTER: 17", "ROLLE: STABILISATOR", "BEWUSSTSEIN: AKTIV", "TRAUER-INDEX: 0.94  !!", "STATUS: KONTAMINIERT"], col=(255, 150, 90))
    screen("screen_c", ["ERDE  //  OBERFLÄCHE", "LAND: 0.0 %", "ÜBERLEBENDE (BIOLOGISCH): 1", "ÜBERLEBENDE (SUBSTRAT): 2", "", "ZIEL: SYNTHESE  A + B", "      \"DER FERTIGE MENSCH\""])
    screen("screen_d", ["DURCHLAUF 048 219", "ABWEICHUNG ERKANNT", "SUBSTRAT B ERINNERT SICH", "", "> NEUSTART EMPFOHLEN"], col=(255, 150, 90))
    # Tankglas
    g = Image.new("RGBA", (32, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(g)
    for y in range(64):
        v = int(30 + 40 * (y / 64))
        d.line([(0, y), (31, y)], fill=(v // 3, v, v, 255))
    for x in (5, 6, 25):
        d.line([(x, 0), (x, 63)], fill=(60, 110, 110, 255))
    save(g, "tank_glass")

if __name__ == "__main__":
    jobs = {"basics": basics, "walls": walls, "locker": locker_tex, "boards": boards, "doors": doors, "windows": windows,
            "signs": signs, "posters": posters, "missing": lambda: missing(os.path.join(ROOT, "assets", "textures", "face_john.png")),
            "note": note, "space": space}
    only = sys.argv[1:]
    for k, fn in jobs.items():
        if not only or k in only:
            fn(); print("tex", k)
