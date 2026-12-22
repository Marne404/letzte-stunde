# HDR-Himmel -> wurzelkodierte obere Haelfte als JPG fuer Godot + Ausrichtung der Sonne
import numpy as np, json, os, math
from PIL import Image
R = os.path.dirname(os.path.abspath(__file__)) + "/../../"; H = R + "dl/real/hdr/"; O = R + "assets/real/sky/"; os.makedirs(O, exist_ok=True)
def rd(p):
    f = open(p, "rb").read(); i = f.index(b"\n\n") + 2; j = f.index(b"\n", i); q = f[i:j].split(); h, w = int(q[1]), int(q[3]); d = np.frombuffer(f, np.uint8)[j + 1:]; o = 0; out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        assert d[o] == 2 and d[o + 1] == 2; o += 4
        for c in range(4):
            x = 0
            while x < w:
                n = int(d[o]); o += 1
                if n > 128: out[y, x:x + n - 128, c] = d[o]; o += 1; x += n - 128
                else: out[y, x:x + n, c] = d[o:o + n]; o += n; x += n
    return out[..., :3] * np.exp2(out[..., 3:].astype(np.float32) - 136)
want = math.atan2(-.8, .6) / math.tau + .5     # Sonne im Spiel: Richtung (-0.8, y, -0.6)
info = {}
for n in ["belfast_sunset_puresky", "kloofendal_overcast_puresky", "qwantani_dusk_2_puresky", "kloppenheim_06_puresky", "rogland_moonlit_night"]:
    a = rd(H + n + ".hdr"); h, w = a.shape[:2]; u = a[:h // 2]; l = u @ np.array([.2126, .7152, .0722]); s = l.reshape(h // 2 // 8, 8, w // 8, 8).mean((1, 3)); y, x = np.unravel_index(s.argmax(), s.shape); us = (x + .5) * 8 / w; r = us - want
    g = float(np.percentile(l, 99.3)) * 1.15; e = np.sqrt(np.clip(u / g, 0, 1)); im = Image.fromarray((e * 255 + .5).astype(np.uint8)); W = min(w, 4096); im = im.resize((W, W // 4), Image.LANCZOS); im.save(O + n + ".jpg", quality=92)
    open(O + n + ".jpg.import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=false\ndetect_3d/compress_to=0\n')
    cosw = np.sin((np.arange(h // 2) + .5) / h * math.pi)[:, None, None]; irr = (np.minimum(u, 50) * cosw).sum((0, 1)) / (cosw.sum() * w)
    info[n] = {"gain": g, "rot": r % 1, "bl": 360 * (.25 - r), "elev": 90 - (y + .5) * 8 / h * 180, "avg": irr.round(3).tolist(), "hor": u[-h // 40:].mean((0, 1)).round(3).tolist()}; print(n, info[n])
json.dump(info, open(O + "sky.json", "w")); json.dump(info, open(R + "tools/real/sky.json", "w"))
