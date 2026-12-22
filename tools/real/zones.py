# Aufruf: blender -b --python tools/real/zones.py -- <zone> [preview]
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import lib
from objs import *
D = json.load(open(WORK + "world.json")); MK = D["marks"]
argv = sys.argv[sys.argv.index("--") + 1:]; ZONE = argv[0]; PREV = "preview" in argv; FAST = "fast" in argv

def gname(q): return D["groups"][q["g"]]["name"]
def quads(groups, lo=None, hi=None, skip=(), layer=None):
    """aufgezeichnete Flaechen in Weltkoordinaten"""
    for q in D["quads"] + D["tris"]:
        if gname(q) not in groups or (layer and not q["l"] & layer): continue
        if q["t"] >= 0 and MK[q["t"]]["kind"] in skip: continue
        x = D["groups"][q["g"]]["xf"]; P = [np.array(x[0]) * p[0] + np.array(x[1]) * p[1] + np.array(x[2]) * p[2] + np.array(x[3]) for p in q["p"]]; c = sum(P) / len(P); n = np.cross(P[1] - P[0], P[-1] - P[0]); n = n / (np.linalg.norm(n) + 1e-9)
        if lo is not None:
            t = c + n * .06
            if any(t[i] < lo[i] or t[i] > hi[i] for i in range(3)): continue
        yield q, P, c, n
def marks(kind, groupbox=None):
    for m in MK:
        if m["kind"] == kind: yield m["data"], m
def add(g, q, P, mat=None, uv="auto"):
    m = mat or q["m"]
    if len(P) == 3: g.tri(*P, m); return
    g.quad(*P, m, uv=q["uv"] if uv == "auto" and q.get("uv") else None)
def school_wall(g, q, P):
    """Olsockel bis 1,35 m, darueber heller Putz, dazwischen ein schmaler Strich"""
    a, b, c, d = P; y0, y1 = a[1], d[1]
    if abs(a[1] - b[1]) > .01 or y1 <= y0: return add(g, q, P)
    def cut(lo, hi, m):
        lo, hi = max(lo, y0), min(hi, y1)
        if hi - lo < .005: return
        f = lambda p, r, y: p + (r - p) * (y - y0) / (y1 - y0); g.quad(f(a, d, lo), f(b, c, lo), f(b, c, hi), f(a, d, hi), m)
    cut(0, 1.33, "school_low"); cut(1.33, 1.36, "black"); cut(1.36, 9, "school_wall")
def baseboard(g, p0, p1, n, h=.09, t=.015, mat="wood_dark", y=0):
    p0, p1, n = V(*p0), V(*p1), V(*n); a = p0 + n * t; b = p1 + n * t; u = V(0, h, 0); Y = V(0, y, 0)
    if np.cross(b - a, u) @ n < 0: a, b, p0, p1 = b, a, p1, p0
    g.quad(a + Y, b + Y, b + u + Y, a + u + Y, mat); g.quad(a + u + Y, b + u + Y, p1 + u * 1.08 + Y, p0 + u * 1.08 + Y, mat)
def casing(g, axis, at, c, w, y0, y1, face, d=.09, t=.02, mat="trim", bottom=False):
    """Zierleiste um eine Oeffnung; face = +1/-1 Seite"""
    z0, z1 = (at, at + t) if face > 0 else (at - t, at); L, Rr = c - w / 2, c + w / 2; bx = (lambda lo, hi: g.box((lo[0], lo[1], z0), (hi[0], hi[1], z1), mat, bev=.006)) if axis == "x" else (lambda lo, hi: g.box((z0, lo[1], lo[0]), (z1, hi[1], hi[0]), mat, bev=.006))
    bx((L - d, y0 - (d if bottom else 0)), (L, y1 + d)); bx((Rr, y0 - (d if bottom else 0)), (Rr + d, y1 + d)); bx((L, y1), (Rr, y1 + d))
    if bottom: bx((L, y0 - d), (Rr, y0))
def sash(g, axis, at, c, w, y0, y1, nx=2, ny=2, t=.045, m=.022, dep=.05, mat="frame", glass=True):
    """Fensterfluegel mit Sprossen, Glas als eigenes Material"""
    L, Rr = c - w / 2, c + w / 2
    def bx(a, b, dd): g.box((a[0], a[1], at - dd / 2), (b[0], b[1], at + dd / 2), mat, bev=.004) if axis == "x" else g.box((at - dd / 2, a[1], a[0]), (at + dd / 2, b[1], b[0]), mat, bev=.004)
    bx((L, y0), (L + t, y1), dep); bx((Rr - t, y0), (Rr, y1), dep); bx((L + t, y0), (Rr - t, y0 + t), dep); bx((L + t, y1 - t), (Rr - t, y1), dep)
    for i in range(1, nx): x = L + w * i / nx; bx((x - m, y0 + t), (x + m, y1 - t), dep * .8)
    for i in range(1, ny): y = y0 + (y1 - y0) * i / ny; bx((L + t, y - m * .7), (Rr - t, y + m * .7), dep * .6)
def radiator(g, x0, x1, y0, y1, z0, z1, mat="metal_white"):
    n = int((x1 - x0) / .06); w = (x1 - x0) / n
    for i in range(n): g.box((x0 + i * w + .006, y0, z0 + .02), (x0 + (i + 1) * w - .006, y1, z1), mat, bev=.014, skip="nz", dens=.5)
    for y in (y0 + .06, y1 - .06): g.box((x0, y - .02, z0 + .035), (x1, y + .02, z1 - .03), mat, dens=.4)
    g.cyl((x1 + .02, 0, z0 + .05), .012, y1 - .04, 8, mat, caps=False); g.cyl((x0 - .02, 0, z0 + .05), .012, y0 + .1, 8, mat, caps=False)
def paper(g, x, y, z, yaw, w=.21, h=.297, mat="t:note_small", col=(1, 1, 1)):
    c, s = math.cos(yaw), math.sin(yaw); P = lambda u, v: (x + u * c - v * s, y + rnd.uniform(0, .004), z + u * s + v * c); g.quad(P(-w / 2, h / 2), P(w / 2, h / 2), P(w / 2, -h / 2), P(-w / 2, -h / 2), mat, uv=(0, 0, 1, 1), col=col, dens=.6)
def dummy(lo, hi, c=(.3, .3, .3)):
    me = bpy.data.meshes.new("dummy"); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("dummy", me); lo, hi = V(*lo) + .006, V(*hi) - .006; m = (lo + hi) / 2; s = hi - lo; o.location = B(m); o.scale = (s[0], s[2], s[1]); bpy.context.collection.objects.link(o)
    mt = bpy.data.materials.new("d"); mt.use_nodes = True; mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1); me.materials.append(mt); return o

