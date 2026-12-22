# Schauplaetze ausserhalb der Stadt: Spielplatz (Sommer/Herbst), Nachtflur, Leere, Rakete, Schaukelsitz
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zones import *
import zones as Z, objs
def rod(g, a, b, r, mat, n=8):
    a, b = V(*a), V(*b); d = b - a; L = np.linalg.norm(d); y = d / L; x = np.cross(y, V(0, 0, -1) if abs(y[2]) < .9 else V(1, 0, 0)); x /= np.linalg.norm(x); m = np.eye(4); m[:3, 0] = x; m[:3, 1] = y; m[:3, 2] = np.cross(x, y); m[:3, 3] = a; k = g.xf.copy(); g.xf = k @ m; g.cyl((0, 0, 0), r, L, n, mat); g.xf = k
def cards(pts, tex, smin, smax, name="blatt"):
    vs = []; fs = []; uv = []
    for p in pts:
        n = V(rnd.gauss(0, 1), rnd.gauss(.3, 1), rnd.gauss(0, 1)); n /= np.linalg.norm(n); t = np.cross(n, V(rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))); t /= np.linalg.norm(t); b = np.cross(n, t); s = rnd.uniform(smin, smax); i = len(vs)
        for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1)): vs.append(tuple(V(*p) + t * a * s + b * c * s)); uv.append((a * .5 + .5, c * .5 + .5))
        fs.append((i, i + 1, i + 2, i + 3))
    mesh_prop(name, vs, fs, uv, tex)
def leafy(p, seed, s, yaw, tex, n, smin=.38, smax=.75, H=8.5):
    """eigener Baum + Laubkarten an den aeusseren Zweigen"""
    tree(p, seed, s, yaw); vs = objs._trees[seed][0]; a = math.radians(yaw); c, q = math.cos(a), math.sin(a); out = [v for v in vs if v.z > H * .3 and math.hypot(v.x, v.y) > .7]; pts = []
    for v in rnd.sample(out, min(n, len(out))): x, y, z = v.x * s, v.y * s, v.z * s; X, Y = x * c - y * q, x * q + y * c; pts.append((p[0] + X, p[1] + z, p[2] - Y))
    cards(pts, tex, smin, smax)
def tuft(area, dens, tex, smin, smax, gate=.35, keep=lambda x, z: True):
    x0, z0, x1, z1, y = area; vs = []; fs = []; uv = []
    for _ in range(int((x1 - x0) * (z1 - z0) * dens)):
        x, z = rnd.uniform(x0, x1), rnd.uniform(z0, z1); q = noise2(x * .45, z * .45, 5) * .65 + noise2(x * 1.7, z * 1.7, 9) * .35
        if q < gate or not keep(x, z): continue
        h = rnd.uniform(smin, smax) * (.55 + q * .7); w = h * rnd.uniform(.9, 1.35); a0 = rnd.uniform(0, 3.14); u = rnd.randrange(4) / 4
        for k in range(2):
            a = a0 + k * 1.57; c, s = math.cos(a) * w / 2, math.sin(a) * w / 2; lx, lz = rnd.gauss(0, .1) * h, rnd.gauss(0, .1) * h; i = len(vs); vs += [(x - c, y - .02, z - s), (x + c, y - .02, z + s), (x + c + lx, y + h, z + s + lz), (x - c + lx, y + h, z - s + lz)]; uv += [(u + .004, 0), (u + .246, 0), (u + .246, 1), (u + .004, 1)]; fs.append((i, i + 1, i + 2, i + 3))
    mesh_prop("gras", vs, fs, uv, tex, False)
def litter(area, n, tex="c:leaves", smin=.04, smax=.085):
    x0, z0, x1, z1, y = area; vs = []; fs = []; uv = []
    for _ in range(n):
        x, z = rnd.uniform(x0, x1), rnd.uniform(z0, z1); s = rnd.uniform(smin, smax); r = rnd.uniform(0, 6.28); c, q = math.cos(r) * s, math.sin(r) * s; Y = y + .008 + rnd.uniform(0, .014); i = len(vs); t = rnd.uniform(0, .5) * s
        vs += [(x - c + q, Y, z - q - c), (x + c + q, Y + t, z + q - c), (x + c - q, Y + t * rnd.random(), z + q + c), (x - c - q, Y, z - q + c)]; u, v = rnd.randrange(4) / 4, rnd.randrange(4) / 4; uv += [(u, v), (u + .25, v), (u + .25, v + .25), (u, v + .25)]; fs.append((i + 3, i + 2, i + 1, i))
    mesh_prop("laub", vs, fs, uv, tex, False)
def tiles(g, x0, z0, x1, z1, y, mat, size, dens=1.0):
    nx, nz = math.ceil((x1 - x0) / size), math.ceil((z1 - z0) / size); dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
    for i in range(nx):
        for j in range(nz):
            a, b, c, d = x0 + i * dx, x0 + (i + 1) * dx, z0 + j * dz, z0 + (j + 1) * dz; r = max(abs(a + b) / 2, abs(c + d) / 2); g.quad((a, y, d), (b, y, d), (b, y, c), (a, y, c), mat, dens=dens if r < 18 else dens * .3)
