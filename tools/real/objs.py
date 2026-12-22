# Eigene detaillierte Modelle: Autos, Baeume, Stoff, Laub, Haeuser
from lib import *
import lib
def lathe(prof, n=24, axis="x"):
    """Rotationskoerper: prof = [(entlang, radius)]"""
    vs = []; fs = []; uv = []
    for i, (a, r) in enumerate(prof):
        for k in range(n + 1): t = k * math.tau / n; vs.append((a, r * math.cos(t), r * math.sin(t))); uv.append((k / n * 4, i / len(prof)))
    m = n + 1
    for i in range(len(prof) - 1):
        for k in range(n): fs.append((i * m + k, i * m + k + 1, (i + 1) * m + k + 1, (i + 1) * m + k))
    return vs, fs, uv
class Bag:
    """sammelt Teile mit Material, gibt am Ende ein Objekt je Material aus (mesh_prop)"""
    def __init__(s, pos, yaw=0, scale=1): a = math.radians(yaw); s.R = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]]) * scale; s.p = V(*pos); s.m = {}
    def add(s, vs, fs, uv, mat, smooth=True, flip=False):
        d = s.m.setdefault((mat, smooth), ([], [], [])); o = len(d[0]); d[0].extend(tuple(s.R @ np.asarray(v, float) + s.p) for v in vs); d[1].extend(tuple(o + i for i in (f[::-1] if flip else f)) for f in fs); d[2].extend(uv)
    def box(s, lo, hi, mat, bev=.0, uvs=1.0):
        g = Geo(); g.box(lo, hi, mat, bev=bev)
        for f in g.f: s.add(f[0], [tuple(range(len(f[0])))], f[1], mat, False)
    def geo(s, g):
        for f in g.f: s.add(f[0], [tuple(range(len(f[0])))], f[1], f[2], False)
    def outward(s, L, H, wheels, r):
        """Autoflaechen nach aussen drehen: Blech weg von der Mittelachse, Radhaus zum Rad, Reifen weg von der Achse"""
        Ri = np.linalg.inv(s.R)
        for (mat, sm), (v, f, u) in s.m.items():
            P = (np.array(v) - s.p) @ Ri.T
            for i, q in enumerate(f):
                p = P[list(q)]; c = p.mean(0); n = np.cross(p[1] - p[0], p[2] - p[0])
                if np.linalg.norm(n) < 1e-12 and len(q) > 3: n = np.cross(p[2] - p[0], p[3] - p[0])
                w = min(wheels, key=lambda z: abs(z - c[2])); near = abs(c[2] - w) < r * 1.35 and c[1] < 2 * r + .08
                if mat in ("tyre",): o = np.array([0, c[1] - r, c[2] - w]) if abs(math.hypot(c[1] - r, c[2] - w)) > r * .93 else np.array([c[0], 0, 0])
                elif mat == "rim": o = np.array([c[0], 0, 0])
                elif mat == "rubber" and near and c[1] < 2 * r + .02: o = np.array([0, r - c[1], w - c[2]])
                else: o = c - np.array([0, H * .42, max(-L / 2 + .7, min(L / 2 - .7, c[2]))])
                if n @ o < 0: f[i] = tuple(q[::-1])
    def out(s, name):
        r = []
        for (mat, sm), (v, f, u) in s.m.items(): r.append(mesh_prop(name, v, f, u, mat, sm))
        return r
def grid(fn, nu, nv, uvs=(1, 1)):
    vs = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]; uv = [(i / nu * uvs[0], j / nv * uvs[1]) for j in range(nv + 1) for i in range(nu + 1)]; m = nu + 1
    return vs, [(j * m + i, j * m + i + 1, (j + 1) * m + i + 1, (j + 1) * m + i) for j in range(nv) for i in range(nu)], uv

