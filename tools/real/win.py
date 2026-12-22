# Selbst erzeugte Bilder: Fensterinnenansichten, Maschendraht, Laub, Hecken, Baumreihe, Lichthof, Kennzeichen, Fotos
import numpy as np, os, math, random
from PIL import Image, ImageDraw, ImageFilter
R = os.path.dirname(os.path.abspath(__file__)) + "/../../"; O = R + "assets/real/tex/"; T = R + "dl/real/tex/"; rng = np.random.default_rng(5); rd = random.Random(5)
def save(im, n): im.save(O + n + ".png")
def fbm(w, h, s, o=5):
    a = np.zeros((h, w))
    for k in range(o): q = rng.random((max(2, int(s * 2 ** k * h / w)), max(2, int(s * 2 ** k)))); a += np.asarray(Image.fromarray((q * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255 * .5 ** (k + 1)
    return a
def window(name, base, light, open_=.0, sil=None, tv=False, sill=True, S=512):
    """Blick auf ein Fenster von aussen: Raum dahinter, Gardinen mit Falten, evtl. Licht"""
    y, x = np.mgrid[0:S, 0:S] / S; img = np.zeros((S, S, 3)); room = np.array(base) / 255
    glow = np.exp(-(((x - .5) * 1.3) ** 2 + (y - .25) ** 2) * 3.2) if light else np.ones_like(x) * .5; img[:] = room * (0.25 + glow[..., None] * (1.6 if light else .5))
    # Moebelschatten im Raum
    m = Image.new("L", (S, S), 0); d = ImageDraw.Draw(m); d.rectangle((S * .55, S * .5, S * .86, S), fill=150); d.rectangle((S * .08, S * .68, S * .4, S), fill=170); d.ellipse((S * .62, S * .3, S * .74, S * .42), fill=120)
    if sil: d.ellipse((S * .42, S * .2, S * .58, S * .42), fill=235); d.rounded_rectangle((S * .33, S * .4, S * .67, S * 1.1), 60, fill=235)
    m = np.asarray(m.filter(ImageFilter.GaussianBlur(9))) / 255; img *= 1 - m[..., None] * .85
    for side in (0, 1):
        w = .5 - open_ / 2; u = x if side == 0 else 1 - x; edge = w + np.sin(y * 3 + side) * .02 - (1 - y) * .015; mk = np.clip((edge - u) * 60, 0, 1); fold = .5 + .5 * np.sin(u * 95 + np.sin(y * 5 + side * 2) * 1.2 + fbm(S, S, 3, 2) * 6); fold = .55 + .45 * fold ** 1.5; col = np.array([.78, .72, .6]) if light else np.array([.42, .41, .39])
        cur = col * fold[..., None] * ((.35 + glow * 1.25)[..., None] * room * 1.5 if light else .16 + .08 * fbm(S, S, 4)[..., None]); img = img * (1 - mk[..., None]) + cur * mk[..., None]
    if tv: img += np.array([.25, .4, .7]) * (np.exp(-((x - .5) ** 2 + (y - .8) ** 2) * 6))[..., None] * .7
    dirt = fbm(S, S, 5); img = img * (.86 + .14 * dirt[..., None]) + np.clip(dirt - .55, 0, 1)[..., None] * .05; e = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)); img *= np.clip(.55 + e * 9, 0, 1)[..., None]
    save(Image.fromarray((np.clip(img, 0, 1) ** (1 / 1.6) * 255).astype(np.uint8)), name)
window("win_dark1", (34, 36, 42), 0, .3); window("win_dark2", (30, 32, 36), 0, .75); window("win_dark3", (36, 34, 34), 0, .08); window("win_lit1", (255, 176, 92), 1, .34); window("win_lit2", (255, 196, 120), 1, .08); window("win_tv", (70, 96, 150), 1, .4, tv=True)
window("win_door", (24, 24, 26), 0, .5)
def school(n, lit):
    S = 512; y, x = np.mgrid[0:S, 0:S] / S; c = np.array([.9, 1.0, .88] if lit else [.05, .055, .06]); img = c * (np.exp(-((y - .15) ** 2) * 5) * .8 + .25)[..., None]; im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    if lit:
        for a in (.12, .55): d.rectangle((S * a, S * .1, S * (a + .3), S * .13), fill=(255, 255, 250))
    for k in range(4): d.rectangle((S * (.06 + k * .24), S * .78, S * (.2 + k * .24), S), fill=(10, 11, 12) if not lit else (60, 58, 44))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(2))) / 255.; b = (y < .22 + .1 * (x > .5)); st = .8 + .2 * np.sin(y * 420); bl = np.array([.62, .58, .48] if lit else [.24, .235, .22]) * st[..., None]; a = np.where(b[..., None], bl, a) * (.85 + .15 * fbm(S, S, 5)[..., None]); save(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), n)