def pickets(g, x0, x1, z, h, yaw_axis="x", sd=1):
    P = (lambda a, y, d: (a, y, z + d)) if yaw_axis == "x" else (lambda a, y, d: (z + d, y, a))
    def bx(a0, a1, y0, y1, d0, d1, m="fence"): p, q = P(a0, y0, d0), P(a1, y1, d1); g.box(tuple(min(u, v) for u, v in zip(p, q)), tuple(max(u, v) for u, v in zip(p, q)), m, dens=.6)
    a = x0
    while a < x1 - .05: dy = rnd.uniform(-.04, .02); bx(a + .012, min(a + .1, x1), .05, h + dy, 0, .02); a += .135
    for y in (.28, h - .32): bx(x0, x1, y, y + .08, -.05, 0)
    for a in np.arange(x0, x1 + .1, 2.3): bx(min(a, x1 - .09), min(a, x1 - .09) + .09, 0, h + .05, -.14, -.05)
def swing_frame(g, o, mat):
    x, y, z = o; g.cyl((x - 1.85, y + 2.39, z), .042, 3.7, 12, mat, axis="x")
    for sx in (-1.7, 1.7):
        for sz in (-1, 1): rod(g, (x + sx * 1.02, y, z + sz * 1.05), (x + sx, y + 2.39, z), .032, mat)
        rod(g, (x + sx * 1.012, y + 1.0, z - .62), (x + sx * 1.012, y + 1.0, z + .62), .02, mat)
def playground(g, X, Z0):
    # Rutsche mit Podest
    red, m = "paint_red", "metal"
    for sx in (-.55, .55):
        for sz in (-.55, .55): g.cyl((X + sx, 0, Z0 + sz), .04, 2.6, 10, "paint_blue")
    g.box((X - .6, 1.42, Z0 - .6), (X + .6, 1.48, Z0 + .6), "planks", bev=.006)
    for sx in (-.55, .55): rod(g, (X + sx, 2.1, Z0 - .55), (X + sx, 2.1, Z0 + .55), .018, red); rod(g, (X + sx, 1.78, Z0 - .55), (X + sx, 1.78, Z0 + .55), .014, red)
    g.quad((X - .85, 2.5, Z0 + .8), (X + .85, 2.5, Z0 + .8), (X + .85, 3.1, Z0), (X - .85, 3.1, Z0), red); g.quad((X + .85, 2.5, Z0 - .8), (X - .85, 2.5, Z0 - .8), (X - .85, 3.1, Z0), (X + .85, 3.1, Z0), red); g.quad((X + .85, 2.49, Z0 + .8), (X - .85, 2.49, Z0 + .8), (X - .85, 3.09, Z0), (X + .85, 3.09, Z0), "planks"); g.quad((X - .85, 2.49, Z0 - .8), (X + .85, 2.49, Z0 - .8), (X + .85, 3.09, Z0), (X - .85, 3.09, Z0), "planks")
    pr = None
    for i in range(13):
        t = i / 12; y = 1.46 * (1 - t) ** 1.05 + .3 * t ** 3 + (.0 if t < .9 else .02); zz = Z0 + .6 + t * 2.7
        if pr:
            y0, z0 = pr; g.quad((X - .26, y, zz), (X + .26, y, zz), (X + .26, y0, z0), (X - .26, y0, z0), "metal_slide"); g.quad((X + .26, y0 - .04, z0), (X - .26, y0 - .04, z0), (X - .26, y - .04, zz), (X + .26, y - .04, zz), m)
            for s in (-1, 1):
                a, b = X + s * .26, X + s * .285; q = [(a, y, zz), (a, y0, z0), (a, y0 + .16, z0), (a, y + .16, zz)]; g.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), red); q = [(b, y0 - .04, z0), (b, y - .04, zz), (b, y + .16, zz), (b, y0 + .16, z0)]; g.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), red); rod(g, (a, y + .16, zz), (a, y0 + .16, z0), .016, red)
        pr = (y, zz)
    for s in (-.26, .26): rod(g, (X + s, 0, Z0 - 1.15), (X + s, 1.5, Z0 - .6), .022, m); rod(g, (X + s, 0, Z0 + 2.6), (X + s, .32, Z0 + 2.6), .02, m)
    for k in range(5): t = (k + .7) / 5.4; rod(g, (X - .26, 1.5 * t, Z0 - 1.15 + .55 * t), (X + .26, 1.5 * t, Z0 - 1.15 + .55 * t), .016, m)
    # Klettergeruest (Kuppel)
    cx, cz, R_ = X + 4.0, Z0 - 1.2, 1.7; rings = [(R_ * math.cos(a), R_ * math.sin(a) * .95) for a in (0, .42, .84, 1.24)]; n = 8; P = lambda i, k: (cx + rings[i][0] * math.cos((k + i * .5) * math.tau / n), rings[i][1], cz + rings[i][0] * math.sin((k + i * .5) * math.tau / n))
    for i in range(4):
        for k in range(n):
            if i: rod(g, P(i, k), P(i, k + 1), .019, "paint_blue")
            if i < 3: rod(g, P(i, k), P(i + 1, k), .019, red if (k + i) % 2 else "paint_yellow"); rod(g, P(i, k + 1), P(i + 1, k), .019, red if (k + i) % 2 else "paint_yellow")
    # Wippe
    wx, wz = X - .4, Z0 + 5.2; g.cyl((wx - .2, .48, wz), .05, .4, 10, m, axis="x"); [rod(g, (wx + s, 0, wz + q), (wx + s, .5, wz), .025, m) for s in (-.16, .16) for q in (-.28, .28)]; rod(g, (wx, .3, wz - 1.6), (wx, .72, wz + 1.6), .05, "paint_yellow")
    for q, y in ((-1.45, .36), (1.45, .74)): g.box((wx - .15, y, wz + q - .16), (wx + .15, y + .035, wz + q + .16), "planks", bev=.006); rod(g, (wx, y, wz + q * .78), (wx, y + .3, wz + q * .78), .014, m); rod(g, (wx - .16, y + .3, wz + q * .78), (wx + .16, y + .3, wz + q * .78), .014, m)