CARS = {  # L, W, H, Guertellinie, Radstand vorn/hinten (z), Dach hinten/vorn, Scheibenfuss hinten/vorn, Haube, Heck
"wagon": dict(L=4.9, W=1.8, H=1.42, belt=.9, wf=1.42, wr=-1.38, roof=(-2.12, .42), base=(-2.32, .98), hood=.86, tail=.9, r=.32),
"hatch": dict(L=3.95, W=1.64, H=1.39, belt=.9, wf=1.22, wr=-1.2, roof=(-1.38, .3), base=(-1.8, .85), hood=.86, tail=.88, r=.29),
"sedan": dict(L=4.6, W=1.74, H=1.4, belt=.92, wf=1.36, wr=-1.34, roof=(-1.0, .3), base=(-1.5, .9), hood=.88, tail=.95, r=.31),
"pickup": dict(L=5.1, W=1.84, H=1.72, belt=1.08, wf=1.6, wr=-1.55, roof=(-.35, .55), base=(-.5, 1.05), hood=1.02, tail=1.08, r=.36)}
def car(kind, pos, yaw, paint, rust=False, lit=False):
    c = CARS[kind]; b = Bag(pos, yaw); L, W, H, belt, r = c["L"], c["W"] / 2, c["H"], c["belt"], c["r"]; zr, zf = -L / 2, L / 2; Ra = r + .055
    ss = lambda e0, e1, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - e0) / (e1 - e0))))
    def top(z): return c["tail"] + (belt - c["tail"]) * ss(c["base"][0] - .1, c["base"][0] + .1, z) if z < 0 else belt + (c["hood"] - belt) * ss(c["base"][1] - .05, c["base"][1] + .1, z) - .07 * ss(c["base"][1] + .2, zf, z) ** 2
    def wid(z): e = min(z - zr, zf - z); return W * (.93 + .07 * ss(0, .7, e)) - .05 * (1 - ss(0, .12, e))
    def sill(z):
        y = .2 + .06 * (1 - ss(0, .5, min(z - zr, zf - z)))
        for w in (c["wf"], c["wr"]):
            d = abs(z - w)
            if d < Ra: y = max(y, r + math.sqrt(Ra * Ra - d * d))
        return y
    zs = sorted(set(np.round(np.concatenate([np.linspace(zr, zf, 90)] + [np.linspace(w - Ra - .004, w + Ra + .004, 30) for w in (c["wf"], c["wr"])]), 4)))
    sec = []
    for z in zs:
        w, t, y0 = wid(z), top(z), sill(z); h = t - y0; P = [(w * .955, y0), (w * .985, y0 + min(.05, h * .2)), (w, y0 + h * .35), (w * 1.0, t - .19 if h > .4 else y0 + h * .5), (w * .985, t - .16 if h > .4 else y0 + h * .55), (w * .972, t - .035), (w * .945, t - .008), (w * .86, t + .012), (w * .45, t + .03), (0, t + .036)]
        sec.append(P)
    np_ = len(sec[0])
    for sd in (1, -1):
        vs = [(sd * x, y, z) for z, P in zip(zs, sec) for x, y in P]; uv = [(z / 1.5, (y + (W - abs(x)) * .6) / 1.5) for x, y, z in vs]; fs = [(i * np_ + k, i * np_ + k + 1, (i + 1) * np_ + k + 1, (i + 1) * np_ + k) for i in range(len(zs) - 1) for k in range(np_ - 1)]
        if kind == "pickup": fs = [f for f in fs if not (zs[f[0] // np_] < c["base"][0] - .02 and f[0] % np_ >= 7)]
        b.add(vs, fs, uv, paint, True, flip=sd > 0)
        for z, P, fl in ((zr, sec[0], sd < 0), (zf, sec[-1], sd > 0)):      # Front- und Heckplatte
            vs = [(sd * x, y, z) for x, y in P] + [(0, P[0][1], z)]; b.add(vs, [tuple(range(len(vs)))], [(x / 1.5, y / 1.5) for x, y, _ in vs], paint, False, flip=not fl)
        for w in (c["wf"], c["wr"]):          # Radhaus
            v2, f2, u2 = grid(lambda s, t: (sd * (wid(w) * .97 - t * .34), r + math.sin(math.pi * s) * Ra, w - math.cos(math.pi * s) * Ra), 16, 1); b.add(v2, f2, u2, "rubber", True, flip=sd < 0)
            prof = [(-.095, r * .62), (-.1, r * .9), (-.08, r * .985), (-.03, r), (.03, r), (.08, r * .985), (.1, r * .9), (.095, r * .66)]; v2, f2, u2 = lathe(prof, 32); X = sd * (W - .125); fix = lambda q: (X + (q[0] * sd), q[1] + r, q[2] + w)
            b.add([fix(q) for q in v2], f2, u2, "tyre", True, flip=sd < 0)
            prof = [(.095, r * .66), (.085, r * .63), (.05, r * .6), (.045, r * .45), (.06, r * .3), (.075, r * .2), (.078, .001)]; v2, f2, u2 = lathe(prof, 32); b.add([fix(q) for q in v2], f2, u2, "rim", True, flip=sd < 0)
            for k in range(8): a = k * math.tau / 8; y, zz = r + math.cos(a) * r * .47, w + math.sin(a) * r * .47; x0, x1 = sorted((X + sd * .046, X + sd * .05)); b.box((x0, y - .018, zz - .018), (x1, y + .018, zz + .018), "black")
    b.box((-W * .9, .2, zr + .2), (W * .9, .24, zf - .2), "black"); 
    # Kabine
    rb, rf = c["roof"]; bb, bf = c["base"]; tw = W * .955; tr = W * .74; y0 = belt - .01; yr = H - .055
    cor = lambda sd, t, z0, z1: (sd * (tw + (tr - tw) * t), y0 + (yr - y0) * t, z0 + (z1 - z0) * t)
    def pane(A, B_, C, D, cuts, nrm_flip, inset=.045, gl="car_glass"):
        """A unten links, B unten rechts, C oben rechts, D oben links; cuts = Trennstellen 0..1"""
        A, B_, C, D = map(lambda q: V(*q), (A, B_, C, D)); P = lambda u, v: (A + (B_ - A) * u) * (1 - v) + (D + (C - D) * u) * v; n = np.cross(B_ - A, D - A); n = n / np.linalg.norm(n) * (-1 if nrm_flip else 1); w, h = np.linalg.norm(B_ - A), np.linalg.norm(D - A); iu, iv = inset / w, inset / h; e = [0] + list(cuts) + [1]; Q = []
        for i in range(len(e) - 1): Q.append((e[i] + iu, e[i + 1] - iu))
        def q4(u0, u1, v0, v1, m, off=0, off2=None): 
            vs = [P(u0, v0) + n * off, P(u1, v0) + n * off, P(u1, v1) + n * off, P(u0, v1) + n * off]; b.add(vs, [(0, 1, 2, 3)], [(0, 0), (1, 0), (1, 1), (0, 1)], m, False, flip=nrm_flip)
        q4(0, 1, 0, iv, paint); q4(0, 1, 1 - iv, 1, paint); last = 0
        for u0, u1 in Q: q4(last, u0, iv, 1 - iv, paint); q4(u0, u1, iv, 1 - iv, "rubber", -.004); g = .012; q4(u0 + g / w, u1 - g / w, iv + g / h, 1 - iv - g / h, gl, -.002); last = u1
        q4(last, 1, iv, 1 - iv, paint)
    dc = {"wagon": (.3, .56), "hatch": (.42,), "sedan": (.16, .52), "pickup": ()}[kind]
    for sd in (1, -1):
        a, d, e, f = cor(sd, 0, bb, rb), cor(sd, 0, bf, rf), cor(sd, 1, bf, rf), cor(sd, 1, bb, rb); pane(a, d, e, f, dc, sd > 0)
    pane(cor(1, 0, bf, rf), cor(-1, 0, bf, rf), cor(-1, 1, bf, rf), cor(1, 1, bf, rf), (), True, .05); pane(cor(-1, 0, bb, rb), cor(1, 0, bb, rb), cor(1, 1, bb, rb), cor(-1, 1, bb, rb), (), True, .06)
    v2, f2, u2 = grid(lambda s, t: ((s * 2 - 1) * tr, yr + .055 * (1 - abs(s * 2 - 1) ** 5) * (1 - abs(t * 2 - 1) ** 9) ** .5, rb + (rf - rb) * t), 14, 14, (1, 2)); b.add(v2, f2, u2, paint, True, flip=True)
    # Anbauteile
    for z, sg in ((zf, 1), (zr, -1)):
        a, d = sorted((z - sg * .05, z + sg * .075)); b.box((-W * .99, .36, a), (W * .99, .5, d), "bumper", bev=.025); b.box((-W * .96, .395, min(z + sg * .07, z + sg * .083)), (W * .96, .43, max(z + sg * .07, z + sg * .083)), "rubber")
        a, d = sorted((z + sg * .078, z + sg * .084)); b.box((-.26, .39, a), (.26, .5, d), "white", bev=.002); b.box((-.24, .405, min(z + sg * .085, z + sg * .086)), (.24, .485, max(z + sg * .085, z + sg * .086)), "t:plate" if 0 else "sheet")
    yh = c["hood"] - .2 if kind != "pickup" else .72; f0, f1 = zf - .01, zf + .012
    b.box((-W * .52, yh - .06, f0), (W * .52, yh + .06, f1), "black")
    for k in range(6): b.box((-W * .52, yh - .055 + k * .021, f1), (W * .52, yh - .047 + k * .021, f1 + .006), "chrome")
    for sd in (1, -1):
        a, d = sorted((sd * W * .55, sd * W * .9)); b.box((a, yh - .075, f0), (d, yh + .075, f1 + .006), "chrome", bev=.006); b.box((a + .015, yh - .06, f1), (d - .015, yh + .06, f1 + .02), "headlight_on" if lit else "headlight", bev=.012)
        a, d = sorted((sd * W * .62, sd * W * .93)); yt = c["tail"] - .22; b.box((a, yt - .09, zr - .014), (d, yt + .09, zr + .01), "taillight", bev=.008); b.box((a, yt - .02, zr - .018), (d, yt + .02, zr), "rubber")
        X = sd * (W + .004); xa, xb = sorted((X - sd * .03, X)); lines = {"wagon": (-1.0, -.12, .8), "hatch": (-.35, .72), "sedan": (-.98, -.1, .78), "pickup": (-.35, .92)}[kind]
        for z in lines: b.box((xa, .3 if abs(z - c["wr"]) > Ra + .02 else r + Ra, z - .004), (xb, belt - .03, z + .004), "black")
        b.box((xa, .27, min(lines)), (xb, .278, max(lines)), "black"); b.box((min(X, X + sd * .012), .52, zr + .15), (max(X, X + sd * .012), .555, c["wr"] - Ra - .02), "rubber"); b.box((min(X, X + sd * .012), .52, c["wr"] + Ra + .02), (max(X, X + sd * .012), .555, c["wf"] - Ra - .02), "rubber"); b.box((min(X, X + sd * .012), .52, c["wf"] + Ra + .02), (max(X, X + sd * .012), .555, zf - .15), "rubber")
        for z in lines[:-1]: b.box((min(X, X + sd * .02), belt - .16, z + (lines[1] - lines[0]) * .06), (max(X, X + sd * .02), belt - .13, z + .16), "chrome", bev=.005)
        x0, x1 = sorted((sd * (W * .9), sd * (W + .15))); b.box((x0, belt + .02, bf - .22), (x1, belt + .13, bf - .12), "rubber", bev=.02)
    b.box((-W * .5, top(bf + .05) + .012, bf + .02), (W * .5, top(bf + .05) + .02, bf + .05), "rubber")
    if kind == "wagon":
        for sd in (1, -1): b.box((sd * tr * .85 - .015, H + .03, rb + .2), (sd * tr * .85 + .015, H + .055, rf - .3), "chrome", bev=.005)
    if kind == "pickup": 
        zb = c["base"][0]; b.box((-W * .85, .55, zr + .06), (W * .85, .6, zb), "rust")
        for sd in (1, -1): x0, x1 = sorted((sd * W * .84, sd * W * .87)); b.box((x0, .55, zr + .05), (x1, belt + .01, zb), "rust")
        b.box((-W * .85, .55, zr + .03), (W * .85, belt, zr + .06), "rust")
    b.outward(L, H, (c["wf"], c["wr"]), r); return b.out("car")

# --- Winterbaeume ----------------------------------------------------------------
_trees = {}
TWIGS = 4          # belaubte Baeume brauchen die feinsten Zweige nicht (3)
def tree_data(seed, H):
    if seed in _trees: return _trees[seed]
    R = random.Random(seed); vs = []; fs = []; uv = []; tw = []
    def tube(p0, d, L, r0, r1, seg, sides, lvl, wob):
        pts = [p0]; dirs = [d]; p = p0.copy(); step = L / seg
        for i in range(seg): d = d + Vector((R.gauss(0, wob), R.gauss(0, wob), R.gauss(0, wob) + (.06 if lvl > 0 else 0))); d.normalize(); p = p + d * step; pts.append(p.copy()); dirs.append(d.copy())
        base = len(vs); ref = Vector((1, 0, 0)) if abs(d.x) < .8 else Vector((0, 1, 0))
        for i, (q, e) in enumerate(zip(pts, dirs)):
            a = e.cross(ref).normalized(); b_ = e.cross(a); r = r0 + (r1 - r0) * i / seg
            if lvl == 0 and i == 0: r *= 1.7
            for k in range(sides + 1): t = k * math.tau / sides; vs.append(q + (a * math.cos(t) + b_ * math.sin(t)) * r); uv.append((k / sides * max(1, round(r0 * 6.28)), i * step))
        m = sides + 1
        for i in range(seg):
            for k in range(sides): fs.append((base + i * m + k, base + (i + 1) * m + k, base + (i + 1) * m + k + 1, base + i * m + k + 1))
        return pts, dirs
    def grow(p, d, L, r, lvl):
        seg = [8, 5, 3, 2, 1][lvl]; sides = [9, 5, 3, 2, 2][lvl]; r1 = r * (.45 if lvl == 0 else .3); pts, dirs = tube(p, d, L, r, r1, seg, sides, lvl, [.05, .12, .16, .2, .2][lvl])
        if lvl >= TWIGS: return
        n = [9, 7, 5, 3][lvl]
        for i in range(n):
            t = (.3 + .7 * (i + R.random()) / n) if lvl == 0 else (.18 + .8 * (i + R.random() * .8) / n); j = min(seg - 1, int(t * seg)); f = t * seg - j; q = pts[j].lerp(pts[j + 1], f); e = dirs[j]
            ax = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))); ax = (ax - e * ax.dot(e)).normalized(); ang = math.radians(R.uniform(32, 62)); nd = (e * math.cos(ang) + ax * math.sin(ang)); nd.z += .12; nd.normalize()
            grow(q, nd, L * R.uniform(.42, .62) * (1.15 - t * .45), (r + (r1 - r) * t) * R.uniform(.45, .62), lvl + 1)
        grow(pts[-1], dirs[-1], L * .5, r1, lvl + 1)
    grow(Vector((0, 0, -.1)), Vector((R.gauss(0, .03), R.gauss(0, .03), 1)).normalized(), H * .5, H * .026, 0)
    print("baum", seed, len(fs) * 2, "dreiecke"); _trees[seed] = (vs, fs, uv); return _trees[seed]
