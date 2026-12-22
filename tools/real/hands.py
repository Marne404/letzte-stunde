# Glatte Haende fuer die realistische Fassung: unterteilt das PSX-Netz, trennt Haut/Aermel/Naegel, legt neue UVs an
# und haengt es an dasselbe Skelett (assets/real/people/hands.glb). Dazu eine kachelbare Hauttextur.
import json, struct, os, math, numpy as np
from PIL import Image, ImageFilter
R = os.path.dirname(os.path.abspath(__file__)) + "/../../"; SRC = R + "assets/models/hands/hands.glb"; OUT = R + "assets/real/people/"
T = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}; N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
b = open(SRC, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
def acc(i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; c = N[a["type"]]; t = np.dtype(T[a["componentType"]]); st = v.get("byteStride", c * t.itemsize); o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.stack([np.frombuffer(B, t, c, o + k * st) for k in range(a["count"])]) if st != c * t.itemsize else np.frombuffer(B, t, a["count"] * c, o).reshape(-1, c)
mi = next(i for i, m in enumerate(j["meshes"]) if m["name"] == "FP_Arms_mesh"); p = j["meshes"][mi]["primitives"][0]; A = p["attributes"]
P = acc(A["POSITION"]).astype(float); UV = acc(A["TEXCOORD_0"]).astype(float); J = acc(A["JOINTS_0"]).astype(int); W = acc(A["WEIGHTS_0"]).astype(float); I = acc(p["indices"]).reshape(-1, 3).astype(int)
nj = len(j["skins"][next(x["skin"] for x in j["nodes"] if x.get("mesh") == mi)]["joints"]); S = np.zeros((len(P), nj))
for k in range(4): np.add.at(S, (np.arange(len(P)), J[:, k]), W[:, k])
key = np.round(P, 5); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); V = P[first]; Sk = S[first]; F = inv[I]; im = np.asarray(Image.open(R + "assets/models/hands/hands_hands_survivor.png").convert("RGB").filter(ImageFilter.GaussianBlur(1.2)), float) / 255
samp = lambda uv: im[np.clip((uv[..., 1] % 1) * 256, 0, 255).astype(int), np.clip((uv[..., 0] % 1) * 256, 0, 255).astype(int)]
fc = samp(UV[I].mean(1)); lum = fc.mean(1); warm = fc[:, 0] - fc[:, 2]; kind = np.where((lum < .33) & (warm < .1), 1, np.where(lum > .8, 2, 0)); ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F = F[ok]; kind = kind[ok]
# einzelne Ausreisser an die Nachbarn angleichen
def edges(F): E = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); return np.unique(E, axis=0, return_inverse=True)
for _ in range(3):
    E, ei = edges(F); ei = ei.ravel().reshape(3, -1).T; cnt = np.zeros((len(E), 3))
    for k in range(3): np.add.at(cnt, (ei[:, k], kind), 1)
    nb = cnt[ei].sum(1) - 3 * np.eye(3)[kind]; sw = nb.max(1) >= 2.5; kind = np.where(sw & (kind != 2), nb.argmax(1), kind)
print("Ecken", len(V), "Dreiecke", len(F), "Haut/Aermel/Nagel", np.bincount(kind, minlength=3), "Mass", V.min(0).round(3), V.max(0).round(3))
def loop(V, S, F, kind):
    E, ei = edges(F); ei = ei.ravel().reshape(3, -1).T; m = len(F); opp = np.stack([F[:, 2], F[:, 0], F[:, 1]], 1); os_ = np.zeros((len(E), 3)); c = np.zeros(len(E))
    for k in range(3): np.add.at(os_, ei[:, k], V[opp[:, k]]); np.add.at(c, ei[:, k], 1)
    mid = (V[E[:, 0]] + V[E[:, 1]]) / 2; inn = c == 2; ep = mid.copy(); ep[inn] = (V[E[:, 0]] + V[E[:, 1]])[inn] * 3 / 8 + os_[inn] / 8; es = (S[E[:, 0]] + S[E[:, 1]]) / 2
    deg = np.zeros(len(V)); ns = np.zeros_like(V); bd = np.zeros(len(V), bool)
    for a, q in ((0, 1), (1, 0)): np.add.at(deg, E[:, a], 1); np.add.at(ns, E[:, a], V[E[:, q]])
    bd[E[~inn].ravel()] = True; be = 3 / (8 * np.maximum(deg, 3)); be = np.where(deg == 3, 3 / 16, be); NV = V * (1 - deg * be)[:, None] + ns * be[:, None]; NV[bd] = V[bd]
    e = ei + len(V); NF = np.concatenate([np.stack([F[:, 0], e[:, 0], e[:, 2]], 1), np.stack([F[:, 1], e[:, 1], e[:, 0]], 1), np.stack([F[:, 2], e[:, 2], e[:, 1]], 1), np.stack([e[:, 0], e[:, 1], e[:, 2]], 1)]); return np.concatenate([NV, ep]), np.concatenate([S, es]), NF, np.tile(kind, 4)