def memory(kind):
    S = kind == "mem_s"; reset(); g = Geo(); objs.TWIGS = 3 if S else 4
    if S: sky("kloppenheim_06_puresky", 1.15, rot=SKY["kloppenheim_06_puresky"]["bl"]); light("SUN", (-8, 5.2, -6), 11, (1, .8, .55), .012, (0, 0, 0))
    else: sky("kloofendal_overcast_puresky", .75, rot=SKY["kloofendal_overcast_puresky"]["bl"])
    gr = "grass_mem" if S else "grass"; tiles(g, -40, -40, 40, 40, 0, gr, 5); g.quad((-2.5, .015, 14), (2.5, .015, 14), (2.5, .015, -1.5), (-2.5, .015, -1.5), "gravel"); tiles(g, -2.4, -8.4, 2.4, -3.6, .012, "dirt", 5)
    g.quad((5.1, .05, 5.9), (8.9, .05, 5.9), (8.9, .05, 2.1), (5.1, .05, 2.1), "dirt")
    for a, b in (((5, 0, 2), (9, .24, 2.16)), ((5, 0, 5.84), (9, .24, 6)), ((5, 0, 2.16), (5.16, .24, 5.84)), ((8.84, 0, 2.16), (9, .24, 5.84))): g.box(a, b, "planks", bev=.012, skip="ny")
    if S:
        b = Bag((7.6, .05, 3.4), 20); v, f, u = lathe([(0, .001), (.0, .075), (.17, .105), (.175, .112), (.18, .1), (.02, .07), (.02, .001)], 20); b.add([(q[1], q[0], q[2]) for q in v], f, u, "red"); b.out("eimer"); rod(g, (6.4, .06, 3.9), (6.62, .1, 4.0), .012, "wood"); g.box((6.62, .06, 3.95), (6.76, .075, 4.06), "paint_blue")
    pickets(g, -16, 16, -16.1, 1.2); pickets(g, -16, -3, 16.05, 1.2); pickets(g, 3, 16, 16.05, 1.2); pickets(g, -16, 16, -16.05, 1.2, "z"); pickets(g, -16, 16, 16.05, 1.2, "z")
    for x in (-3.05, 3.05): g.box((x - .08, 0, 15.95), (x + .08, 1.45, 16.11), "fence", bev=.01)
    put("painted_wooden_bench", (-6.1, 0, 3.25), 180, (2.1, 1.05, 1.0), tris=600); g.cyl((3.48, 0, 8.08), .075, 4.2, 12, "metal_dark"); g.box((3.3, 4.15, 7.9), (3.66, 4.4, 8.26), "metal_dark", bev=.03); g.box((3.34, 4.1, 7.94), (3.62, 4.16, 8.22), "lamp_off")
    swing_frame(g, (0, 0, -6), "metal_dark" if not S else "paint_green"); playground(g, -9.0, -9.4)
    spots = [(-12, -13, 1), (-4, -14, 4), (6, -13.5, 2), (13, -11, 5), (-13.5, 2, 3), (13.5, 5, 6), (-11, 12, 2), (10, 13, 4), (-19, -6, 5), (20, -2, 1), (0, -21, 3), (-8, 21, 6), (9, 22, 1)]
    for i, (x, z, k) in enumerate(spots):
        if S: leafy((x, 0, z), k, 1.0, i * 67, "c:summer_card", 620)
        elif i % 3 == 0: leafy((x, 0, z), k, 1.0, i * 67, "c:hedge_card", 60, .22, .4)
        else: tree((x, 0, z), k, 1.0, i * 67)
    clear = lambda x, z: not (-2.6 < x < 2.6 and -8.5 < z < 14.2) and not (4.9 < x < 9.1 and 1.9 < z < 6.1)
    tuft((-16, -16, 16, 16, 0), 6 if S else 4, "c:grass_green" if S else "c:grass_card", .1, .3 if S else .34, .3, clear)
    for a in ((-16, -16.4, 16, -15.6, 0), (-16.4, -16, -15.6, 16, 0), (15.6, -16, 16.4, 16, 0), (-16, 15.6, -3.2, 16.4, 0), (3.2, 15.6, 16, 16.4, 0)): tuft(a, 9, "c:grass_green" if S else "c:grass_card", .25, .5, .1)
    tuft((-34, -34, 34, 34, 0), 1.2, "c:grass_green" if S else "c:grass_card", .3, .6, .4, lambda x, z: max(abs(x), abs(z)) > 16.5)
    if not S: litter((-16, -16, 16, 16, 0), 9000); litter((-3, -10, 3, 14, .015), 1500)
    else: litter((-16, -16, 16, 16, 0), 250)
    for i, (a, b) in enumerate((((-38, -38), (38, -38)), ((38, -38), (38, 38)), ((38, 38), (-38, 38)), ((-38, 38), (-38, -38)))): g.quad((a[0], -.3, a[1]), (b[0], -.3, b[1]), (b[0], 9 if S else 8, b[1]), (a[0], 9 if S else 8, a[1]), "c:treeline_s" if S else "c:treeline", uv=(i * .27, 0, 1.6 if S else 1, 1), dens=.05)
    finish(kind, g, 2048, 60, {}, 200, rng=6.0 if S else 2.0, meta={"replaces": ["memory", "frame"], "offset": [500, 0, 0], "node": "mem_summer" if S else "mem_winter", "box": [455, -2, -45, 535, 20, 45]}, probes=(-15, -15, 15, 15, 2.0, 1.0),
        cams=[((0, 1.6, 12), (0, 1.2, -6), 90), ((2.5, 1.5, -1), (-9, 1, -9), 90), ((1.5, 1.6, 4), (7, .6, 4), 90), ((-.75, 1.1, -5.6), (0, 1.5, 10), 90)])