school("win_school1", 0); school("win_school_lit", 1)
# Maschendraht: eine Masche
S = 256; y, x = np.mgrid[0:S, 0:S] / S; d1 = np.abs(((x + y) % 1) - .5); d2 = np.abs(((x - y) % 1) - .5); d = np.minimum(.5 - d1, .5 - d2); w = .05; a = np.clip((w - d) / .02, 0, 1); sh = np.sqrt(np.clip(1 - (d / w) ** 2, 0, 1)); c = (.2 + .36 * sh)[..., None] * np.array([1, 1, .97]) * (.8 + .3 * fbm(S, S, 6)[..., None]); save(Image.fromarray((np.dstack([np.clip(c, 0, 1), a]) * 255).astype(np.uint8)), "chainlink")
# Laub: Atlas 4x4 trockener Blaetter
src = [Image.open(T + f + "_diffuse.jpg").convert("RGB") for f in ("forest_leaves_02", "brown_mud_leaves_01") if os.path.exists(T + f + "_diffuse.jpg")]
def leaf(sz, kind):
    m = Image.new("L", (sz * 2, sz * 2), 0); d = ImageDraw.Draw(m); n = 60; p = []
    for i in range(n):
        t = i / n * math.tau; r = {0: .82 * abs(math.cos(t / 2)) ** .6 * (1 + .06 * math.cos(24 * t)), 1: .5 + .34 * abs(math.cos(2.5 * t)) ** 1.6, 2: .3 + .5 * abs(math.cos(t)) ** 3 * (1 + .1 * math.cos(18 * t))}[kind]; p.append((sz + math.cos(t) * r * sz * .95, sz + math.sin(t) * r * sz * (.62 if kind != 1 else .92)))
    d.polygon(p, fill=255); d.line((sz * .05, sz, sz, sz), fill=255, width=max(2, sz // 22)); m = m.resize((sz, sz), Image.LANCZOS); im = rd.choice(src); s = im.width // 5; x0, y0 = rd.randrange(im.width - s), rd.randrange(im.height - s); c = np.asarray(im.crop((x0, y0, x0 + s, y0 + s)).filter(ImageFilter.GaussianBlur(3)).resize((sz, sz))).astype(float); tint = np.array(rd.choice([(150, 96, 44), (128, 78, 36), (168, 126, 62), (96, 62, 36), (140, 110, 74), (118, 84, 40)])); c = c / c.mean() * tint * .62 + tint * .38
    v = Image.new("L", (sz, sz), 0); q = ImageDraw.Draw(v); q.line((0, sz / 2, sz * .92, sz / 2), fill=120, width=max(1, sz // 60))
    for k in range(6): xx = sz * (.2 + k * .11); q.line((xx, sz / 2, xx + sz * .16, sz * .24), fill=80, width=1); q.line((xx, sz / 2, xx + sz * .16, sz * .76), fill=80, width=1)
    c = c * (1 + np.asarray(v.filter(ImageFilter.GaussianBlur(.8)))[..., None] / 255 * .5); g = np.linspace(.75, 1.15, sz)[:, None, None]; return Image.merge("RGBA", (*Image.fromarray(np.clip(c * g, 0, 255).astype(np.uint8)).split(), m))
at = Image.new("RGBA", (1024, 1024), (110, 78, 42, 0))
for i in range(16): l = leaf(232, [0, 1, 2, 0][i % 4]).rotate(rd.uniform(0, 360), Image.BICUBIC); at.paste(l, ((i % 4) * 256 + 12, (i // 4) * 256 + 12), l)
save(at, "leaves")
def cluster(n, cols, name, sz=(34, 60), N=512):
    im = Image.new("RGBA", (N, N), (*cols[0], 0)); d = ImageDraw.Draw(im)
    for _ in range(9): a = rd.uniform(0, math.tau); p = [N / 2, N / 2]; 
    for _ in range(16):
        a = rd.uniform(0, math.tau); x, y = N / 2, N / 2
        for k in range(7): x2, y2 = x + math.cos(a) * N * .06, y + math.sin(a) * N * .06; d.line((x, y, x2, y2), fill=(70, 56, 42, 255), width=5 - k // 2); x, y = x2, y2; a += rd.uniform(-.5, .5)
    for _ in range(n):
        r = N * .44 * math.sqrt(rd.random()); a = rd.uniform(0, math.tau); s = rd.randint(*sz); l = leaf(s, rd.choice([0, 0, 2])); c = rd.choice(cols); f = rd.uniform(.6, 1.15); q = np.asarray(l).astype(float); g = q[..., :3].mean(2, keepdims=True) / 100; q[..., :3] = np.clip(np.array(c) * f * g, 0, 255); l = Image.fromarray(q.astype(np.uint8)).rotate(rd.uniform(0, 360), Image.BICUBIC, expand=True); im.alpha_composite(l, (max(0, min(N - l.width, int(N / 2 + math.cos(a) * r - l.width / 2))), max(0, min(N - l.height, int(N / 2 + math.sin(a) * r - l.height / 2)))))
    save(im, name)
cluster(150, [(62, 68, 38), (74, 74, 40), (92, 78, 44), (48, 56, 32), (100, 72, 42)], "hedge_card"); cluster(170, [(92, 122, 48), (110, 140, 58), (74, 104, 40), (130, 150, 70)], "summer_card", (30, 54))
# ferne Baumreihe mit Daechern
W, H = 2048, 256; im = Image.new("L", (W * 2, H * 2), 0); d = ImageDraw.Draw(im)
def br(x, y, a, l, w):
    if l < 7: return
    x2, y2 = x + math.cos(a) * l, y - math.sin(a) * l; d.line((x, y, x2, y2), fill=255, width=max(1, int(w)))
    for _ in range(3): br(x2, y2, a + rd.uniform(-.6, .6), l * rd.uniform(.6, .8), w * .6)
for i in range(46): br(rd.uniform(0, W * 2), H * 2, math.pi / 2 + rd.uniform(-.1, .1), rd.uniform(60, 125), rd.uniform(5, 10))
for i in range(300): x = rd.uniform(0, W * 2); r = rd.uniform(20, 60); d.ellipse((x - r * 1.6, H * 2 - r, x + r * 1.6, H * 2 + r), fill=255)
for i in range(9): x = rd.uniform(100, W * 2 - 300); h = rd.uniform(70, 130); d.polygon([(x, H * 2), (x, H * 2 - h * .6), (x + 90, H * 2 - h), (x + 190, H * 2 - h * .6), (x + 190, H * 2)], fill=255)
a = im.resize((W, H), Image.LANCZOS); save(Image.merge("RGBA", (*[Image.new("L", (W, H), c) for c in (44, 40, 40)], a)), "treeline")
y, x = np.mgrid[0:256, 0:256] / 127.5 - 1; r = np.clip(1 - np.hypot(x, y), 0, 1); g = r ** 3 * .9 + r ** 9 * .6; save(Image.fromarray((np.dstack([np.clip(g, 0, 1)] * 3 + [np.ones_like(g)]) * 255).astype(np.uint8)), "glow")
# Risse / Flicken im Asphalt als Decal
S = 1024; im = Image.new("L", (S, S), 0); d = ImageDraw.Draw(im)
def crack(x, y, a, n, w):
    for _ in range(n):
        x2, y2 = x + math.cos(a) * 13, y + math.sin(a) * 13; d.line((x, y, x2, y2), fill=255, width=w); x, y = x2, y2; a += rd.uniform(-.42, .42)
        if rd.random() < .07 and w > 1: crack(x, y, a + rd.choice([-1, 1]) * rd.uniform(.6, 1.3), n // 2, w - 1)
crack(20, 500, 0, 85, 3); crack(480, 1000, -1.5, 60, 2); im = im.filter(ImageFilter.GaussianBlur(.9)); a = np.asarray(im).astype(float) / 255; yy, xx = np.mgrid[-1:1:S * 1j, -1:1:S * 1j]; soft = np.asarray(im.filter(ImageFilter.GaussianBlur(7))).astype(float) / 255; a = (a * (.35 + .65 * fbm(S, S, 24, 4)) * .85 + soft * .55) * np.clip((1 - np.hypot(xx, yy)) * 3.2, 0, 1); save(Image.merge("RGBA", (*[Image.new("L", (S, S), 26)] * 3, Image.fromarray((np.clip(a, 0, 1) * 215).astype(np.uint8)))), "cracks")
# Gitter am Ende der Welt
im = Image.new("RGB", (512, 512), (4, 7, 6)); d = ImageDraw.Draw(im)
for k in range(9): d.line((k * 64, 0, k * 64, 512), fill=(60, 210, 130), width=2); d.line((0, k * 64, 512, k * 64), fill=(60, 210, 130), width=2)
save(Image.blend(im, im.filter(ImageFilter.GaussianBlur(7)), .45), "grid")
# Trockenes Gras: vier Bueschel nebeneinander
W, H = 2048, 512; im = Image.new("RGBA", (W, H), (128, 112, 70, 0)); d = ImageDraw.Draw(im)
for c in range(4):
    x0 = 256 + c * 512
    for _ in range(150 if c < 3 else 70):
        x = x0 + rd.gauss(0, 85); h = rd.uniform(.35, .97) * H * (.95 if c != 1 else .7); lean = rd.gauss(0, 95) + (x - x0) * .5; b = rd.random(); col = tuple(int(v * rd.uniform(.55, 1.15)) for v in ((150, 132, 84) if b < .6 else (108, 112, 58) if b < .85 else (174, 158, 112))); w0 = rd.uniform(3.5, 8); p = []
        for k in range(13): t = k / 12; p.append((x + lean * t ** 1.8, H - 2 - h * t * (1 - .12 * t), w0 * (1 - t) ** .7 + .6))
        L = [(a - w / 2, y) for a, y, w in p]; Rr = [(a + w / 2, y) for a, y, w in p]; d.polygon(L + Rr[::-1], fill=(*[min(255, v) for v in col], 255)); d.line([(a, y) for a, y, w in p], fill=(*[int(v * .72) for v in col], 255), width=1)
        if c == 3 or rd.random() < .08:
            a, y, _ = p[-1]
            for q in range(9): d.ellipse((a - 4 + rd.uniform(-3, 3), y - 26 + q * 5, a + 3 + rd.uniform(-2, 2), y - 18 + q * 5), fill=(*[int(v * 1.05) if v * 1.05 < 255 else 255 for v in (150, 124, 84)], 255))
a = np.asarray(im).astype(float); g = np.linspace(1.12, .38, H)[:, None, None]; a[..., :3] = np.clip(a[..., :3] * g, 0, 255); save(Image.fromarray(a.astype(np.uint8)), "grass_card")
# Sommergras mit Gaensebluemchen, sommerliche Baumreihe
W, H = 2048, 512; im = Image.new("RGBA", (W, H), (70, 92, 36, 0)); d = ImageDraw.Draw(im)
for c in range(4):
    x0 = 256 + c * 512
    for _ in range(170):
        x = x0 + rd.gauss(0, 88); h = rd.uniform(.3, .92) * H * (1 if c != 1 else .65); lean = rd.gauss(0, 90) + (x - x0) * .5; b = rd.random(); col = tuple(int(v * rd.uniform(.6, 1.15)) for v in ((86, 116, 42) if b < .55 else (112, 134, 56) if b < .88 else (146, 142, 78))); w0 = rd.uniform(3.5, 8.5); p = []
        for k in range(13): t = k / 12; p.append((x + lean * t ** 1.8, H - 2 - h * t * (1 - .12 * t), w0 * (1 - t) ** .7 + .6))
        d.polygon([(a - w / 2, y) for a, y, w in p] + [(a + w / 2, y) for a, y, w in p][::-1], fill=(*col, 255)); d.line([(a, y) for a, y, w in p], fill=(*[int(v * .75) for v in col], 255), width=1)
    for _ in range((0, 5, 3, 0)[c]):
        x, y = x0 + rd.uniform(-130, 130), H * rd.uniform(.25, .6); d.line((x, y, x + rd.uniform(-20, 20), H), fill=(92, 118, 48, 255), width=3)
        for k in range(11): a = k * math.tau / 11; d.ellipse((x + math.cos(a) * 14 - 7, y + math.sin(a) * 9 - 5, x + math.cos(a) * 14 + 7, y + math.sin(a) * 9 + 5), fill=(236, 232, 220, 255))
        d.ellipse((x - 7, y - 5, x + 7, y + 5), fill=(226, 178, 40, 255))
a = np.asarray(im).astype(float); g = np.linspace(1.15, .42, H)[:, None, None]; a[..., :3] = np.clip(a[..., :3] * g, 0, 255); save(Image.fromarray(a.astype(np.uint8)), "grass_green")
W, H = 2048, 256; n1 = fbm(W, H, 40, 5); n2 = fbm(W, H, 9, 4); top = np.interp(np.arange(W), np.linspace(0, W, 60), rng.uniform(.35, .95, 60)) * (.8 + .2 * n1[128]); yy = np.linspace(1, 0, H)[:, None]; al = np.clip((top[None, :] + (n1 - .5) * .5 - yy) * 14, 0, 1); sh = np.clip(.35 + (n1 - .45) * 2.2 + yy * .25, .12, 1.1)[..., None]; c = sh * (np.array([88, 104, 48]) + (n2[..., None] - .5) * np.array([70, 40, 20])); save(Image.fromarray(np.dstack([np.clip(c, 0, 255), al * 255]).astype(np.uint8)), "treeline_s")