col = np.zeros((len(V), 3)); cw = np.zeros(len(V)); fcol = fc[ok]
for k in range(3): np.add.at(col, F[:, k], fcol); np.add.at(cw, F[:, k], 1)
col /= np.maximum(cw, 1)[:, None]
V2, S2, F2, K2 = loop(V, np.concatenate([Sk, col], 1), F, kind); V2, S2, F2, K2 = loop(V2, S2, F2, K2); col = S2[:, nj:]; S2 = S2[:, :nj]
fn = np.cross(V2[F2[:, 1]] - V2[F2[:, 0]], V2[F2[:, 2]] - V2[F2[:, 0]]); vn = np.zeros_like(V2)
for k in range(3): np.add.at(vn, F2[:, k], fn)
vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-12
# Kruemmung: Falten dunkler/roeter, Knoechel heller
E, _ = edges(F2); lap = np.zeros_like(V2); dg = np.zeros(len(V2))
for a, q in ((0, 1), (1, 0)): np.add.at(lap, E[:, a], V2[E[:, q]]); np.add.at(dg, E[:, a], 1)
cur = ((lap / dg[:, None] - V2) * vn).sum(1); el = np.linalg.norm(V2[E[:, 0]] - V2[E[:, 1]], axis=1).mean(); cur = np.clip(cur / el * 2.2, -1, 1)
for _ in range(2):
    s = np.zeros(len(V2))
    for a, q in ((0, 1), (1, 0)): np.add.at(s, E[:, a], cur[E[:, q]])
    cur = cur * .5 + s / dg * .5
W4 = np.argsort(-S2, 1)[:, :4]; w = np.take_along_axis(S2, W4, 1); w /= w.sum(1, keepdims=True)
ibm = [acc(s["inverseBindMatrices"]).copy() for s in j["skins"]]; out = bytearray(); prim = []; j["bufferViews"] = []; j["accessors"] = []
def put(a, typ, ct, target=None, mm=False):
    raw = a.tobytes(); v = {"buffer": 0, "byteOffset": len(out), "byteLength": len(raw)}; out.extend(raw + b"\0" * (-len(raw) % 4)); j["bufferViews"].append(v); q = {"bufferView": len(j["bufferViews"]) - 1, "componentType": ct, "count": len(a), "type": typ}
    if mm: q["min"] = a.min(0).tolist(); q["max"] = a.max(0).tolist()
    j["accessors"].append(q); return len(j["accessors"]) - 1
for s, m in zip(j["skins"], ibm): s["inverseBindMatrices"] = put(m.astype(np.float32), "MAT4", 5126)
j["materials"] = [{"name": x} for x in ("hand_skin", "hand_sleeve", "hand_nail")]
for m, sc in ((0, 9.0), (1, 7.0), (2, 9.0)):
    f = F2[K2 == m]
    if not len(f): continue
    ax = np.abs(fn[K2 == m]).argmax(1); key = f * 3 + ax[:, None]; u, ix = np.unique(key.ravel(), return_inverse=True); vi = u // 3; axs = u % 3; ps = V2[vi]; uv = np.where((axs == 0)[:, None], ps[:, [2, 1]], np.where((axs == 1)[:, None], ps[:, [0, 2]], ps[:, [0, 1]])) * sc
    c = np.ones((len(vi), 4)); g = cur[vi]
    if m == 0: tone = col[vi] / np.maximum(col[vi].mean(1, keepdims=True), .05); c[:, :3] = np.clip(np.array([1, 1, 1]) * (1 - np.clip(g, 0, 1) * .5)[:, None] * np.stack([1 - g * 0, 1 - np.abs(g) * .16, 1 - np.abs(g) * .18], 1) * (.75 + .25 * tone / tone.mean(0)), 0, 1)
    else: c[:, :3] = (1 - np.clip(g, 0, 1) * .45)[:, None]
    at = {"POSITION": put(ps.astype(np.float32), "VEC3", 5126, mm=True), "NORMAL": put(vn[vi].astype(np.float32), "VEC3", 5126), "TEXCOORD_0": put(uv.astype(np.float32), "VEC2", 5126), "COLOR_0": put(c.astype(np.float32), "VEC4", 5126), "JOINTS_0": put(W4[vi].astype(np.uint16), "VEC4", 5123), "WEIGHTS_0": put(w[vi].astype(np.float32), "VEC4", 5126)}
    prim.append({"attributes": at, "indices": put(ix.astype(np.uint32), "SCALAR", 5125), "material": m})