def mem_s(): memory("mem_s")
def mem_w(): memory("mem_w")
def hallmem():
    reset(); g = Geo(); sky(color=(.02, .03, .06), strength=.35); W = "wallpaper2"; t = .02
    def wall(p0, p1, y0, y1, n, m=W): a, b = V(p0[0], 0, p0[1]), V(p1[0], 0, p1[1]); q = [(a[0], y0, a[2]), (b[0], y0, b[2]), (b[0], y1, b[2]), (a[0], y1, a[2])]; g.quad(*q, m)
    g.quad((-.9, 0, 1.5), (.9, 0, 1.5), (.9, 0, -8.0), (-.9, 0, -8.0), "wood_floor"); g.quad((-.9, 2.5, -8), (.9, 2.5, -8), (.9, 2.5, 1.5), (-.9, 2.5, 1.5), "ceiling_house"); wall((-.9, 1.5), (-.9, -8), 0, 2.5, 1); wall((.9, -8), (.9, 1.5), 0, 2.5, 1)
    wall((-.9, -8), (-.475, -8), 0, 2.5, 1); wall((.475, -8), (.9, -8), 0, 2.5, 1); wall((-.475, -8), (.475, -8), 2.05, 2.5, 1)
    # Fenster hinter dem Spieler, Mondlicht faellt auf den Laeufer
    for a, b, y0, y1 in ((.9, .45, 0, 2.5), (-.45, -.9, 0, 2.5), (.45, -.45, 0, .95), (.45, -.45, 2.15, 2.5)): wall((a, 1.5), (b, 1.5), y0, y1, 1)
    sash(g, "x", 1.56, 0, .9, .95, 2.15, 2, 2); casing(g, "x", 1.5, 0, .9, .95, 2.15, -1); g.box((-.52, .91, 1.4), (.52, .95, 1.56), "trim", bev=.008); curtain(-.75, -.36, .3, 2.3, 1.43, -1, "curtain"); curtain(.36, .75, .3, 2.3, 1.43, -1, "curtain")
    light("SUN", (.5, 5.2, 8.5), 1.5, (.55, .68, 1), .012, (0, 0, -.6)); light("AREA", (0, 1.55, 1.75), 1.4, (.5, .62, 1), .9, (0, 1.2, -4), 1.2)
    g.box((-.42, 0, -7.4), (.42, .012, .9), "carpet_red", skip="ny")
    baseboard(g, (-.9, 0, -8), (-.9, 0, 1.5), (1, 0, 0), h=.12, mat="trim"); baseboard(g, (.9, 0, -8), (.9, 0, 1.5), (-1, 0, 0), h=.12, mat="trim"); casing(g, "x", -8, 0, .95, 0, 2.05, 1, .1, .025)
    for sx in (-.9, .9): g.box((min(sx, sx - .03 * np.sign(sx)), .92, -8), (max(sx, sx - .03 * np.sign(sx)), .98, 1.5), "trim", bev=.006); g.box((min(sx, sx - .05 * np.sign(sx)), 2.42, -8), (max(sx, sx - .05 * np.sign(sx)), 2.5, 1.5), "trim", bev=.01)
    def pic(x, y, z, w, h, tex, s): 
        X0, X1 = sorted((x, x + s * .025)); g.box((X0, y - h / 2 - .04, z - w / 2 - .04), (X1, y + h / 2 + .04, z + w / 2 + .04), "wood_dark", bev=.008); X = x + s * .027; q = [(X, y - h / 2, z + w / 2), (X, y - h / 2, z - w / 2), (X, y + h / 2, z - w / 2), (X, y + h / 2, z + w / 2)]; g.quad(*(q if s > 0 else [q[1], q[0], q[3], q[2]]), tex, uv=(0, 0, 1, 1), dens=1.4)
    pic(-.9, 1.55, -3.0, .5, .65, "t:photo_swing", 1); pic(.9, 1.55, -5.2, .6, .45, "t:poster_arche", -1); pic(.9, 1.6, -2.0, .34, .44, "t:photo_family", -1); pic(-.9, 1.62, -5.9, .3, .4, "t:photo_family", 1)
    for z in (-1.6, -5.0):          # geschlossene Zimmertueren
        for s in (1,): k = at(g, (-.9 if z < -3 else .9, 0, z + (-.42 if z > -3 else .42)), 90 if z < -3 else -90); door_leaf(g, "dark", .84, 2.03, .04, (1,)); casing(g, "x", .0, .42, .84, 0, 2.04, 1, .09, .03); g.xf = k
    g.cyl((0, 2.47, -4.0), .06, .03, 16, "brass"); b = Bag((0, 2.33, -4.0)); v, fa, u = lathe([(-.09, .001), (-.08, .07), (-.03, .125), (.05, .12), (.12, .07), (.17, .05)], 24); b.add([(q[1], q[0], q[2]) for q in v], fa, u, "ceramic", True, flip=True); b.out("ampel")
    # Arbeitszimmer
    X, z0, z1 = 2.3, -12.0, -8.12; g.quad((-X, 0, z1), (X, 0, z1), (X, 0, z0), (-X, 0, z0), "wood_floor"); g.quad((-X, 2.6, z0), (X, 2.6, z0), (X, 2.6, z1), (-X, 2.6, z1), "ceiling_house"); wall((-X, z1), (-X, z0), 0, 2.6, 1, "wallpaper"); wall((X, z0), (X, z1), 0, 2.6, 1, "wallpaper"); wall((-X, z0), (X, z0), 0, 2.6, 1, "wallpaper"); wall((X, z1), (.475, z1), 0, 2.6, 1, "wallpaper"); wall((-.475, z1), (-X, z1), 0, 2.6, 1, "wallpaper"); wall((.475, z1), (-.475, z1), 2.05, 2.6, 1, "wallpaper")
    for s in (-1, 1): q = [(s * .475, 0, z1), (s * .475, 0, -8), (s * .475, 2.05, -8), (s * .475, 2.05, z1)]; g.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), "trim")
    g.quad((-.475, 2.05, z1), (.475, 2.05, z1), (.475, 2.05, -8), (-.475, 2.05, -8), "trim"); g.quad((-.475, 0, -8), (.475, 0, -8), (.475, 0, z1), (-.475, 0, z1), "wood_dark")
    put("wooden_bookshelf_worn", (-1.6, 0, -11.75), 0, 1.0, tris=3000); put("wooden_bookshelf_worn", (1.6, 0, -11.75), 0, 1.0, tris=3000); put("metal_office_desk", (0, 0, -11.0), 0, (.9, 1, .8), tris=2600); put("desk_lamp_arm_01", (.5, .78, -11.1), 200, 1.0, tris=2200); put("book_encyclopedia_set_01", (-.4, .78, -11.1), 0, 1.0, tris=1800); g.quad((-.5, 1.2, -11.98), (.5, 1.2, -11.98), (.5, 1.95, -11.98), (-.5, 1.95, -11.98), "t:poster_arche", uv=(0, 0, 1, 1))
    LIVE.append(("study_slit", [light("AREA", (0, .012, -7.985), 1.6, (1, 1, 1), .82, (0, .03, -6), .014)], .55)); LIVE.append(("study_room", [light("AREA", (0, 2.2, -11.2), 130, (1, 1, 1), 1.3, (0, 1.1, -8), .5), light("POINT", (.35, 1.2, -10.7), 26, size=.09)], 3.2))
    dummy((-3, 2.75, -12.3), (3, 3.2, 1.9)); dummy((-3, -.4, -12.3), (3, -.02, 1.9)); dummy((-3, 0, -12.3), (-2.32, 2.8, -8)); dummy((2.32, 0, -12.3), (3, 2.8, -8)); dummy((-3, 0, -12.4), (3, 2.8, -12.02)); dummy((-1.3, 0, -8), (-1.0, 2.8, 1.9)); dummy((1.0, 0, -8), (1.3, 2.8, 1.9)); dummy((-2.32, 0, -8.09), (-.5, 2.8, -8.03)); dummy((.5, 0, -8.09), (2.32, 2.8, -8.03))
    dl = dummy((-.475, .012, -8.03), (.475, 2.05, -7.97))
    # Beim Kanal der offenen Tuer darf das Blatt nicht im Weg stehen: es liegt dann an der Wand -> nur fuers Schlitzlicht sperren
    dl.hide_render = True
    finish("hallmem", g, 1024, 90, {}, 384, rng=.5, meta={"replaces": ["hallmem"], "offset": [540, 0, 0], "box": [537, -1, -13, 543, 4, 2]}, probes=(-.6, -11.2, .6, 1.1, .6, 1.1), cams=[((0, 1.65, .8), (0, 1.2, -8), 90, 960, 540, 64, 3), ((0, 1.65, -7), (0, 1.3, 1.5), 90, 960, 540, 64, 3), ((0, 1.65, -5.5), (0, 1.2, -9), 90, 960, 540, 64, 3)])
