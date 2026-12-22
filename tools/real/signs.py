#!/usr/bin/env python3
"""Hochaufloesende Fassungen der Schilder, Tafeln, Plakate und Zettel (gleicher Text wie tools/tex_gen.py)."""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance, ImageChops, ImageOps
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
T = os.path.join(R, "assets", "textures"); F = os.path.join(R, "assets", "fonts"); O = os.path.join(R, "assets", "real", "tex")
os.makedirs(O, exist_ok=True)
rnd = random.Random(1812); rng = np.random.default_rng(1812)
SANS = "/usr/share/fonts/liberation/LiberationSans-Bold.ttf"; SANSR = "/usr/share/fonts/liberation/LiberationSans-Regular.ttf"
NARROW = "/usr/share/fonts/liberation/LiberationSans-Bold.ttf"
CHALK, MARK, TYPE, HAND, MONO, SERIF = "Schoolbell-Regular.ttf", "PermanentMarker-Regular.ttf", "SpecialElite-Regular.ttf", "ReenieBeanie.ttf", "ShareTechMono-Regular.ttf", "OldStandard-Regular.ttf"
def font(n, s): return ImageFont.truetype(n if n.startswith("/") else os.path.join(F, n), int(s))
def fbm(w, h, base=4, octv=6, gain=0.55):
    out = np.zeros((h, w)); a = 1.0
    for o in range(octv):
        n = base * 2 ** o
        g = Image.fromarray((rng.random((max(2, n * h // max(w, h) + 1), max(2, n * w // max(w, h) + 1))) * 255).astype(np.uint8))
        out += a * np.asarray(g.resize((w, h), Image.BICUBIC), float) / 255; a *= gain
    out -= out.min(); return out / out.max()
def arr(im): return np.asarray(im.convert("RGB"), float) / 255
def img(a): return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
def save(im, n):
    im.save(os.path.join(O, n + ".png")); print(n, im.size)
def tc(d, cx, y, s, f, fill):
    b = d.textbbox((0, 0), s, font=f); d.text((cx - (b[2] - b[0]) / 2 - b[0], y), s, font=f, fill=fill)
def worn_paper(p, fold=True, stain=0.35, edge=0.25):
    a = arr(p); h, w = a.shape[:2]
    n = fbm(w, h, 3, 7); a *= (1 - stain * 0.35 * n)[..., None]
    a[..., 2] *= 1 - 0.18 * n; a[..., 1] *= 1 - 0.06 * n
    y, x = np.mgrid[0:h, 0:w]
    e = np.minimum(np.minimum(x, w - x) / w, np.minimum(y, h - y) / h); a *= (1 - edge * np.exp(-e * 40))[..., None]
    if fold:
        for k in (0.5,):
            for d0, L in ((np.abs(y - h * k), h), (np.abs(x - w * k), w)):
                a *= (1 - 0.16 * np.exp(-(d0 / (L * 0.003)) ** 2))[..., None]; a += (0.05 * np.exp(-((d0 - L * 0.006) / (L * 0.004)) ** 2))[..., None]
    a += (rng.random((h, w, 1)) - 0.5) * 0.035
    return img(a)

def board(name, lines, extra=None, S=4):
    W, H = 512 * S, 256 * S
    # Tafelgrund mit Wischspuren
    n = fbm(W, H, 3, 7); sw = np.asarray(Image.fromarray((rng.random((H // 6, W // 90)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC).rotate(7, resample=Image.BICUBIC), float) / 255
    base = np.array([0.075, 0.125, 0.105])[None, None] * (0.85 + 0.35 * n[..., None]) + (0.075 * sw * n)[..., None] * np.array([1, 1.04, 1.0])
    ink = Image.new("L", (W, H), 0); d = ImageDraw.Draw(ink)
    for (x, y, s, size) in lines:
        cx = x * S
        for ch in s:       # leicht unruhige Handschrift
            f = font(CHALK, size * S * rnd.uniform(0.97, 1.04)); d.text((cx, y * S + rnd.uniform(-2, 2) * S * 0.5), ch, font=f, fill=235); cx += d.textlength(ch, font=font(CHALK, size * S))
    if extra: extra(d, S)
    k = np.asarray(ink.filter(ImageFilter.GaussianBlur(S * 0.22)), float) / 255
    grain = np.asarray(Image.fromarray((rng.random((H // 2, W // 2)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), float) / 255
    k2 = np.clip(k * 1.5 - 0.72 * grain ** 1.4, 0, 1)
    halo = np.asarray(ink.filter(ImageFilter.GaussianBlur(S * 5)), float) / 255
    a = base + halo[..., None] * 0.05; a = a * (1 - k2[..., None]) + k2[..., None] * np.array([0.84, 0.84, 0.79])
    im = img(a); d = ImageDraw.Draw(im); b = 5 * S
    for i in range(b):
        t = i / b; c = tuple(int(v * (0.55 + 0.45 * math.sin(t * math.pi))) for v in (128, 98, 62)); d.rectangle((i, i, W - 1 - i, H - 1 - i), outline=c)
    save(im, name)
def boards():
    D = (24, 14, "Fr., 18.12.", 30); E = (300, 14, "Ethik  ·  6. Std.", 30); Q = [(40, 76, "Was macht einen", 46), (40, 124, "Menschen aus?", 46)]
    board("board_a", [D, E] + Q + [(40, 196, "HA:  S. 112, Nr. 3 – 5", 28)])
    def ul(d, S): d.line([(40 * S, 176 * S), (330 * S, 180 * S)], fill=235, width=2 * S); d.line([(44 * S, 184 * S), (326 * S, 187 * S)], fill=225, width=2 * S)
    board("board_b", [D, E] + Q + [(270, 200, "… und was fehlt ihm?", 26)], ul)
    def scr(d, S):
        for i in range(26): d.text((rnd.randrange(10, 420) * S, rnd.randrange(10, 220) * S), rnd.choice(["John", "JOHN", "John?", "wo ist John", "J."]), font=font(CHALK, rnd.choice([18, 22, 28, 36]) * S), fill=rnd.randrange(150, 240))
    board("board_c", [D, (300, 14, "Fr., 18.12.", 30), (60, 90, "ERINNERST DU DICH", 44)], scr)
    board("board_d", [D, (56, 70, "Zwei Gehirne.", 52), (56, 132, "Ein Mensch.", 52), (240, 206, "— Dr. Hale", 26)])
    board("board_e", [D, E] + Q + [(60, 192, "Dass er vergisst.", 34)])

def sign(name, text, w, h, bg, fg, f, fs, border=None, dirt=0.45, r=0):
    im = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(im)
    if border: d.rounded_rectangle((h * .05, h * .05, w - h * .05, h - h * .05), radius=int(h * .1), outline=border, width=max(2, int(h * .045)))
    ft = font(f, fs); b = d.textbbox((0, 0), text, font=ft); d.text(((w - b[2] + b[0]) / 2 - b[0], (h - b[3] + b[1]) / 2 - b[1]), text, font=ft, fill=fg)
    a = arr(im); n = fbm(w, h, 3, 7); st = np.asarray(Image.fromarray((rng.random((2, w // 6)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    y = np.linspace(0, 1, h)[:, None]
    a *= (1 - dirt * (0.45 * n + 0.35 * st * (1 - y)))[..., None]; m = (n > 0.8)[..., None] * 0.35 * dirt; a = a * (1 - m) + m * np.array([.32, .2, .12])
    save(img(a), name)
def signs():
    B = (24, 44, 104); W = (226, 226, 218)
    sign("sign_birkenweg", "Birkenweg", 1024, 256, B, W, SANS, 140, W); sign("sign_schulstr", "Schulstraße", 1024, 256, B, W, SANS, 140, W)
    sign("sign_17", "17", 256, 256, (28, 44, 88), (232, 230, 216), SERIF, 190, (232, 230, 216)); sign("sign_mercer", "MERCER", 512, 128, (150, 128, 78), (28, 22, 12), SERIF, 78, (80, 64, 34))
    sign("sign_2b", "2.14   9b", 512, 192, (208, 206, 196), (28, 28, 30), SANSR, 88, (110, 110, 108), 0.2)
    sign("sign_school", "GESAMTSCHULE NORDFELD", 2048, 256, (58, 60, 63), (206, 206, 198), SANS, 140, None, 0.7); sign("sign_dead", "Sackgasse", 512, 256, (222, 222, 214), (20, 20, 20), SANS, 92, (24, 24, 24))
    sign("sign_plate", "NF·JM 1812", 512, 128, (222, 222, 214), (16, 16, 16), SANS, 82, (16, 16, 16), 0.6)
    im = Image.new("RGB", (512, 192), (8, 96, 48)); d = ImageDraw.Draw(im); tc(d, 330, 58, "AUSGANG", font(SANS, 58), (232, 250, 236))
    d.rectangle((26, 34, 118, 160), fill=(232, 250, 236)); d.rectangle((40, 46, 104, 160), fill=(8, 96, 48)); d.ellipse((66, 56, 84, 74), fill=(232, 250, 236)); d.line([(75, 76), (66, 112), (52, 146)], fill=(232, 250, 236), width=11); d.line([(66, 112), (88, 124), (86, 150)], fill=(232, 250, 236), width=11); d.line([(54, 96), (74, 82), (96, 98)], fill=(232, 250, 236), width=9)
    save(im, "sign_ausgang")
    # Wanduhr 16:10
    S = 512; im = Image.new("RGBA", (S * 2, S * 2)); d = ImageDraw.Draw(im); c = S
    d.ellipse((4, 4, 2 * S - 4, 2 * S - 4), fill=(38, 38, 40, 255)); d.ellipse((44, 44, 2 * S - 44, 2 * S - 44), fill=(222, 219, 206, 255))
    for i in range(60):
        a = i * math.pi / 30; r0 = 370 if i % 5 == 0 else 415; d.line([(c + r0 * math.sin(a), c - r0 * math.cos(a)), (c + 440 * math.sin(a), c - 440 * math.cos(a))], fill=(24, 24, 24, 255), width=20 if i % 5 == 0 else 6)
    for i in range(1, 13):
        a = i * math.pi / 6; f = font(SANSR, 92); b = d.textbbox((0, 0), str(i), font=f); d.text((c + 305 * math.sin(a) - (b[0] + b[2]) / 2, c - 305 * math.cos(a) - (b[1] + b[3]) / 2), str(i), font=f, fill=(24, 24, 24, 255))
    for a, L, w in (((4 + 10 / 60) * math.pi / 6, 230, 34), (10 * math.pi / 30, 390, 22)): d.line([(c - 50 * math.sin(a), c + 50 * math.cos(a)), (c + L * math.sin(a), c - L * math.cos(a))], fill=(16, 16, 16, 255), width=w)
    d.ellipse((c - 26, c - 26, c + 26, c + 26), fill=(16, 16, 16, 255)); save(im.resize((512, 512), Image.LANCZOS), "clock")

def posters():
    W, H = 768, 1080; k = 6
    p = Image.new("RGB", (W, H), (218, 211, 186)); d = ImageDraw.Draw(p); tc(d, W / 2, 6 * k, "KLASSENREGELN", font(MARK, 13 * k * .92), (124, 34, 32))
    for i, s in enumerate(["1. Wir hören zu.", "2. Wir bleiben sitzen.", "3. Wir gehen direkt", "    nach Hause.", "4. Wir sehen uns", "    nicht um.", "5. Wir vergessen", "    nichts."]): d.text((10 * k, (30 + i * 17) * k), s, font=font(HAND, 16.5 * k), fill=(34, 34, 56))
    save(worn_paper(p), "poster_rules")
    p = Image.new("RGB", (W, H), (224, 222, 210)); d = ImageDraw.Draw(p); d.rectangle((0, 0, W, 31 * k), fill=(158, 32, 30)); tc(d, W / 2, 8 * k, "IM BRANDFALL", font(SANS, 15 * k), (244, 236, 226))
    for i, s in enumerate(["Ruhe bewahren", "Fenster schließen", "Sammelplatz: Hof", "Nicht zurückgehen"]):
        y = (46 + i * 28) * k; d.ellipse((9 * k, y, 23 * k, y + 14 * k), fill=(158, 32, 30)); tc(d, 16 * k, y + 2 * k, str(i + 1), font(SANS, 10 * k), (244, 236, 226)); d.text((29 * k, y + 1.4 * k), s, font=font(SANSR, 10.4 * k), fill=(30, 30, 30))
    save(worn_paper(p), "poster_fire")
    g = fbm(W, H, 2, 5); y = np.linspace(0, 1, H)[:, None]; a = np.stack([.07 + .12 * y * g, .10 + .16 * y * g, .22 + .2 * y * g], -1); p = img(a); d = ImageDraw.Draw(p)
    for _ in range(380):
        r = rnd.uniform(1, 6) ; x0, y0 = rnd.randrange(W), rnd.randrange(H); d.ellipse((x0 - r, y0 - r, x0 + r, y0 + r), fill=(214, 220, 232))
    p = p.filter(ImageFilter.GaussianBlur(1.6)); d = ImageDraw.Draw(p)
    tc(d, W / 2, 14 * k, "WINTER", font(MARK, 25 * k), (236, 230, 206)); tc(d, W / 2, 44 * k, "KONZERT", font(MARK, 23 * k), (236, 230, 206)); tc(d, W / 2, 100 * k, "20. Dezember", font(SERIF, 16 * k), (238, 208, 130)); tc(d, W / 2, 124 * k, "Aula  ·  18 Uhr", font(SERIF, 13 * k), (214, 216, 226)); save(worn_paper(p, stain=.5), "poster_concert")
    p = img(np.stack([.76 + 0 * g, .80 + 0 * g, .82 + 0 * g], -1) * (0.9 + .1 * g[..., None])); d = ImageDraw.Draw(p); N = (24, 46, 84)
    tc(d, W / 2, 9 * k, "PROJEKT ARCHE", font(SANS, 13 * k), N)
    d.ellipse((34 * k, 34 * k, 94 * k, 94 * k), outline=N, width=8)
    for r in (10, 20, 28): d.ellipse((64 * k - r * k, 34 * k, 64 * k + r * k, 94 * k), outline=N, width=3)
    for yy in (46, 64, 82): h = math.sqrt(30 ** 2 - (yy - 64) ** 2); d.line([((64 - h) * k, yy * k), ((64 + h) * k, yy * k)], fill=N, width=3)
    d.ellipse((18 * k, 54 * k, 110 * k, 76 * k), outline=N, width=6)
    tc(d, W / 2, 108 * k, "Der Mensch von morgen.", font(SERIF, 10.6 * k), N); tc(d, W / 2, 134 * k, "Vortrag: Dr. A. Hale", font(SANSR, 8.4 * k), (56, 56, 58)); tc(d, W / 2, 149 * k, "Dr. J. Mercer", font(SANSR, 8.4 * k), (56, 56, 58)); save(worn_paper(p), "poster_arche")

def missing():
    k = 4; W, H = 256 * k, 360 * k; face = os.path.join(R, "dl", "real", "work", "face_john.png")
    if not os.path.exists(face): face = os.path.join(T, "face_john.png")
    for name, gl in (("missing", 0), ("missing_glitch", 1)):
        p = Image.new("RGB", (W, H), (226, 222, 207)); d = ImageDraw.Draw(p); d.rectangle((0, 0, W, 55 * k), fill=(24, 23, 23)); tc(d, W / 2, 3 * k, "VERMISST", font(MARK, 38 * k), (228, 222, 206))
        fi = Image.open(face).convert("RGB"); fi = fi.crop((130, 285, 430, 606)) if fi.size == (560, 700) else fi; f = ImageOps.grayscale(ImageOps.fit(fi, (140 * k, 150 * k), Image.LANCZOS)); f = ImageEnhance.Contrast(ImageOps.autocontrast(f, 1)).enhance(1.15)
        fa = np.asarray(f, float) / 255; yy, xx = np.mgrid[0:fa.shape[0], 0:fa.shape[1]]; dot = .5 + .5 * np.sin((xx + yy) * 1.15) * np.sin((xx - yy) * 1.15); fa = np.clip(fa * .88 + .1 + (dot - .5) * .1, 0, 1); p.paste(img(np.repeat(fa[..., None], 3, 2) * np.array([.96, .95, .9])), (58 * k, 66 * k)); d.rectangle((58 * k, 66 * k, 198 * k, 216 * k), outline=(24, 24, 24), width=6)
        I = (20, 19, 19); tc(d, W / 2, 224 * k, "JOHN MERCER" if not gl else "TH0MAS HALE", font(TYPE, 27 * k), I); tc(d, W / 2, 256 * k, "13 Jahre  ·  1,58 m  ·  blauer Pullover", font(TYPE, 12 * k), (34, 32, 32)); tc(d, W / 2, 276 * k, "Zuletzt gesehen am 18.12.", font(TYPE, 14 * k), (34, 32, 32)); tc(d, W / 2, 294 * k, "auf dem Heimweg von der Schule.", font(TYPE, 14 * k), (34, 32, 32)); tc(d, W / 2, 324 * k, "Hinweise bitte an die Polizei Nordfeld", font(TYPE, 11 * k), (70, 66, 64))
        if gl:
            a = np.asarray(p).copy()
            for _ in range(26): y = rnd.randrange(60 * k, 340 * k); h = rnd.randrange(4, 9 * k); a[y:y + h] = np.roll(a[y:y + h], rnd.randrange(-160, 160), axis=1)
            p = Image.fromarray(a)
        p = worn_paper(p, stain=.6, edge=.35); save(p.resize((512, 720), Image.LANCZOS), name)
        if not gl: save(p, "missing_big")

def photos():
    """gerahmte Familienfotos aus den gerenderten Figuren (photos.py): vergilbt, verblichen, mit Korn"""
    for name, box in (("photo_family", (.1, .16, .93, .86)), ("photo_swing", (.13, .19, .93, .87))):
        f = os.path.join(R, "dl", "real", "work", name + "_raw.png")
        if not os.path.exists(f): continue
        a = Image.open(f).convert("RGB"); W, H = a.size; a = a.crop([int(v * (W, H)[i % 2]) for i, v in enumerate(box)]); a = ImageOps.fit(a, (820, 1040), Image.LANCZOS); x = np.asarray(a, float) / 255; g = x.mean(2, keepdims=True); x = g + (x - g) * .62; x = x ** .92 * np.array([.93, .86, .72]) + np.array([.085, .06, .035]); rng = np.random.default_rng(5); x += rng.normal(0, .022, x.shape[:2])[..., None]; yy, xx = np.mgrid[-1:1:1040j, -1:1:820j]; x *= (1 - .28 * np.clip(xx ** 2 + yy ** 2 - .5, 0, 2))[..., None]
        p = Image.new("RGB", (1024, 1280), (58, 36, 24)); d = ImageDraw.Draw(p)
        for k in range(46): v = .72 + .5 * math.sin(k / 46 * 3.1); d.rectangle((k, k, 1023 - k, 1279 - k), outline=(int(66 * v), int(42 * v), int(28 * v)))
        d.rectangle((46, 46, 977, 1233), fill=(206, 196, 172)); d.rectangle((96, 114, 927, 1165), fill=(150, 140, 118)); p.paste(img(np.clip(x, 0, 1)), (102, 120)); save(p, name)

def paintings():
    """gemalte Landschaften aus eigenen Farbflaechen: Himmelsverlauf, Huegel, See, Pinselstruktur"""
    rng = np.random.default_rng(11); H, W = 700, 1000
    def field(n):
        f = np.fft.fftfreq(W) * W; g = np.fft.fftfreq(H) * H; r = np.hypot(*np.meshgrid(f, g)); s = np.fft.ifft2(np.fft.fft2(rng.normal(size=(H, W))) * np.exp(-(r / n) ** 2)).real; return (s - s.mean()) / s.std()
    for name, sky, hill, water in (("painting1", ((.42, .47, .50), (.86, .74, .55)), ((.33, .36, .30), (.22, .25, .17), (.13, .14, .09)), (.45, .46, .42)), ("painting2", ((.30, .34, .42), (.70, .55, .48)), ((.27, .27, .30), (.18, .19, .17), (.10, .10, .08)), (.38, .36, .38))):
        y, x = np.mgrid[0:1:H * 1j, 0:1:W * 1j]; a = np.array(sky[0]) * (1 - np.clip(y / .55, 0, 1))[..., None] + np.array(sky[1]) * np.clip(y / .55, 0, 1)[..., None]; a += (np.clip(field(7), -.4, 2) * .07 * (y < .55))[..., None]
        for i, c in enumerate(hill[:2]): t = .42 + .07 * i + .05 * np.sin(x * (5 + 3 * i) + i * 2) + .02 * np.sin(x * 23 + i); a = np.where((y > t)[..., None], np.array(c) * (1 + field(18)[..., None] * .10), a)
        w = (y > .6) & (y < .86); a = np.where(w[..., None], np.array(water) * (1 + (np.sin(y * 260 + field(9) * 2) * .06 + field(4) * .05)[..., None]) + np.array(sky[1]) * .18 * np.exp(-((x - .55) / .12) ** 2)[..., None], a); t = .82 + .05 * np.sin(x * 7 + 1); a = np.where((y > t)[..., None], np.array(hill[2]) * (1 + field(30)[..., None] * .2), a)
        im = Image.fromarray((np.clip(a + field(120)[..., None] * .012, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
        for bx, bh in ((.16, .46), (.24, .36), (.86, .5)):
            X = bx * W; Y = .88 * H; d.line((X, Y, X + 6, Y - bh * H), fill=(34, 28, 20), width=9)
            for _ in range(260): r = random.uniform(8, 26); px = X + random.gauss(0, 52); py = Y - bh * H + random.gauss(0, 58); c = random.uniform(.6, 1.3); d.ellipse((px - r, py - r * .6, px + r, py + r * .6), fill=tuple(int(v * c) for v in random.choice(((52, 54, 28), (74, 60, 26), (40, 44, 26)))))
        im = im.filter(ImageFilter.ModeFilter(9)); e = np.asarray(im, float) / 255; tex = field(200) * .5 + field(60) * .5; e = e * (1 + tex[..., None] * .05) * np.array([.92, .86, .72]); save(img(e), name)

def notes():
    k = 3; W, H = 512 * k, 640 * k; p = Image.new("RGB", (W, H), (229, 223, 202)); d = ImageDraw.Draw(p)
    for y in range(70, 620, 34): d.line([(0, y * k), (W, y * k)], fill=(168, 184, 202), width=2)
    d.line([(64 * k, 0), (64 * k, H)], fill=(212, 150, 150), width=3)
    L = ["Thomas,", "", "ich darf nicht mehr mit dir reden.", "Papa sagt, dein Vater ist gefährlich.", "Er sagt, ich soll so tun,", "als würde ich dich nicht kennen.", "", "Ich weiß, dass du nichts dafür kannst.", "Es tut mir leid.", "", "Wenn das alles vorbei ist,", "treffen wir uns bei der Schaukel.", "", "                                       — J."]
    for i, s in enumerate(L): d.text((78 * k, (38 + i * 34 + rnd.uniform(-2, 2)) * k), s, font=font(HAND, 33 * k), fill=(38, 44, 98))
    p = worn_paper(p, stain=.55); save(p, "note_john"); save(p.resize((512, 640), Image.LANCZOS), "note_small")
    p = img(np.array([.12, .2, .34])[None, None] * (.8 + .4 * fbm(512, 640, 6, 7))[..., None]); d = ImageDraw.Draw(p); d.rounded_rectangle((64, 96, 448, 328), 12, fill=(220, 215, 200), outline=(150, 40, 40), width=5); d.text((92, 112), "Thomas Hale", font=font(HAND, 76), fill=(24, 24, 44)); d.text((92, 210), "Ethik  9b", font=font(HAND, 76), fill=(24, 24, 44)); d.rectangle((0, 0, 26, 640), fill=(18, 22, 34)); save(worn_paper(p, False, .4, .5), "notebook")
    n = fbm(512, 512, 40, 5, .8); b = fbm(512, 512, 4, 4); a = np.array([.55, .39, .23])[None, None] * (.55 + .75 * n * (.8 + .3 * b))[..., None]; save(img(a), "cork")
    im = Image.new("RGBA", (512, 512)); d = ImageDraw.Draw(im)
    for o, c in ((3, (196, 160, 112, 120)), (0, (34, 22, 14, 240))): d.text((62 + o, 104 + o), "J + T", font=font(HAND, 236), fill=c, stroke_width=3, stroke_fill=c); d.line((64 + o, 384 + o, 430 + o, 362 + o), fill=c, width=9)
    save(im, "carve")

def screens():
    def scr(name, lines, col=(110, 255, 170), W=1024, H=640, fs=56):
        s = Image.new("RGB", (W, H), (3, 9, 8)); d = ImageDraw.Draw(s)
        for i, t in enumerate(lines): d.text((36, 28 + i * (fs + 12)), t, font=font(MONO, fs), fill=col)
        d.line((36, H - 150, W - 36, H - 150), fill=tuple(c // 3 for c in col), width=2)
        pts = [(36 + i * 4, H - 80 + 34 * math.sin(i * .11) * math.exp(-((i % 60) - 30) ** 2 / 90) + rnd.uniform(-3, 3)) for i in range((W - 72) // 4)]; d.line(pts, fill=tuple(c * 2 // 3 for c in col), width=3)
        g = s.filter(ImageFilter.GaussianBlur(14)); a = arr(s) + arr(g) * .7; a *= (.86 + .14 * np.sin(np.arange(H) * math.pi / 2))[:, None, None]; y, x = np.mgrid[-1:1:H * 1j, -1:1:W * 1j]; a *= (1 - .35 * (x ** 4 + y ** 4) / 2)[..., None]; save(img(a), name)
    O_ = (255, 150, 90)
    scr("screen_a", ["ARCHE-7  //  SUBSTRAT A", "ID: MERCER, J.   ALTER: 13", "ROLLE: TRAUMA-KERN", "QUELLE: ERINNERUNG 18.12.", "ZUGRIFFE: 48 219", "STATUS: STABIL (GEBUNDEN)"])
    scr("screen_b", ["ARCHE-7  //  SUBSTRAT B", "ID: HALE, T.     ALTER: 17", "ROLLE: STABILISATOR", "BEWUSSTSEIN: AKTIV", "TRAUER-INDEX: 0.00", "STATUS: REIN"])
    scr("screen_b2", ["ARCHE-7  //  SUBSTRAT B", "ID: HALE, T.     ALTER: 17", "ROLLE: STABILISATOR", "BEWUSSTSEIN: AKTIV", "TRAUER-INDEX: 0.94  !!", "STATUS: KONTAMINIERT"], O_)
    scr("screen_c", ["ERDE  //  OBERFLÄCHE", "LAND: 0.0 %", "ÜBERLEBENDE (BIOLOGISCH): 1", "ÜBERLEBENDE (SUBSTRAT): 2", "", "ZIEL: SYNTHESE  A + B", "      \"DER FERTIGE MENSCH\""])
    scr("screen_d", ["DURCHLAUF 048 219", "ABWEICHUNG ERKANNT", "SUBSTRAT B ERINNERT SICH", "", "> NEUSTART EMPFOHLEN"], O_)
    for n, a, b, c in (("label_a", "SUBSTRAT A  TRAUMA", "J. MERCER  13 J.", (255, 110, 90)), ("label_b", "SUBSTRAT B  STABIL", "T. HALE  17 J.", (110, 255, 190))):
        im = Image.new("RGB", (1024, 256), (7, 10, 12)); d = ImageDraw.Draw(im); d.rectangle((6, 6, 1017, 249), outline=c, width=5); d.text((44, 28), a, font=font(MONO, 86), fill=c); d.text((44, 136), b, font=font(MONO, 86), fill=(222, 222, 212)); save(im, n)
    # ertrunkene Erde: tiefblaues Wasser, Wolkenwirbel
    W, H = 2048, 1024
    def wrap(base, o): 
        a = fbm(W, H, base, o); m = np.clip((np.arange(W) - W * .85) / (W * .15), 0, 1)[None]; return a * (1 - m) + np.roll(a, -int(W * .85), 1)[:, ::1] * m
    w = wrap(4, 6); cx = wrap(3, 7); cy = wrap(3, 7); c0 = wrap(6, 8)
    yy, xx = np.mgrid[0:H, 0:W]; c = c0[np.clip(yy + (cy - .5) * 260, 0, H - 1).astype(int), ((xx + (cx - .5) * 420) % W).astype(int)]
    cl = np.clip((c - .46) * 3.4, 0, 1) ** 1.2; a = np.stack([.012 + .02 * w, .05 + .06 * w, .13 + .11 * w], -1); a = a * (1 - cl[..., None]) + cl[..., None] * np.array([.82, .86, .9]); save(img(a), "earth")
if __name__ == "__main__":
    boards(); signs(); posters(); missing(); photos(); paintings(); notes(); screens()