def fluoro(g, x, z, on, along="x", y=3.2, L=1.24):
    hx, hz = (L / 2, .09) if along == "x" else (.09, L / 2); g.box((x - hx, y - .055, z - hz), (x + hx, y, z + hz), "metal_white", skip="py", bev=.008, dens=.6); m = "lamp_cold" if on else "lamp_off"
    for s in (-.04, .04):
        if along == "x": g.cyl((x - hx + .04, y - .078, z + s), .014, L - .08, 8, m, axis="x", caps=False)
        else: g.cyl((x + s, y - .078, z - hz + .04), .014, L - .08, 8, m, axis="z", caps=False)
    if on: light("AREA", (x, y - .1, z), 26, (.9, 1, .93), L * .9 if along == "x" else .12, (x, 0, z), .12 if along == "x" else L * .9)

def finish(name, g, size, dens, extra=None, samples=256, rng=4.0, cams=(), meta=None, probes=None):
    """backt und schreibt eine Zone. extra: Teile, die die Handlung schaltet; probes: (x0, z0, x1, z1, Schritt, Hoehe)"""
    arch, img = build_arch(g, name, size, dens); pr = join_props(name + "_props")
    if PREV:
        for i, c in enumerate(cams): shot(WORK + "prev_%s_%d.png" % (name, i), *c)
        return
    s = 24 if FAST else min(samples, 110); meta = dict(meta or {}); meta["range"] = rng
    for _, obs, _p in LIVE:
        for o in obs: o.hide_render = True
    bake(arch, img, pr, name, s, rng)
    objs = [arch, pr]
    for k, o in (extra or {}).items(): o.name = "node_" + k; bake(None, None, o, name + k, s, rng); objs.append(o)
    if probes:
        x0, z0, x1, z1, st, y = probes; nx, nz = int((x1 - x0) / st) + 1, int((z1 - z0) / st) + 1; meta["probes"] = bake_probes(probe_mesh((x0, z0), nx, nz, st, y), (x0, z0), nx, nz, st, y, max(32, s // 2))
    if LIVE: meta["live"] = bake_live(arch, pr, name, size, max(24, s // 2))
    export(objs, name); json.dump(meta, open(OUT + name + ".json", "w"))

# --- Tueren ---------------------------------------------------------------------------
def panel(g, x0, x1, y0, y1, z, sd, mat, dep=.012, b=.016):
    """eingelassene Fuellung mit Schraege; sd = +1/-1 Blickrichtung"""
    P = lambda x, y, d: (x, y, z - sd * d)
    def q(a, b_, c, d): g.quad(a, b_, c, d, mat) if sd > 0 else g.quad(b_, a, d, c, mat)
    X0, X1, Y0, Y1 = x0 + b, x1 - b, y0 + b, y1 - b
    q(P(x0, y0, 0), P(x1, y0, 0), P(X1, Y0, dep), P(X0, Y0, dep)); q(P(X0, Y1, dep), P(X1, Y1, dep), P(x1, y1, 0), P(x0, y1, 0)); q(P(x0, y0, 0), P(X0, Y0, dep), P(X0, Y1, dep), P(x0, y1, 0)); q(P(X1, Y0, dep), P(x1, y0, 0), P(x1, y1, 0), P(X1, Y1, dep)); q(P(X0, Y0, dep), P(X1, Y0, dep), P(X1, Y1, dep), P(X0, Y1, dep))
def grid_face(g, w, h, z, sd, mat, holes):
    """Tuerflaeche als Raster um rechteckige Aussparungen"""
    xs = sorted({0, w, *[v for q in holes for v in q[:2]]}); ys = sorted({0, h, *[v for q in holes for v in q[2:4]]})
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            cx, cy = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
            if any(q[0] < cx < q[1] and q[2] < cy < q[3] for q in holes): continue
            a, b, c, d = (xs[i], ys[j], z), (xs[i + 1], ys[j], z), (xs[i + 1], ys[j + 1], z), (xs[i], ys[j + 1], z); g.quad(a, b, c, d, mat) if sd > 0 else g.quad(b, a, d, c, mat)
def handle(g, x, y, z, sd, mat="chrome", kind="lever", dirx=-1):
    f = lambda d: z + sd * d
    lo = lambda a, b: (min(a, b), max(a, b))
    z0, z1 = lo(f(0), f(.008)); g.box((x - .02, y - .08, z0), (x + .02, y + .08, z1), mat, bev=.004)
    if kind == "lever":
        z0, z1 = lo(f(.006), f(.05)); g.box((x - .009, y - .009, z0), (x + .009, y + .009, z1), mat); z0, z1 = lo(f(.038), f(.054)); a, b = lo(x, x + dirx * .12); g.box((a, y - .009, z0), (b, y + .009, z1), mat, bev=.004)
    else:
        g.cyl((x, y, min(f(.006), f(.04))), .011, .034, 8, mat, axis="z", caps=False)
        for r0, r1, a, b in ((.016, .03, .035, .045), (.03, .032, .045, .06), (.032, .018, .06, .07)):
            if sd > 0: g.cyl((x, y, f(a)), r0, b - a, 12, mat, rt=r1, axis="z")
            else: g.cyl((x, y, f(b)), r1, b - a, 12, mat, rt=r0, axis="z")
def door_leaf(g, style, w, h, t=.05, sides=(1, -1), bar=-1):
    """Tuerblatt lokal: x 0..w, y 0..h, z -t/2..t/2; Schloss bei x = w"""
    H = t / 2; m = {"class": "door_school", "exit": "door_steel", "front": "door_front_w", "back": "door_dark_w", "int": "door_white_w", "dark": "door_dark_w"}[style]
    for sd in sides:
        z = sd * H
        if style == "class":
            hs = [(w * .62, w * .84, h * .52, h * .87)]; grid_face(g, w, h, z, sd, m, hs); x0, x1, y0, y1 = hs[0]
            panel(g, x0, x1, y0, y1, z, sd, "wired", .015, .012); zz = (z, z + sd * .008); g.box((.02, .02, min(zz)), (w - .02, .24, max(zz)), "steel_scuffed", bev=.002)
        elif style == "exit":
            hs = [(w * .2, w * .8, h * .46, h * .88)]; grid_face(g, w, h, z, sd, m, hs); x0, x1, y0, y1 = hs[0]; panel(g, x0, x1, y0, y1, z, sd, "wired", .015, .012)
            zz = (z, z + sd * .006); g.box((.02, .02, min(zz)), (w - .02, .28, max(zz)), "steel_scuffed", bev=.002)
            if sd == bar:      # Druckstange innen
                for x in (.07, w - .07): g.box((x - .025, .98, min(z, z + sd * .07)), (x + .025, 1.06, max(z, z + sd * .07)), "metal_dark", bev=.005)
                g.cyl((.07, 1.02, z + sd * .06), .017, w - .14, 10, "chrome", axis="x")
        else:
            a, b = .11, w - .11; mx = w / 2; r = .045
            if style == "front": hs = [(a, mx - r, .22, .82), (mx + r, b, .22, .82), (a, mx - r, .98, 1.5), (mx + r, b, .98, 1.5)] + [(a + k * (b - a) / 3 + .02, a + (k + 1) * (b - a) / 3 - .02, 1.62, 1.88) for k in range(3)]
            else: hs = [(a, mx - r, .2, .86), (mx + r, b, .2, .86), (a, mx - r, 1.04, h - .13), (mx + r, b, 1.04, h - .13)]
            grid_face(g, w, h, z, sd, m, hs)
            for i, q in enumerate(hs): panel(g, *q, z, sd, "pane_dark" if style == "front" and i > 3 else m, .014, .02)
        handle(g, w - .07, 1.02, z, sd, "brass" if style in ("front", "back", "int", "dark") else "chrome", "knob" if style in ("front", "back", "int", "dark") else "lever")
    g.quad((w, 0, H), (w, 0, -H), (w, h, -H), (w, h, H), m); g.quad((0, 0, -H), (0, 0, H), (0, h, H), (0, h, -H), m); g.quad((0, h, H), (w, h, H), (w, h, -H), (0, h, -H), m)
def at(g, pos, yaw=0):
    a = math.radians(yaw); m = np.eye(4); m[0, 0] = m[2, 2] = math.cos(a); m[0, 2] = math.sin(a); m[2, 0] = -math.sin(a); m[:3, 3] = pos; k = g.xf.copy(); g.xf = k @ m; return k

# --- Schule innen -------------------------------------------------------------------
def school_desk(x, z, psx=True):
    s = .72 / .55; put("SchoolDesk_01", (x, 0, z), 90, (.76, .863, 1.0), tris=1100)
def school_chair(x, z, yaw=0): put("SchoolChair_01", (x + .02, 0, z), yaw, (.78, .84, .72), tris=1300)

def class_():
    reset(); EMIT["lamp_cold"] = ((.9, 1, .93), 9); sky("belfast_sunset_puresky", 1.3, rot=SKY["belfast_sunset_puresky"]["bl"]); light("SUN", (-8, 3.9, -6.0), 7.5, (1, .62, .34), .012, (0, 0, 0)); g = Geo()
    lo, hi = (0, 0, -.25), (9, 3.2, 7.0)
    for q, P, c, n in quads(("school",), lo, hi, skip=("desk", "chair", "lampbox", "window")):
        m = q["m"]
        if m in ("sunpatch", "black", "metal_white", "c:clock", "t:notebook") or (c[0] < 2.0 and c[1] < 1.2 and 3.5 < c[2] < 5.8 and m in ("wood", "wood_dark", "desk", "metal_dark")) or (c[0] < .15 and .7 < c[1] < .9): continue
        if m == "school_wall": school_wall(g, q, P)
        else: add(g, q, P)
    # Fenster: tiefe Laibung, Holzrahmen, breite Fensterbank
    for wx in (2.0, 4.5, 7.0):
        for (a, b) in ((wx - .9, wx - .015), (wx + .015, wx + .9)): sash(g, "x", -.12, (a + b) / 2, b - a, 1.0, 2.5, 1, 2)
        g.box((wx - 1.0, .955, -.2), (wx + 1.0, .995, .13), "trim", bev=.01); casing(g, "x", 0, wx, 1.8, 1.0, 2.5, 1)
        g.quad((wx - .9, 1, 0), (wx - .9, 1, -.2), (wx - .9, 2.5, -.2), (wx - .9, 2.5, 0), "trim"); g.quad((wx + .9, 1, -.2), (wx + .9, 1, 0), (wx + .9, 2.5, 0), (wx + .9, 2.5, -.2), "trim"); g.quad((wx - .9, 2.5, -.2), (wx + .9, 2.5, -.2), (wx + .9, 2.5, 0), (wx - .9, 2.5, 0), "trim")
        radiator(g, wx - .7, wx + .7, .15, .78, .02, .15); g.cyl((wx - .86, 2.62, .05), .025, 1.72, 10, "sheet", axis="x"); 
        for k in range(9): # halb gezogenes Rollo
            y1 = 2.62 - k * .02
        g.quad((wx - .85, 2.62 - rnd.uniform(.25, .6), .03), (wx + .85, 2.4, .03), (wx + .85, 2.62, .03), (wx - .85, 2.62, .03), "sheet") if wx > 4 else None
    # Sockelleisten, Tuerrahmen, Tafelrahmen + Ablage
    baseboard(g, (0, 0, 0), (9, 0, 0), (0, 0, 1)); baseboard(g, (0, 0, 0), (0, 0, 7), (1, 0, 0)); baseboard(g, (9, 0, 0), (9, 0, 7), (-1, 0, 0)); baseboard(g, (1.99, 0, 7), (9, 0, 7), (0, 0, -1)); baseboard(g, (0, 0, 7), (.81, 0, 7), (0, 0, -1)); casing(g, "x", 7.0, 1.4, 1.0, 0, 2.1, -1)
    g.quad((.025, .85, 5.3), (.025, .85, 1.7), (.025, 2.35, 1.7), (.025, 2.35, 5.3), "board_dyn", uv=(0, 0, 1, 1), dens=1.3)
    for a, b in (((.0, 2.35, 1.64), (.05, 2.41, 5.36)), ((0, .79, 1.64), (.05, .85, 5.36)), ((0, .85, 1.64), (.05, 2.35, 1.7)), ((0, .85, 5.3), (.05, 2.35, 5.36))): g.box(a, b, "wood", bev=.008, skip="nx")
    g.box((.0, .77, 1.7), (.13, .79, 5.3), "wood", bev=.005); g.box((.12, .79, 1.7), (.13, .81, 5.3), "wood")
    for k in range(5): g.cyl((.07, .797, 2.0 + k * .19 + rnd.uniform(-.05, .05)), .006, rnd.uniform(.03, .08), 6, "white", axis="z")
    g.box((.04, .79, 4.6), (.1, .83, 4.78), "fabric", bev=.01)
    # Leitungen, Steckdosen, Lautsprecher
    g.cyl((.03, 2.95, 7 - .03), .011, 8.9, 6, "metal_white", axis="x", caps=False); g.cyl((8.9, 0, 6.97), .011, 2.95, 6, "metal_white", caps=False); g.box((.62, 1.08, 6.985), (.7, 1.16, 7), "white", bev=.004)
    for x in (3.0, 6.0): g.box((x, .28, 6.985), (x + .15, .36, 7), "white", bev=.004)
    g.box((.02, 2.55, 6.2), (.14, 2.85, 6.55), "wood_dark", bev=.01)
    for lz in (1.6, 3.5, 5.4): fluoro(g, 2.6, lz, True); fluoro(g, 6.2, lz, False)
    # Pulte und Stuehle
    for rx in (2.9, 4.2, 5.5, 6.8):
        for cz in (1.2, 2.7, 4.2, 5.7):
            if rx == 6.8 and cz == 2.7: continue
            school_desk(rx, cz); school_chair(rx + .62, cz, -90 + rnd.uniform(-9, 9))
            if (rx, cz) != (6.8, 1.2) and rnd.random() < .55:
                put("binder_notebook", (rx + rnd.uniform(-.06, .06), .765, cz + rnd.uniform(-.15, .15)), rnd.uniform(60, 120), .8, tris=500, parts=None)
            elif rnd.random() < .6: paper(g, rx, .766, cz, rnd.uniform(-.4, .4) + 1.57)
    paper(g, 6.8, .768, 1.15, 1.5708 * 0 + .06, .2, .26, "t:notebook"); paper(g, 6.86, .766, 1.42, .3)
    g.cyl((6.72, .775, 1.33), .0045, .15, 6, "wood", axis="z")
    # Lehrerpult, Schrank, Kram
    put("metal_office_desk", (1.35, 0, 4.7), 90, (.8, .98, .74), tris=2600); put("SchoolChair_01", (.62, 0, 4.7), 90, (.8, .86, .75), tris=1300)
    paper(g, 1.3, .785, 4.5, 1.2); paper(g, 1.42, .787, 4.62, 1.7); put("book_encyclopedia_set_01", (1.3, .78, 5.2), 10, 1.0, tris=1500, parts=["01", "02"]) if 0 else None
    put("wooden_bookshelf_worn", (8.72, 0, 3.4), -90, (.8, .92, .75), tris=3500); put("cardboard_box_01", (8.6, 0, 6.55), 12, .95, tris=700); put("cardboard_box_01", (8.62, .33, 6.6), 40, .75, tris=700); put("metal_trash_can", (.35, 0, 6.3), 30, .55, tris=1500, parts=["01"]) if 0 else None
    put("wall_clock", (.05, 2.54, 3.5), 90, 1.3, tris=1400, ground=True)
    for _ in range(9): paper(g, rnd.uniform(2, 8.4), .004, rnd.uniform(.6, 6.6), rnd.uniform(0, 6))
    dummy((-30, -.6, -40), (40, -.05, -.25), (.12, .11, .06)); dummy((-14, 0, -14.6), (30, 2.4, -13.8), (.05, .06, .03)); dummy((.9, 0, 7.05), (1.9, 2.1, 7.1), (.25, .3, .35)); dummy((-.3, 3.2, -.3), (9.3, 3.5, 7.3)); dummy((-.4, -.5, -.2), (-.2, 3.4, 7.2)); dummy((9.2, -.5, -.2), (9.4, 3.4, 7.2)); dummy((-.4, -.3, 7.2), (9.4, 3.4, 7.3)); dummy((-.3, -.5, -.2), (9.3, -.21, 7.2))
    for a, b in ((-.3, 1.1), (2.9, 3.6), (5.4, 6.1), (7.9, 9.3)): dummy((a, 0, -.24), (b, 3.3, -.205))
    dummy((-.3, 0, -.24), (9.3, .95, -.205)); dummy((-.3, 2.5, -.24), (9.3, 3.3, -.205))
    keep = list(PROPS); PROPS.clear(); school_desk(6.8, 2.7); school_chair(7.42, 2.7, -84); gj = join_props("jd"); PROPS.extend(keep)
    finish("class", g, 2048, 95, {"john_desk": gj}, 384, meta={"replaces": ["school", "board", "john_desk"], "box": [-.1, -1, -.1, 9.1, 4, 7.1]}, probes=(.4, .4, 8.8, 6.8, .8, 1.0), cams=[((8.2, 1.25, 1.2), (0, 1.3, 3.4), 90), ((1.2, 1.6, 6.2), (7, .8, .5), 90)])

def locker_row(g, x0, n, z=9.8, W=.45, H=1.9):
    g.box((x0, 0, z + .02), (x0 + n * W, .08, z + .4), "black", skip="py,ny,pz"); g.box((x0, .08, z + .012), (x0 + n * W, H, z + .4), "locker", skip="pz,ny", bev=.004)
    for i in range(n):
        x = x0 + i * W; dz = rnd.uniform(-.002, .003); op = rnd.random() < .05; k = at(g, (x + .006, 0, z + dz), 0 if not op else rnd.uniform(4, 10)); w = W - .012
        g.box((0, .095, -.012), (w, H - .015, .008), "locker", bev=.004, skip="pz")
        for yy in (1.62, .3):
            for s_ in range(5): g.box((.1, yy + s_ * .024, -.016), (w - .1, yy + s_ * .024 + .012, -.011), "locker", skip="pz,px,nx", dens=.5); g.quad((w - .1, yy + s_ * .024 - .008, -.0125), (.1, yy + s_ * .024 - .008, -.0125), (.1, yy + s_ * .024, -.0125), (w - .1, yy + s_ * .024, -.0125), "black", dens=.3)
        g.box((w - .075, .98, -.02), (w - .035, 1.12, -.012), "metal_dark", bev=.003); g.box((w - .062, 1.0, -.036), (w - .048, 1.06, -.02), "chrome", bev=.003); g.box((.13, 1.5, -.0145), (w - .13, 1.55, -.012), "white", dens=.5)
        if rnd.random() < .3: g.box((w - .072, .9, -.03), (w - .04, .94, -.016), "brass", bev=.004)
        if rnd.random() < .16: g.quad((.28, 1.2, -.0135), (.12, 1.2, -.0135), (.12, 1.42, -.0135), (.28, 1.42, -.0135), rnd.choice(["t:note_small", "t:poster_concert", "t:missing"]), uv=(0, 0, 1, 1))
        g.xf = k
def hall():
    reset(); EMIT["lamp_cold"] = ((.86, 1, .9), 7); sky("belfast_sunset_puresky", 1.0, rot=SKY["belfast_sunset_puresky"]["bl"]); g = Geo()
    for q, P, c, n in quads(("school",), (-14.2, -.25, 7.12), (16.2, 3.4, 10.4), skip=("lampbox", "desk", "chair", "window")):
        m = q["m"]
        if m in ("locker", "t:door_class_dark", "red", "sunpatch", "black") or (m == "metal_dark"): continue
        if m == "school_wall": school_wall(g, q, P)
        else: add(g, q, P)
    for x0, x1 in ((-.25, .05), (8.95, 9.25)):       # Stirnseiten der Zwischenwaende
        for y0, y1, m in ((0, 1.33, "school_low"), (1.33, 1.36, "black"), (1.36, 3.2, "school_wall")): g.quad((x0, y0, 7.198), (x1, y0, 7.198), (x1, y1, 7.198), (x0, y1, 7.198), m)
    for x in range(-12, 16, 4): g.quad((x, .0015, 10.2), (x + .02, .0015, 10.2), (x + .02, .0015, 7.2), (x, .0015, 7.2), "black", dens=.2)
    for x0, x1 in ((-14, -10.5), (-9.5, -5), (-4, .85), (1.95, 11.5), (12.5, 16)): baseboard(g, (x0, 0, 7.2), (x1, 0, 7.2), (0, 0, 1), h=.12, mat="rubber")
    baseboard(g, (-2.2, 0, 10.2), (1.4, 0, 10.2), (0, 0, -1), h=.12, mat="rubber"); baseboard(g, (16, 0, 7.2), (16, 0, 10.2), (-1, 0, 0), h=.12, mat="rubber")
    for dx in (-10.0, -4.5, 12.0):
        casing(g, "x", 7.2, dx, 1.0, 0, 2.1, 1); k = at(g, (dx - .5, 0, 7.2)); door_leaf(g, "class", 1.0, 2.1, .05, (1,)); g.xf = k
    casing(g, "x", 7.2, 1.4, 1.0, 0, 2.1, 1); casing(g, "z", 16.0, 8.7, 1.0, 0, 2.1, -1); k = at(g, (16.0, 0, 8.2), -90); door_leaf(g, "class", 1.0, 2.1, .05, (1,)); g.xf = k; casing(g, "z", -14.0, 8.7, 1.7, 0, 2.3, 1, mat="metal_dark")
    n = 0; lx = -12.0
    while lx < 14.5: n += not -2.2 < lx < 1.4; lx += .45
    locker_row(g, -12.0, 22); locker_row(g, 1.5, 28)
    for hx, on in ((-11, 1), (-6, 1), (-1, 1), (4, 0), (9, 1), (14, 1)):
        if hx == -6: fluoro(g, hx, 8.7, False)     # diese Leuchte flackert und leuchtet deshalb in Echtzeit
        else: fluoro(g, hx, 8.7, bool(on))
    for l in [o for o in bpy.data.objects if o.type == "LIGHT"]: l.data.energy = 34
    LIVE.append(("hall_1", [light("AREA", (-6, 3.1, 8.7), 34, size=1.1, aim=(-6, 0, 8.7), size_y=.12)], 1.6))
    # Rohre, Kabelkanal, Rauchmelder, Melder, Loescher
    for z, r in ((7.32, .03), (7.42, .018)): g.cyl((-13.9, 3.02, z), r, 29.8, 8, "metal_white", axis="x", caps=False)
    for x in np.arange(-13, 16, 2.4): g.box((x, 2.98, 7.2), (x + .03, 3.06, 7.45), "metal_dark")
    for x in (-8.5, 1.5, 11.5): g.cyl((x, 3.15, 8.7), .06, .05, 14, "white")
    put("fire_alarm", (2.75, 1.35, 7.24), 0, 1.0, tris=900); put("korean_fire_extinguisher_01", (15.62, .0, 7.42), 0, 1.0, tris=2000)
    put("metal_trash_can", (-13.6, 0, 9.75), 20, .8, tris=2500, parts=["=metal_trash_can", "=metal_trash_can_handle_left", "=metal_trash_can_handle_right"]); put("wall_clock", (-2.6, 2.4, 7.22), 0, 1.25, tris=1400); put("SchoolChair_01", (3.4, 0, 7.55), 8, (.78, .84, .72), tris=1300); put("cardboard_box_01", (15.4, 0, 9.4), 20, 1.2, tris=700)
    for _ in range(26):
        x = rnd.uniform(-13, 15); paper(g, x, .003, rnd.uniform(7.5, 9.7), rnd.uniform(0, 6), mat=rnd.choice(["t:note_small", "t:missing", "t:note_small"]), col=(1, 1, 1))
    for a, b in (((-15, -.5, 6), (-14.1, 3.4, 7.2)), ((-14.3, 3.2, 6.9), (16.3, 3.5, 10.5)), ((-14.3, -.4, 6.9), (16.3, -.21, 10.5)), ((-14.3, -.3, 10.21), (16.3, 3.4, 10.5)), ((-14.3, -.3, 6.6), (.9, 3.4, 7.1)), ((1.9, -.3, 6.6), (16.3, 3.4, 7.1)), ((.9, 2.1, 6.6), (1.9, 3.4, 7.1)), ((.9, 0, 6.9), (1.9, 2.1, 7.05)), ((16.01, -.3, 7), (16.3, 3.4, 10.4)), ((-14.4, 0, 7.8), (-14.15, 2.3, 9.6))): dummy(a, b)
    finish("hall", g, 2048, 70, None, 384, meta={"replaces": [], "box": [-14.1, -1, 7.1, 16.1, 4, 10.3]}, probes=(-13.6, 7.6, 15.7, 9.7, .9, 1.0), cams=[((-13, 1.6, 8.6), (5, 1.3, 8.8), 90), ((8, 1.6, 8.2), (-6, 1.2, 9.2), 90)])

# --- Haus Nr. 17 innen ------------------------------------------------------------------
def skirt(g, x0, x1, z0, z1, y, h, gaps=(), crown=None, mat="trim"):
    """Sockelleiste (und Deckenleiste) rund um einen Raum; gaps = [(Seite, von, bis)]"""
    for side, a, b, n in (("n", x0, x1, (0, 0, 1)), ("s", x0, x1, (0, 0, -1)), ("w", z0, z1, (1, 0, 0)), ("e", z0, z1, (-1, 0, 0))):
        cuts = sorted((q[1], q[2]) for q in gaps if q[0] == side); cur = a; seg = []
        for c0, c1 in cuts: seg.append((cur, c0)); cur = c1
        seg.append((cur, b)); f = (lambda t: (t, 0, z0 if side == "n" else z1)) if side in "ns" else (lambda t: (x0 if side == "w" else x1, 0, t))
        for p, q in seg:
            if q - p > .02: baseboard(g, f(p), f(q), n, h=h, mat=mat, y=y)
        if crown:
            p0, p1 = V(*f(a)), V(*f(b)); N = V(*n); u = V(0, crown, 0); A, B_, C, D_ = p0 + u - V(0, .07, 0), p1 + u - V(0, .07, 0), p1 + u + N * .06, p0 + u + N * .06
            if np.cross(B_ - A, D_ - A) @ N < 0: A, B_, C, D_ = B_, A, D_, C
            g.quad(A, B_, C, D_, mat)
def cupboard(g, lo, hi, face, mat, doors=1, plinth=.08, top=None, knob="brass", drawers=False):
    """Schrank mit Tueren; face = px nx pz nz"""
    x0, y0, z0 = lo; x1, y1, z1 = hi; g.box((x0, y0 + plinth, z0), (x1, y1, z1), mat, bev=.004, mats={"py": top or mat}); s = .03
    g.box((x0 + s, y0, z0 + s), (x1 - s, y0 + plinth, z1 - s), "black", skip="py,ny")
    W = (x1 - x0) if face[1] == "z" else (z1 - z0); H = y1 - y0 - plinth; o = {"pz": ((x0, y0 + plinth, z1), 0), "nz": ((x1, y0 + plinth, z0), 180), "px": ((x1, y0 + plinth, z1), 90), "nx": ((x0, y0 + plinth, z0), -90)}[face]; k = at(g, *o); w = W / doors
    for i in range(doors):
        a, b = i * w + .008, (i + 1) * w - .008; hh = [(.01, H - .01)] if not drawers else [(.01, H * .72), (H * .72 + .012, H - .01)]
        for y0_, y1_ in hh:
            g.box((a, y0_, 0), (b, y1_, .018), mat, bev=.004, skip="nz"); m = min(.06, (y1_ - y0_) * .25); panel(g, a + m, b - m, y0_ + m, y1_ - m, .0185, 1, mat, .008, .012)
            kx = b - .03 if i % 2 == 0 else a + .03; ky = (y0_ + y1_) / 2 if y1_ - y0_ < .4 else (y1_ - .12 if y1 - y0 < 1.2 else (y0_ + y1_) / 2); g.cyl((kx, ky, .018), .006, .015, 8, knob, axis="z", caps=False); g.cyl((kx, ky, .032), .014, .012, 10, knob, rt=.01, axis="z")
    g.xf = k
def painting(g, face, x, y, z, w, h, tex, d=.05):
    s = 1 if face == "px" else -1; a, b = sorted((x, x + s * .035))
    for p, q in (((a, y - h / 2 - d, z - w / 2 - d), (b, y - h / 2, z + w / 2 + d)), ((a, y + h / 2, z - w / 2 - d), (b, y + h / 2 + d, z + w / 2 + d)), ((a, y - h / 2, z - w / 2 - d), (b, y + h / 2, z - w / 2)), ((a, y - h / 2, z + w / 2), (b, y + h / 2, z + w / 2 + d))): g.box(p, q, "wood_dark", bev=.008)
    X = x + s * .012; q = [(X, y - h / 2, z + w / 2), (X, y - h / 2, z - w / 2), (X, y + h / 2, z - w / 2), (X, y + h / 2, z + w / 2)]; g.quad(*(q if s > 0 else [q[1], q[0], q[3], q[2]]), tex, uv=(0, 0, 1, 1))
def house_in():
    reset(); sky("belfast_sunset_puresky", 6.0, rot=SKY["belfast_sunset_puresky"]["bl"]); g = Geo(); f = .15; ch = f + 2.55; x0, x1, z0, z1 = -110.0, -98.0, 30.0, 39.0
    for wx_, w_ in ((-107.4, 1.5), (-100.6, 1.3)): light("AREA", (wx_, 1.6, 38.72), 16, (.62, .72, 1), w_ * .8, (wx_, .9, 34), 1.0)      # Daemmerung zwischen den Vorhaengen
    light("AREA", (-104, 2.0, 38.8), 2.5, (.7, .75, 1), .5, (-104, .4, 33), .25)
    bad = ("wood_dark", "wood", "desk", "mattress", "pillow", "blanket", "fabric", "metal_dark", "t:curtain", "t:window_dark", "frame", "black")
    for q, P, c, n in quads(("house17", "bedroom", "tvstand"), (x0, -.3, z0), (x1, 3.2, z1 + .05), skip=("window",), layer=2):
        if q["m"] in bad or q["m"].startswith("t:door"): continue
        if q["m"] == "tiles" and c[1] > .5: continue
        add(g, q, P)
    # Leisten, Tuerrahmen, Fenster
    B_ = .09
    skirt(g, -109.9, -105.17, 33.47, 38.9, f, .12, [("e", 36.0 - B_, 37.6 + B_)], ch - f); skirt(g, -109.9, -105.17, 30.1, 33.33, f, .12, [("e", 32 - .475 - B_, 32 + .475 + B_)], ch - f)
    skirt(g, -105.03, -102.97, 30.1, 38.9, f, .12, [("w", 32 - .475 - B_, 32.475 + B_), ("w", 36.0 - B_, 37.6 + B_), ("e", 31.525 - B_, 32.475 + B_), ("e", 35.725 - B_, 36.675 + B_), ("s", -104.5 - B_, -103.5 + B_)], ch - f)
    skirt(g, -102.83, -98.1, 33.47, 38.9, f, .12, [("w", 35.725 - B_, 36.675 + B_)], ch - f); skirt(g, -102.83, -98.1, 30.1, 33.33, f, .12, [("w", 31.525 - B_, 32.475 + B_)], ch - f)
    for at_, c, w, h in ((-105.1, 36.8, 1.6, 2.1), (-105.1, 32.0, .95, 2.05), (-102.9, 36.2, .95, 2.05), (-102.9, 32.0, .95, 2.05)):
        for sd in (1, -1): casing(g, "z", at_ + sd * .07, c, w, f, f + h, sd)
    casing(g, "x", 38.9, -104, 1.0, f, f + 2.05, -1)
    for c, w in ((-107.4, 1.5), (-100.6, 1.3)):
        sash(g, "x", 39.03, c, w, 1.0, 2.2, 2, 2); casing(g, "x", 38.9, c, w, 1.0, 2.2, -1); g.box((c - w / 2 - .12, .96, 38.8), (c + w / 2 + .12, 1.0, 39.0), "trim", bev=.01); g.cyl((c - w / 2 - .25, 2.36, 38.82), .013, w + .5, 8, "brass", axis="x")
        for a, b in ((c - w / 2 - .18, c - .06), (c + .03, c + w / 2 + .18)): curtain(a, b, .72 if c < -104 else .98, 2.36, 38.86, -1, "curtain")
    # Dielenfugen sind in der Textur; Teppichkanten
    # Wohnzimmer
    put("Sofa_01", (-109.2, f, 36.0), 90, .98, tris=5000); put("throw_pillows_01", (-109.15, f + .45, 35.35), 60, .8, tris=1600); put("ArmChair_01", (-106.4, f, 38.1), 215, 1.0, tris=4500)
    cupboard(g, (-106.2, f, 34.1), (-105.3, f + .5, 35.1), "nz" if 0 else "nx", "wood_dark", 2, .05); put("Television_01", (-105.75, f + .5, 34.6), -60, 1.0, tris=3500)
    put("vintage_cabinet_01", (-107.9, f, 33.75), 0, 1.0, tris=4500); put("wooden_bookshelf_worn", (-109.65, f, 38.3), 90, (.8, .92, .75), tris=2500); painting(g, "px", -109.9, f + 1.6, 36.0, .95, .68, "t:painting1")
    g.box((-107.95, f + .4, 35.55), (-107.35, f + .44, 36.65), "wood", bev=.008); g.box((-107.9, f + .33, 35.6), (-107.4, f + .4, 36.6), "wood_dark", bev=.004)      # Couchtisch
    for x_ in (-107.9, -107.45):
        for z_ in (35.6, 36.55): g.box((x_, f, z_), (x_ + .05, f + .35, z_ + .05), "wood_dark", bev=.006)
    paper(g, -107.6, f + .442, 36.3, .4); put("binder_notebook", (-107.7, f + .44, 35.9), 70, .9, tris=500, parts=None)
    put("desk_lamp_arm_01", (-107.9, f + 1.05, 33.7), 30, 1, tris=2500) if 0 else None
    # Kueche: Zeile an der Ostwand mit Arbeitsplatte, Spuele, Herd, Haengeschraenke
    cupboard(g, (-98.72, f, 34.45), (-98.12, f + .86, 36.3), "nx", "door_white_w", 4, .09, drawers=True); cupboard(g, (-98.72, f, 36.95), (-98.12, f + .86, 38.6), "nx", "door_white_w", 3, .09, drawers=True); g.box((-98.76, f + .86, 34.42), (-98.1, f + .9, 36.32), "wood", bev=.006); g.box((-98.76, f + .86, 36.93), (-98.1, f + .9, 38.62), "wood", bev=.006)
    put("electric_stove", (-98.42, f, 36.62), -90, (.98, .98, 1.0), tris=3500); cupboard(g, (-98.45, f + 1.5, 34.5), (-98.1, f + 2.15, 36.2), "nx", "door_white_w", 4, 0); cupboard(g, (-98.45, f + 1.5, 37.0), (-98.1, f + 2.15, 38.5), "nx", "door_white_w", 3, 0)
    for y in np.arange(f + .92, f + 1.48, .15):
        for z in np.arange(34.45, 38.6, .15): g.box((-98.107, y, z), (-98.1, y + .146, z + .146), "tile_white", bev=.004, skip="px", dens=.35)
    g.box((-98.68, f + .9, 35.1), (-98.2, f + .908, 35.75), "chrome", bev=.003); g.box((-98.62, f + .78, 35.16), (-98.26, f + .9085, 35.69), "metal_dark", skip="px,nx,pz,nz,ny"); g.cyl((-98.2, f + .9, 35.42), .012, .22, 8, "chrome"); g.cyl((-98.38, f + 1.11, 35.42), .01, .18, 8, "chrome", axis="x")
    # Kuehlschrank
    k = at(g, (-98.45, f, 33.55 + .4), -90); g.box((-.33, .06, -.32), (.33, 1.62, .28), "enamel", bev=.03); g.box((-.325, .08, .285), (.325, 1.12, .34), "enamel", bev=.022); g.box((-.325, 1.13, .285), (.325, 1.61, .34), "enamel", bev=.022); g.box((-.3, 0, -.3), (.3, .07, .26), "black"); g.box((.25, .8, .34), (.275, 1.08, .385), "chrome", bev=.008); g.box((.25, 1.17, .34), (.275, 1.35, .385), "chrome", bev=.008); g.xf = k
    paper(g, -98.788, f + 1.3, 33.9, 0) if 0 else None
    put("dining_table", (-102.05, f, 34.05), 0, (.62, 1.0, .62), tris=1500); put("painted_wooden_chair_01", (-101.1, f, 34.25), -100, 1, tris=1800); put("painted_wooden_chair_01", (-102.3, f, 34.95), 200, 1, tris=1800); put("wall_clock", (-102.79, f + 1.85, 34.4), 90, 1.0, tris=1200)
    # Flur
    cupboard(g, (-103.3, f, 37.3), (-102.97, f + .5, 38.5), "nx", "wood_dark", 3, .05); g.box((-102.995, f + 1.58, 37.3), (-102.97, f + 1.72, 38.5), "wood_dark", bev=.006)
    for z in np.arange(37.42, 38.5, .18): g.beam((-102.99, f + 1.63, z), (-103.07, f + 1.66, z), .007, "brass"); g.cyl((-103.09, f + 1.65, z), .012, .025, 8, "brass")
    for z, m, L in ((37.6, "coat_dark", .95), (37.96, "coat_brown", 1.05), (38.32, "coat_dark", .8)):  # Jacken am Haken
        cloth(lambda s, t, z=z, L=L: (-103.05 - (.05 + .07 * math.sin(s * 3.14)) * (.35 + .65 * min(1, t * 3)) - noise2(s * 5, t * 4, z) * .025, f + 1.62 - t * L, z + (s - .5) * (.1 + .32 * min(1, t * 3.2)) + math.sin(s * 14) * .008), 16, 14, m, (1, 2), flip=False)
    put("rubber_boots", (-103.45, f, 37.7), -80, 1.0, tris=1800)
    k = at(g, (-103.14, f + .5, 37.9), -90)     # Waehlscheibentelefon
    for a, b, y0, y1 in ((.11, .085, 0, .05), (.095, .06, .05, .085)): g.box((-a, y0, -b), (a, y1, b), "rubber", bev=.02)
    g.cyl((0, .085, .01), .05, .012, 20, "black"); g.cyl((0, .097, .01), .022, .004, 14, "white"); g.box((-.12, .1, -.075), (.12, .125, -.04), "rubber", bev=.012); g.box((-.13, .08, -.085), (-.07, .115, -.03), "rubber", bev=.014); g.box((.07, .08, -.085), (.13, .115, -.03), "rubber", bev=.014); g.xf = k
    # Bilderrahmen um die Fotos
    def frame(axis, x, y, z, w, h, sd, m="wood_dark", d=.03):
        if axis == "z": casing(g, "z", x, z, w, y - h / 2, y + h / 2, sd, d, .022, m, True)
        else: casing(g, "x", z, x, w, y - h / 2, y + h / 2, sd, d, .022, m, True)
    frame("z", -105.025, f + 1.5, 34.7, .5, .65, 1); frame("x", -104.0, f + 1.5, 30.11, .7, .5, 1); frame("x", -102.2, f + 1.5, 30.11, .5, .65, 1)
    # Schlafzimmer: Bett mit zwei Schlafenden unter der Decke
    g.box((-100.62, f + .08, 31.0), (-98.35, f + .32, 32.9), "wood_dark", bev=.015); g.box((-100.66, f, 30.97), (-100.6, f + .62, 32.93), "wood_dark", bev=.02); g.box((-98.36, f, 30.95), (-98.27, f + 1.15, 32.95), "wood_dark", bev=.02)
    k = at(g, (-98.361, f + .35, 30.98), -90); panel(g, .08, .92, .3, .72, 0, 1, "wood_dark", .012, .03); panel(g, 1.0, 1.86, .3, .72, 0, 1, "wood_dark", .012, .03); g.xf = k
    g.box((-100.56, f + .3, 31.04), (-98.4, f + .5, 32.86), "mattress", bev=.05)
    for cz in (31.5, 32.4): cloth(lambda s, t, cz=cz: (-98.95 + s * .53, f + .5 + .15 * (math.sin(math.pi * min(1, max(0, s))) ** .5 * math.sin(math.pi * t) ** .5) - .055 * math.exp(-((s - .5) ** 2 + (t - .5) ** 2) * 9) + noise2(s * 5, t * 7, cz) * .012, cz - .36 + .72 * t), 18, 20, "pillow", (.9, 1.2), flip=True)
    def body(s, t):
        x = -99.0 - s * 1.68; z = 30.98 + t * 1.94; y = f + .53
        for cz, ph in ((31.5, 0), (32.4, 1.7)):
            dz = z - cz; w = .27 - .06 * s; bump = .27 * (1 - .35 * s) * math.exp(-(dz / w) ** 2 * 1.3) * min(1, (1.02 - s) * 4) * (.88 + .16 * math.sin(s * 7 + ph)); y = max(y, f + .53 + bump)
        y += (noise2(s * 9 + t * 4, t * 11) - .5) * .035 + (noise2(s * 22, t * 17 + s * 9, 3) - .5) * .014 + .006 * math.sin((t * 26 + s * 19 + 3 * noise2(s * 4, t * 4)))
        e = min(t, 1 - t)
        if e < .06: q = (.06 - e) / .06; y = f + .53 - q * .3 + (y - f - .53) * (1 - q); z += (-1 if t < .5 else 1) * (.012 + .03 * math.sin(s * 40) * q * .5)
        return (x, y, z)
    cloth(body, 90, 110, "blanket", (2.4, 2.8), flip=False); cloth(lambda s, t: (lambda p: (p[0] + .02 + (.16 * s), p[1] + .02 + .012 * math.sin(s * 3), p[2]))(body(.0 + .02 * (1 - s), .03 + t * .94)), 8, 80, "sheet", (.4, 2.8), flip=True)
    put("ClassicNightstand_01", (-98.5, f, 30.55), -90, (.95, .9, .95), tris=2500); put("ClassicNightstand_01", (-98.5, f, 33.08), -90, (.7, .9, .95), tris=2500); put("book_encyclopedia_set_01", (-98.5, f + .5, 33.0), 20, .5, tris=600) if 0 else None
    g.box((-102.33, f, 32.72), (-100.87, f + .08, 33.32), "wood_dark", bev=.01); g.box((-102.3, f + .08, 32.76), (-100.9, f + 1.95, 33.32), "wood_dark", bev=.01); g.box((-102.36, f + 1.95, 32.7), (-100.84, f + 2.03, 33.33), "wood_dark", bev=.025); k = at(g, (-100.92, f + .1, 32.755), 180); 
    for i in (0, 1): g.xf = k @ g.xf if 0 else g.xf; panel(g, i * .68 + .05, i * .68 + .63, .1, .85, .001, 1, "wood_dark", .012, .03); panel(g, i * .68 + .05, i * .68 + .63, .95, 1.75, .001, 1, "wood_dark", .012, .03); g.cyl((.64 + i * .08, .9, 0), .012, .03, 8, "brass", axis="z")
    g.xf = k
    casing(g, "x", 30.12, -100.6, 1.0, f + .6, f + 2.0, 1, .09, .045, "wood_dark", True); casing(g, "x", 30.165, -100.6, 1.06, f + .57, f + 2.03, 1, .03, .015, "brass", True); g.quad((-101.1, f + .6, 30.13), (-100.1, f + .6, 30.13), (-100.1, f + 2, 30.13), (-101.1, f + 2, 30.13), "black")
    painting(g, "nx", -98.1, f + 1.78, 31.95, .8, .56, "t:painting2"); put("SchoolChair_01", (0, -50, 0), 0, 1, tris=1300) if 0 else None
    # Nachttischlampe: Teil der Handlung
    keep = list(PROPS); PROPS.clear(); b = Bag((-98.6, f + .49, 30.6)); v, fa, u = lathe([(0, .001), (0, .062), (.012, .066), (.02, .05), (.035, .024), (.07, .034), (.1, .04), (.125, .026), (.14, .012), (.165, .01)], 20, "x"); rotv = [(q[1], q[0], q[2]) for q in v]; b.add(rotv, fa, u, "ceramic", True, flip=True); v, fa, u = lathe([(.15, .125), (.31, .075)], 28); b.add([(q[1], q[0], q[2]) for q in v], fa, u, "lampshade", True, flip=True); b.add([(q[1], q[0], q[2]) for q in v], fa, u, "lampshade", True); b.out("lamp"); bl = join_props("bl"); PROPS.extend(keep)
    LIVE.append(("bed_lamp", [light("POINT", (-98.6, f + .74, 30.6), 20, size=.05), light("SPOT", (-98.6, f + .8, 30.6), 60, size=.04, aim=(-98.6, 5, 30.6))], 1.5)); LIVE[-1][1][1].data.spot_size = 1.9
    LIVE.append(("tv", [light("AREA", (-105.98, f + .82, 34.74), 20, size=.45, aim=(-108.0, f + .7, 35.9), size_y=.34)], 1.6)); LIVE.append(("hall", [light("POINT", (-104, ch - .32, 35.5), 60, size=.09)], 2.2))
    g.cyl((-104, ch - .03, 35.5), .06, .03, 16, "brass"); b = Bag((-104, ch - .2, 35.5)); v, fa, u = lathe([(-.09, .001), (-.08, .07), (-.03, .125), (.05, .12), (.12, .07), (.17, .05)], 24); b.add([(q[1], q[0], q[2]) for q in v], fa, u, "lamp_globe", True, flip=True); b.out("ampel")
    # aeussere Huelle gegen Lichtlecks
    for a, b in (((-111, 2.72, 29), (-97, 3.2, 40)), ((-111, -.4, 29), (-97, -.02, 39.05)), ((-111, 0, 29), (-97, 2.75, 29.89)), ((-111, 0, 29.9), (-110.11, 2.75, 39)), ((-97.89, 0, 29.9), (-97, 2.75, 39)), ((-104.5, .1, 39.0), (-103.5, 2.25, 39.05)), ((-160, -.5, 39.3), (-50, -.05, 100))): dummy(a, b, (.12, .1, .08))
    finish("house_in", g, 2048, 80, {"bedlamp": bl}, 512, rng=1.0, meta={"replaces": ["bedroom", "tvstand", "bedlamp"], "box": [x0, -1, z0, x1, 4, z1 + .1]}, probes=(-109.6, 30.4, -98.4, 38.8, .8, 1.15),
        cams=[((-103.9, 1.75, 38.4), (-104, 1.3, 31), 90, 960, 540, 64, 4), ((-102.5, 1.75, 31.9), (-99.5, .9, 31.7), 90, 960, 540, 64, 4), ((-105.5, 1.75, 38.3), (-109, 1.0, 34), 90, 960, 540, 64, 4), ((-102.4, 1.75, 37.9), (-99, 1.0, 35), 90, 960, 540, 64, 4)])

def doors():
    """Tuerblaetter fuer die beweglichen Tueren (Licht kommt im Spiel aus den Messpunkten)"""
    reset(); objs = []
    for key, parts, w, h, t in (("class", [("class", (1, -1))], 1.0, 2.1, .05), ("exit_l", [("exit", (1, -1))], .85, 2.3, .05), ("exit_r", [("exit", (1, -1))], .85, 2.3, .05), ("front", [("front", (1,)), ("dark", (-1,))], 1.0, 2.05, .06), ("int", [("int", (1, -1))], .95, 2.05, .05), ("dark", [("dark", (1, -1))], .95, 2.05, .05)):
        g = Geo()
        for st, sd in parts: door_leaf(g, st, w, h, t, sd, bar=1 if key == "exit_r" else -1)
        b = Bag((0, 0, 0)); b.geo(g); b.out("door"); o = join_props("door_" + key); o.name = "door_" + key; objs.append(o)
    export(objs, "doors"); json.dump({}, open(OUT + "doors.json", "w"))

SKY = json.load(open(R + "tools/real/sky.json"))
if __name__ == "__main__": globals().get(ZONE + "_", globals().get(ZONE))()