def void():
    reset(); g = Geo(); sky(color=(.02, .028, .026), strength=1); tiles(g, -60, -60, 60, 60, 0, "void_floor", 10, 1.0); swing_frame(g, (0, 0, -9), "metal_white")
    k = at(g, (-7.5, 0, -2.95)); door_leaf(g, "front", 1.0, 2.05, .05, (1, -1)); g.xf = k; 
    for x in (-7.62, -6.5): g.box((x, 0, -3.02), (x + .12, 2.17, -2.88), "trim", bev=.01)
    g.box((-7.66, 2.05, -3.03), (-6.34, 2.2, -2.87), "trim", bev=.012); put("SchoolDesk_01", (6.0, 0, -1.0), 90, (.76, .863, 1.0), tris=1500); put("SchoolChair_01", (6.62, 0, -1.0), -84, (.78, .84, .72), tris=1500); paper(g, 6.0, .768, -1.0, .2)
    import outside as OUTS
    OUTS.lamp_post(g, (9.5, 0, -12), -50, True); EMIT["sodium"] = ((1, .55, .18), 14); a = math.radians(-50); h = (9.5 + math.sin(a) * 2.05, 6.05, -12 + math.cos(a) * 2.05); l = light("SPOT", h, 2600, (1, .6, .28), .12, (h[0], 0, h[2])); l.data.spot_size = 2.2; l.data.spot_blend = .8
    tree((-13, -.1, -16), 3, 1.0, 40); put("Television_01", (-3.4, 0, -13.2), 25, 1.0, tris=2500); g.quad((2, .003, -5), (4.2, .003, -5), (4.2, .003, -7.4), (2, .003, -7.4), "c:cracks", uv=(0, 0, 1, 1)); litter((-6, -13, 6, -4, 0), 220); litter((-16, -20, -9, -12, 0), 400)
    put("binder_notebook", (1.6, 0, -4.2), 40, 1, tris=700); put("rubber_boots", (-1.9, 0, -7.6), 200, .8, tris=1800)
    q = light("SPOT", (0, 5.2, -8.3), 1700, (.86, 1, .93), .25, (0, 0, -8.8)); q.data.spot_size = 1.75; q.data.spot_blend = .7; light("SPOT", (-7, 4.2, -.6), 300, (.8, .95, 1), .2, (-7, .6, -3)).data.spot_size = 1.0; light("SPOT", (6.2, 4.2, 1.2), 300, (.85, 1, .92), .2, (6.2, .5, -1)).data.spot_size = 1.0
    finish("void", g, 2048, 22, {}, 256, rng=3.0, meta={"replaces": ["void", "void_bits"], "offset": [600, 0, 0], "box": [535, -2, -65, 665, 30, 65]}, probes=(-10, -14, 10, 8, 2.0, 1.0), cams=[((0, 1.65, 5), (0, 1, -9), 90), ((-.75, 1.2, -8.8), (0, 1.2, 4), 90), ((2, 1.6, -2), (-7, 1, -3), 90)])