node = next(x for x in j["nodes"] if x.get("mesh") == mi); j["meshes"] = [{"name": "FP_Arms_mesh", "primitives": prim}]
for x in j["nodes"]:
    if "mesh" in x and x is not node: del x["mesh"]; x.pop("skin", None)
node["mesh"] = 0
for k in ("animations", "images", "textures", "samplers", "extensionsUsed", "extensionsRequired"): j.pop(k, None)
j["buffers"] = [{"byteLength": len(out)}]; js = json.dumps(j).encode(); js += b" " * (-len(js) % 4); open(OUT + "hands.glb", "wb").write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(out)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(out), 0x004E4942) + bytes(out)); print("hands.glb", os.path.getsize(OUT + "hands.glb") // 1024, "KB", sum(len(F2[K2 == m]) for m in range(3)), "Dreiecke")
# Haut: Poren und Hautlinien (Zellmuster), Aederchen, Flecken; nahtlos
SZ = 1024; rng = np.random.default_rng(3); y, x = np.mgrid[0:SZ, 0:SZ] / SZ
def cells(n):
    pt = rng.random((n * n, 2)); gx, gy = np.meshgrid(np.arange(n), np.arange(n)); c = (np.stack([gx.ravel(), gy.ravel()], 1) + pt) / n; d1 = np.full((SZ, SZ), 9.); d2 = d1.copy(); g = np.zeros((n, n, 2)); g[gy.ravel(), gx.ravel()] = c; cx, cy = (x * n).astype(int), (y * n).astype(int)
    for a in (-1, 0, 1):
        for e in (-1, 0, 1): q = g[(cy + e) % n, (cx + a) % n]; ox = np.floor((cx + a) / n); oy = np.floor((cy + e) / n); d = np.hypot(x - q[..., 0] - ox, y - q[..., 1] - oy) * n; m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); d1 = np.where(m, d, d1)
    return d1, d2 - d1
def soft(n, o=4):
    f = np.fft.fftfreq(SZ) * SZ; r = np.hypot(*np.meshgrid(f, f)); s = np.fft.ifft2(np.fft.fft2(rng.normal(size=(SZ, SZ))) * np.exp(-(r / n) ** 2)).real; return (s - s.mean()) / s.std()
_, e1 = cells(64); _, e2 = cells(150); lines = np.clip(e1 / .22, 0, 1) * .6 + np.clip(e2 / .25, 0, 1) * .4; blot = soft(5); fine = soft(40); red = soft(9)
base = np.array([.80, .60, .49]); t = 1 + (lines - .8)[..., None] * .16 + blot[..., None] * .025 + fine[..., None] * .018; c = base * t; c[..., 1:] *= (1 - np.clip(red, -1, 2) * .035)[..., None]; Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(OUT + "handskin_d.jpg", quality=93)
h = lines * 1.0 + fine * .05; gx, gy = np.roll(h, -1, 1) - np.roll(h, 1, 1), np.roll(h, -1, 0) - np.roll(h, 1, 0); nr = np.dstack([-gx * .9, gy * .9, np.ones_like(h)]); nr /= np.linalg.norm(nr, axis=2, keepdims=True); Image.fromarray(((nr * .5 + .5) * 255).astype(np.uint8)).save(OUT + "handskin_n.jpg", quality=95)
ro = np.clip(.5 + (1 - lines) * .2 + blot * .03, 0, 1); Image.fromarray((np.dstack([np.clip(.75 + lines * .25, 0, 1), ro, np.zeros_like(ro)]) * 255).astype(np.uint8)).save(OUT + "handskin_a.jpg", quality=92)
