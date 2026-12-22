# Haut, Kleidung, Haare der Figuren verkleinern; Glanzkarte -> Rauheit
import os, glob, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
R = os.path.dirname(os.path.abspath(__file__)) + "/../../"; O = R + "assets/real/people/"
from materials_gen import IMP
SIDE = ("f012", "m006", "f008", "m022")
def save(im, n, nor=0, mode=2): im.save(O + n, quality=92) if n.endswith("jpg") else im.save(O + n); open(O + n + ".import", "w").write(IMP % (mode, nor))
for d in sorted(glob.glob(R + "dl/real/ava/*/")):
    for f in sorted(glob.glob(d + "*_color.tga")):
        b = os.path.basename(f)[:-10]; im = Image.open(f)
        if "opacity" in b: im = im.convert("RGBA").resize((512, 512), Image.LANCZOS); save(im, b + "_d.png"); continue
        S = 512 if b[:4] in SIDE else 1024; save(im.convert("RGB").resize((S, S), Image.LANCZOS), b + "_d.jpg"); save(Image.open(f.replace("_color", "_normal")).convert("RGB").resize((512, 512), Image.LANCZOS), b + "_n.jpg", 1)
        s = np.asarray(Image.open(f.replace("_color", "_specular")).convert("L").resize((256, 256), Image.LANCZOS)).astype(float) / 255; r = np.clip(.92 - s * 1.0, .32, .95); save(Image.fromarray((np.dstack([np.ones_like(r), r, np.zeros_like(r)]) * 255).astype(np.uint8)), b + "_a.jpg"); print(b, "glanz %.2f" % s.mean())
# --- Umfaerbungen ---
from PIL import ImageFilter
D = lambda b: np.asarray(Image.open(O + b)).astype(float) / 255
def out(a, b): save(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), b)
a = D("m011_body_d.jpg"); l = a.max(2); red = np.clip((a[..., 0] - np.maximum(a[..., 1], a[..., 2])) * 5 - .6, 0, 1)[..., None]; out(a * (1 - red) + red * (l[..., None] * np.array([.96, .70, .16]) * 1.02), "m011_body_d.jpg")        # rotes Hemd -> gelb
for b in ("f009_head_d.jpg", "f009_opacity_d.png"):                       # Passantin: graues Haar
    a = D(b); c = a[..., :3]; l = c @ np.array([.3, .59, .11]); sat = (c.max(2) - c.min(2)) / np.maximum(c.max(2), .01); hair = np.clip((.40 - l) * 6, 0, 1) if "head" in b else np.ones_like(l); H, W = l.shape
    if "head" in b: yy = np.linspace(0, 1, H)[:, None] * np.ones((1, W)); hair = hair * np.clip((.62 - yy) * 8, 0, 1); xx = np.abs(np.linspace(-1, 1, W))[None, :] * np.ones((H, 1)); face = np.clip(1 - np.maximum(xx / .24, np.abs(yy - .36) / .2), 0, 1); xs = np.linspace(0, 1, W)[None, :] * np.ones((H, 1)); hair = np.where((yy > .7) & (xs > .47), 1, hair); hair = np.asarray(Image.fromarray((np.where(face > 0, 0, hair) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))) / 255.
    g = (l * 1.75 + .16)[..., None] * np.array([1, .985, .96]); c = c * (1 - hair[..., None]) + g * hair[..., None]; out(np.dstack([c, a[..., 3:]]) if a.shape[2] == 4 else c, b)
def noise(S, s, seed=3): r = np.random.default_rng(seed); return sum(np.asarray(Image.fromarray((r.random((s * 2 ** k, s * 2 ** k)) * 255).astype(np.uint8)).resize((S, S), Image.BICUBIC)) / 255 * .5 ** (k + 1) for k in range(5))
a = D("m023_head_d.jpg"); S = a.shape[0]; n = noise(S, 7); f = noise(S, 60, 9); skin = np.array([.60, .545, .50])[None, None] * (.84 + .26 * n + .12 * f)[..., None]; skin[..., 0] += (n - .5) * .05; cloth = (np.linspace(0, 1, S)[:, None] > .62)[..., None] & (a.min(2) > .42)[..., None]; out(np.where(cloth, a * .4, skin), "m023_head_d.jpg")
nm = D("m023_head_n.jpg"); out(nm * .12 + np.array([.5, .5, 1.]) * .88, "m023_head_n.jpg"); a = D("m023_body_d.jpg"); l = a @ np.array([.3, .59, .11]); sk = np.clip((a[..., 0] - a[..., 2]) * 6 - .5, 0, 1)[..., None]; out((a * .36) * (1 - sk) + sk * l[..., None] * np.array([1.05, .95, .88]) * 1.25, "m023_body_d.jpg")