def brain(p, s=1.0):
    """zwei Hirnhaelften mit Windungen"""
    import mathutils.noise as mn
    b = Bag(p)
    for sd in (-1, 1):
        def f(u, v):
            th = v * math.pi; ph_ = u * math.tau; d = V(math.sin(th) * math.cos(ph_), math.cos(th), math.sin(th) * math.sin(ph_)); q = Vector((d[0] * 1.5 + sd * 4, d[1] * 1.7, d[2] * 2.1)); wa = Vector((mn.noise(q * 1.3), mn.noise(q * 1.3 + Vector((9, 2, 5))), mn.noise(q * 1.3 + Vector((3, 8, 1))))) * .55
            n_ = mn.noise((q + wa) * 2.3); fold = min(1, abs(n_) / .16) ** .6; n2 = mn.noise((q + wa) * 4.1 + Vector((7, 7, 7))); fold = min(fold, .45 + .55 * min(1, abs(n2) / .12) ** .7); P = d * V(.068, .064, .094) * (.84 + .17 * fold)
            P[1] += .012 * math.cos(d[2] * 1.4) - .01 * d[2]; P[1] = P[1] if P[1] > -.036 else -.036 + (P[1] + .036) * .3; x = P[0] + sd * .058; return ((max(x, .002) if sd > 0 else min(x, -.002)) * s, P[1] * s, P[2] * s)
        v, fa, u = grid(f, 170, 120, (3, 2)); b.add(v, fa, u, "brain", True, flip=False)
    v, fa, u = lathe([(-.03, .02), (-.08, .014), (-.16, .009), (-.24, .005)], 12); b.add([(q[1] * s, q[0] * s, (q[2] - .03) * s) for q in v], fa, u, "brain", True, flip=True)
    for sd in (-1, 1):
        v, fa, u = grid(lambda a, c: ((.045 * sd + math.sin(c * math.pi) * math.cos(a * math.tau) * .045) * s, (-.062 + math.cos(c * math.pi) * .03 + .0025 * math.sin(c * 60)) * s, (-.07 + math.sin(c * math.pi) * math.sin(a * math.tau) * .038) * s), 24, 30, (1, 1)); b.add(v, fa, u, "brain", True)
    b.out("hirn"); return join_props("hirn")