def tree(pos, seed, scale=1, yaw=0, mat="bark", H=8.5):
    k = ("tree", seed)
    if k not in lib._lib:
        v, f, u = tree_data(seed, H); me = bpy.data.meshes.new("tree"); me.from_pydata(v, [], f); l = me.uv_layers.new(name="UVMap"); idx = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", idx); l.data.foreach_set("uv", np.array(u, np.float32)[idx].ravel()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.materials.append(bmat(mat)); lib._lib[k] = me
    o = bpy.data.objects.new("tree", lib._lib[k]); o.matrix_world = Matrix.Translation(B(pos)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Scale(scale, 4); bpy.context.collection.objects.link(o); PROPS.append(o); return o

# --- Stoff -------------------------------------------------------------------------
def noise2(x, y, s=0):
    f = lambda i, j: (math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453) % 1; i, j = math.floor(x), math.floor(y); u, v = x - i, y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    return (f(i, j) * (1 - u) + f(i + 1, j) * u) * (1 - v) + (f(i, j + 1) * (1 - u) + f(i + 1, j + 1) * u) * v
def cloth(fn, nu, nv, mat, uvs=(2, 2), flip=False):
    v, f, u = grid(fn, nu, nv, uvs); return mesh_prop("cloth", v, [q[::-1] for q in f] if flip else f, u, mat)
def curtain(x0, x1, y0, y1, z, sd, mat="curtain", n=None, dep=.035):
    n = n or int((x1 - x0) / .11); w = x1 - x0; cloth(lambda s, t: (x0 + w * s + math.sin(s * n * 6.283 + t * 2) * .012, y0 + (y1 - y0) * t, z + sd * (math.sin(s * n * 6.283 + noise2(s * 9, t * 2) * 1.6) * dep * (1.15 - t * .5) + dep)), n * 8, 8, mat, (w * 1.6, y1 - y0), flip=sd < 0)