def rocket():
    reset(); g = Geo(); sky(color=(.004, .006, .01), strength=.2); H = "hull"; EMIT.update({"u:screen_a": ((.3, .8, .7), 1.4), "u:screen_b": ((.3, .8, .7), 1.4), "u:screen_c": ((.3, .8, .7), 1.4), "u:screen_d": ((.3, .8, .7), 1.4), "u:label_a": ((.8, .9, .85), 1), "u:label_b": ((.8, .9, .85), 1)})
    tiles(g, -6, -8, 6, 9, 0, "hull_floor", 3); 
    for x in (-3.0, 3.0): g.box((x - .02, 0, -8), (x + .02, .006, 9), "metal_dark")
    for s in (-1, 1):       # Seitenwaende aus Platten mit Fugen, Rohre, Rippen
        X = s * 6.0
        for i, z in enumerate(np.arange(-8, 9, 2.0)):
            z1 = min(z + 2, 9)
            for y0, y1 in ((0, .82), (.82, 2.9), (2.9, 4.0)): k = at(g, (X, 0, (z + z1) / 2), -90 * s); w = (z1 - z) / 2; g.box((-w + .012, y0 + .012, 0), (w - .012, y1 - .012, .035), H if y0 else "metal_dark", bev=.012, skip="nz"); g.quad((-w, y0, 0), (w, y0, 0), (w, y1, 0), (-w, y1, 0), "black"); [g.cyl((a, b, .035), .012, .008, 8, "chrome", axis="z") for a in (-w + .07, w - .07) for b in (y0 + .07, y1 - .07)]; g.xf = k
        for y, r, m in ((3.25, .06, "metal_white"), (3.42, .04, "rust"), (3.56, .05, "metal"), (.62, .035, "metal_dark")): g.cyl((X - s * .13, y, -8), r, 17, 12, m, axis="z", caps=False); [g.box((X - s * .13 - r * 1.3, y - r * 1.3, z), (X - s * .13 + r * 1.3, y + r * 1.3, z + .06), "metal_dark", bev=.008) for z in np.arange(-7, 9, 2.6)]
        for z in (-4.0, 0.0, 4.0, 8.0): g.box((min(X, X - s * .24), 0, z - .13), (max(X, X - s * .24), 4, z + .13), "metal_dark", bev=.02); g.box((min(X - s * .24, X - s * .27), .2, z - .05), (max(X - s * .24, X - s * .27), 3.7, z + .05), "metal")
        for z, tx in ((-5.0, "u:screen_a" if s < 0 else "u:screen_d"), (2.0, "u:screen_c" if s < 0 else "u:screen_b")):
            k = at(g, (X, 1.9, z), -90 * s); g.box((-1.08, -.78, .03), (1.08, .78, .13), "metal_dark", bev=.03, skip="nz"); g.quad((-.95, -.65, .135), (.95, -.65, .135), (.95, .65, .135), (-.95, .65, .135), tx, uv=(0, 0, 1, 1)); [g.box((-.9 + i * .16, -.75, .13), (-.8 + i * .16, -.7, .145), "metal", bev=.004) for i in range(6)]; g.cyl((.95, -.72, .13), .014, .01, 8, "red", axis="z"); g.xf = k
    for z in (-4.0, 0.0, 4.0, 8.0): g.box((-6, 3.74, z - .13), (6, 4, z + .13), "metal_dark", bev=.02)
    for i, z in enumerate(np.arange(-8, 9, 2.0)):
        for x in np.arange(-6, 6, 2.0): g.box((x + .012, 3.965, z + .012), (x + 1.988, 4.0, min(z + 1.988, 8.99)), H, bev=.012, skip="py"); 
    g.quad((-6, 3.995, -8), (6, 3.995, -8), (6, 3.995, 9), (-6, 3.995, 9), "black")
    for x in (-3.4, 0, 3.4): g.cyl((x, 3.72, -8), .07, 17, 12, "metal_white", axis="z", caps=False); 
    for x, z in ((-2.6, 4.0), (2.6, 4.0), (0, 1.0)): g.box((x - .7, 3.84, z - .16), (x + .7, 3.97, z + .16), "metal_dark", bev=.02); g.quad((x - .62, 3.836, z - .1), (x + .62, 3.836, z - .1), (x + .62, 3.836, z + .1), (x - .62, 3.836, z + .1), "lamp_off")
    # Rueckwand mit Schott, Stirnwand mit Fenster
    g.quad((6, 0, 9), (-6, 0, 9), (-6, 4, 9), (6, 4, 9), H); g.box((-1.1, 0, 8.9), (1.1, 2.6, 9), "metal_dark", bev=.05); g.box((-.9, .1, 8.84), (-.02, 2.45, 8.92), H, bev=.03); g.box((.02, .1, 8.84), (.9, 2.45, 8.92), H, bev=.03); g.box((-.95, 1.2, 8.8), (.95, 1.32, 8.86), "metal", bev=.01)
    for a, b in (((-6, 0, -8.12), (6, .9, -8.0)), ((-6, 3.4, -8.12), (6, 4, -8.0)), ((-6, .9, -8.12), (-4, 3.4, -8)), ((4, .9, -8.12), (6, 3.4, -8))): g.box(a, b, H, dens=1)
    for x in (-4.0, -1.33, 1.33, 4.0): g.box((x - .08, .9, -8.16), (x + .08, 3.4, -7.9), "metal_dark", bev=.02)
    g.box((-4.1, .82, -8.1), (4.1, .92, -7.72), "metal", bev=.02); g.box((-4.1, 3.38, -8.1), (4.1, 3.48, -7.86), "metal_dark", bev=.02)
    # Tanks: Sockel, Ringe, Schrauben, Schlaeuche
    for tx, n in ((-2.6, "a"), (2.6, "b")):
        for y0, h, r, m in ((0, .42, .9, "metal_dark"), (.42, .08, .94, "metal"), (2.6, .08, .94, "metal"), (2.68, .42, .88, "metal_dark"), (3.1, .1, .6, "metal")): g.cyl((tx, y0, -2.5), r, h, 40, m)
        for k in range(16): a = k * math.tau / 16; c, s = math.cos(a) * .9, math.sin(a) * .9; g.cyl((tx + c, .5, -2.5 + s), .016, .018, 6, "chrome"); (g.cyl((tx + c, .5, -2.5 + s), .014, 2.1, 6, "metal_dark", caps=False) if k % 4 == 2 else None)
        for k in range(5): a = k * 1.257 + .4; g.cyl((tx + math.cos(a) * .4, 3.15, -2.5 + math.sin(a) * .4), .045, .9, 10, "rubber" if k % 2 else "metal", caps=False)
        g.box((tx - .56, .24, -1.66), (tx + .56, .56, -1.57), "metal", bev=.01); g.quad((tx - .5, .28, -1.565), (tx + .5, .28, -1.565), (tx + .5, .53, -1.565), (tx - .5, .53, -1.565), "u:label_" + n, uv=(0, 0, 1, 1)); g.cyl((tx + (1 if tx < 0 else -1) * .9, .3, -2.5), .05, 1.4, 10, "rubber", axis="x") if 0 else None
    # Konsole
    g.box((-.95, 0, 1.25), (.95, .86, 1.9), "metal_dark", bev=.02); g.box((-1.0, .86, 1.15), (1.0, .95, 1.96), H, bev=.02); [g.box((-.85 + i * .19, .95, 1.84), (-.72 + i * .19, .965, 1.92), ("red", "metal", "white")[i % 3], bev=.004) for i in range(9)]; put("vintage_spacecraft_instrument", (-.72, .95, 1.42), 160, .7, tris=3500) if 0 else None
    for x, z, y in ((-4.9, 5.6, 0), (-4.9, 6.5, 0), (4.8, 6.4, 0)): g.box((x - .5, y, z - .38), (x + .5, y + .62, z + .38), "metal", bev=.03); g.box((x - .51, y + .44, z - .39), (x + .51, y + .47, z + .39), "metal_dark")
    LIVE.append(("tank_a", [light("AREA", (-2.6, 2.55, -2.5), 60, (1, 1, 1), .8, (-2.6, 0, -2.5)), light("POINT", (-2.6, 1.0, -2.5), 45, size=.3)], 1.5)); LIVE.append(("tank_b", [light("AREA", (2.6, 2.55, -2.5), 60, (1, 1, 1), .8, (2.6, 0, -2.5)), light("POINT", (2.6, 1.0, -2.5), 45, size=.3)], 1.5)); LIVE.append(("rocket_a", [light("AREA", (x, 3.82, z), 55, (1, 1, 1), 1.2, (x, 0, z), .2) for x, z in ((-2.6, 4.0), (2.6, 4.0), (0, 1.0))], 1.5))
    light("AREA", (2, 1.6, -11), 260, (.45, .66, 1), 7, (0, 1.4, 0), 3.2)
    a = brain((0, 0, 0), 2.6); objs_ = {}
    bpy.context.view_layer.update(); a.hide_render = True
    finish("rocket", g, 2048, 70, {}, 320, rng=1.5, meta={"replaces": ["rocket", "tank_a", "tank_b"], "offset": [1000, 0, 0], "box": [993, -1, -9, 1007, 5, 10]}, probes=(-5, -7.4, 5, 8, 1.0, 1.2), cams=[((0, 1.65, 7), (0, 1.5, -4), 90, 960, 540, 64, 2), ((0, 1.65, 2.6), (-3, 1.5, -4), 90, 960, 540, 64, 2)])
def bits():
    """bewegliche Einzelteile (Licht kommt im Spiel aus den Messpunkten): Schaukelsitz, Gehirn, Tankglas, Rissbilder"""
    reset(); out = []
    for key, mt in (("seat", "metal"), ("seat_void", "metal_white")):
        g = Geo(); n = 13
        for i in range(n - 1):
            f = lambda t: -.05 * math.sin(math.pi * t) * .35; a, b = i / (n - 1), (i + 1) / (n - 1); X = lambda t: -.24 + .48 * t; y0, y1 = -1.87 + f(a), -1.87 + f(b); g.quad((X(a), y0, .085), (X(b), y1, .085), (X(b), y1, -.085), (X(a), y0, -.085), "rubber"); g.quad((X(a), y0 - .02, -.085), (X(b), y1 - .02, -.085), (X(b), y1 - .02, .085), (X(a), y0 - .02, .085), "rubber")
            for s in (-1, 1): q = [(X(a), y0 - .02, s * .085), (X(b), y1 - .02, s * .085), (X(b), y1, s * .085), (X(a), y0, s * .085)]; g.quad(*(q if s > 0 else [q[1], q[0], q[3], q[2]]), "rubber")
        for x in (-.232, .232):
            y = -1.86; i = 0
            while y < -.02:
                c = V(x, y + .021, 0); ax = V(1, 0, 0) if i % 2 else V(0, 0, 1); P = [c + ax * math.cos(t) * .0095 + V(0, 1, 0) * math.sin(t) * .021 for t in np.linspace(0, math.tau, 9)[:-1]]
                for k in range(8): rod(g, tuple(P[k]), tuple(P[(k + 1) % 8]), .0032, mt, 4)
                y += .034; i += 1
        b = Bag((0, 0, 0)); b.geo(g); b.out("s"); o = join_props(key); o.name = key; out.append(o)
    o = brain((0, 0, 0), 2.7); o.name = "brain"; out.append(o)
    v, f, u = lathe([(0, .8), (1.05, .8), (2.1, .8)], 48); m = mesh_prop("tank", [(q[1], q[0], q[2]) for q in v], f, u, "tank_glass"); PROPS.clear(); m.name = "tank"; out.append(m); export(out, "bits"); json.dump({}, open(OUT + "bits.json", "w"))
if __name__ == "__main__": globals()[ZONE]()
