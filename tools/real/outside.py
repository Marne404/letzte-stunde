# Die Stadt draussen: Schule, Hof, Strassen, Haeuser. Alles steht gleichzeitig in der Szene, gebacken wird je Zone.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zones import *
import zones as Z
from lib import _avg
SK = SKY["belfast_sunset_puresky"]
ZN = {"yard": lambda x, z: x > -36.4 and z < 24.5, "st_n": lambda x, z: x <= -36.4 and x > -62 and z < 22, "bk_w": lambda x, z: x <= -92, "bk_e": lambda x, z: -92 < x <= -62, "st_s": lambda x, z: True}
def zone_of(x, z):
    for k in ("yard", "st_n", "bk_w", "bk_e", "st_s"):
        if ZN[k](x, z): return k
WIN_MAP = {"t:window_dark": ("win_dark1", "win_dark2", "win_dark3"), "u:window_lit": ("win_lit1",), "u:window_lit2": ("win_lit2",), "u:window_tv": ("win_tv",), "t:window_school": ("win_school1",), "u:window_school_lit": ("win_school_lit",)}
class Town:
    def __init__(s): s.geo = {k: Geo() for k in ZN}; s.pr = {k: [] for k in ZN}
    def sort_props(s):
        for o in PROPS:
            c = o.matrix_world @ (sum((Vector(q) for q in o.bound_box), Vector()) / 8); s.pr[zone_of(c.x, -c.y)].append(o)
        PROPS.clear()
    def at(s, x, z): return s.geo[zone_of(x, z)]
def tile(T, P, mat, n, size=8.0, dens=1.0, near=None):
    """grosse Rechtecke zerlegen, damit Zonen, Lichtdichte und Sichtbarkeit stimmen"""
    a, b, c, d = P; w, h = np.linalg.norm(b - a), np.linalg.norm(d - a); nu, nv = max(1, math.ceil(w / size)), max(1, math.ceil(h / size))
    f = lambda u, v: (a + (b - a) * u) * (1 - v) + (d + (c - d) * u) * v
    for j in range(nv):
        for i in range(nu):
            q = [f(i / nu, j / nv), f((i + 1) / nu, j / nv), f((i + 1) / nu, (j + 1) / nv), f(i / nu, (j + 1) / nv)]; m = sum(q) / 4; dd = dens * (near(m) if near else 1)
            if dd > 0: G_ = T.at(m[0] + n[0] * .3, m[2] + n[2] * .3); k_ = G_.xf; G_.xf = np.eye(4); G_.quad(*q, mat, dens=dd); G_.xf = k_        # P steht schon in Weltkoordinaten
def window_unit(g, cx, cy, w, h, tex, sill="concrete", mat="frame", sashes=2, z=0, trim=.09):
    """Fenster auf einer Wandflaeche (lokal, Blick nach +z): Blendrahmen, Fluegel, Glas, Fensterbank"""
    x0, x1, y0, y1 = cx - w / 2, cx + w / 2, cy - h / 2, cy + h / 2; b = lambda a, c, d0, d1, m=mat, bev=.006: g.box((a[0], a[1], z + d0), (c[0], c[1], z + d1), m, bev=bev, skip="nz")
    b((x0 - trim, y0), (x0, y1), 0, .055, "trim"); b((x1, y0), (x1 + trim, y1), 0, .055, "trim"); b((x0 - trim - .03, y1), (x1 + trim + .03, y1 + trim * 1.25), 0, .07, "trim"); b((x0 - trim - .05, y0 - .07), (x1 + trim + .05, y0), 0, .13, sill)
    t = .045; g.quad((x0, y0, z + .008), (x1, y0, z + .008), (x1, y1, z + .008), (x0, y1, z + .008), "w:" + tex, uv=(0, 0, 1, 1), dens=.4)
    b((x0, y0), (x1, y0 + t), 0, .04); b((x0, y1 - t), (x1, y1), 0, .04); b((x0, y0 + t), (x0 + t, y1 - t), 0, .04); b((x1 - t, y0 + t), (x1, y1 - t), 0, .04); b((x0 + t, cy - .025), (x1 - t, cy + .025), 0, .045)
    for i in range(1, sashes): x = x0 + w * i / sashes; b((x - .016, y0 + t), (x + .016, y1 - t), 0, .03, bev=0)
def gutter(g, x0, x1, y, z, down=(0,)):
    g.cyl((x0, y, z), .055, x1 - x0, 8, "metal_white", axis="x"); g.box((x0, y, z - .05), (x1, y + .055, z + .05), "metal_white", skip="ny", dens=.4)
    for x in down: g.cyl((x, .15, z - .3), .035, y - .3, 8, "metal_white", caps=False); g.beam((x, y - .16, z - .3), (x, y, z), .03, "metal_white")
def roof(g, x0, x1, z0, z1, y, rise, mat, wallmat, over=.45, siding=True):
    zc = (z0 + z1) / 2; ye = y - over * .4; e = .09; A = [(x0 - over, ye, z1 + over), (x1 + over, ye, z1 + over), (x1 + over, y + rise, zc), (x0 - over, y + rise, zc)]; D = [(x1 + over, ye, z0 - over), (x0 - over, ye, z0 - over), (x0 - over, y + rise, zc), (x1 + over, y + rise, zc)]
    up = lambda P, d: [(p[0], p[1] + d, p[2]) for p in P]
    for P in (A, D): g.quad(*up(P, e), mat); a, b, c, d = P; g.quad(b, a, d, c, "trim")
    for z, s in ((z1 + over, 1), (z0 - over, -1)): q = [(x0 - over, ye - .1, z), (x1 + over, ye - .1, z), (x1 + over, ye + e, z), (x0 - over, ye + e, z)]; g.quad(*(q if s > 0 else [q[1], q[0], q[3], q[2]]), "trim"); g.quad(*((q[1], q[0], (x0 - over, ye - .1, z - s * .03), (x1 + over, ye - .1, z - s * .03)) if s > 0 else (q[0], q[1], (x1 + over, ye - .1, z - s * .03), (x0 - over, ye - .1, z - s * .03))), "trim", dens=.3)
    for x, s in ((x1 + over, 1), (x0 - over, -1)):
        for za, zb in ((z1 + over, zc), (z0 - over, zc)):
            q = [(x, ye - .1, za), (x, y + rise - .1, zb), (x, y + rise + e, zb), (x, ye + e, za)]; fl = (za > zb) == (s > 0); g.quad(*(q if fl else [q[1], q[0], q[3], q[2]]), "trim")
    g.box((x0 - over, y + rise + e - .03, zc - .1), (x1 + over, y + rise + e + .04, zc + .1), mat, bev=.03, skip="ny")
    if wallmat:
        g.tri((x1, y, z1), (x1, y, z0), (x1, y + rise, zc), wallmat); g.tri((x0, y, z0), (x0, y, z1), (x0, y + rise, zc), wallmat)
        for x, yaw in ((x1, 90), (x0, -90)): k = at(g, (x, y + rise * .42, zc), yaw); g.box((-.22, -.18, 0), (.22, .22, .04), "trim", bev=.01); [g.box((-.18, -.14 + i * .055, .04), (.18, -.11 + i * .055, .055), "frame", skip="nz") for i in range(6)]; g.xf = k
def chimney(g, x0, x1, y0, y1, z0, z1): g.box((x0, y0, z0), (x1, y1, z1), "brick_dark", skip="ny"); g.box((x0 - .06, y1 - .12, z0 - .06), (x1 + .06, y1, z1 + .06), "concrete", bev=.02); xm, zm = (x0 + x1) / 2, (z0 + z1) / 2; g.cyl((xm, y1, zm), .11, .28, 10, "clay" if 0 else "roof")
WALLS = ["plaster", "plaster_yellow", "brick", "siding", "plaster_grey", "plaster_red", "plaster_green", "siding_blue", "brick_dark"]; WINDOWS = ["t:window_dark", "t:window_dark", "t:window_dark", "u:window_lit", "t:window_dark", "u:window_lit2", "t:window_dark", "u:window_tv"]
wcount = [0]
def wtex(n): o = WIN_MAP[n]; wcount[0] += 1; return o[wcount[0] % len(o)]
def house(T, m):
    d_ = m["data"]; w, d, style, garage, lit = d_["w"], d_["d"], d_["style"], d_["garage"], d_["lit"]; X = m["xf"]; M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = X
    ce = M @ np.array([0, 0, -d / 2, 1]); g = T.at(ce[0], ce[2]); k0 = g.xf.copy(); g.xf = M; wl = WALLS[style % 9]; rf = "roof" if style % 3 != 1 else "roof_dark"; h = 2.9 if style % 4 != 2 else 5.4; hw = w / 2; wood = wl.startswith("siding")
    seg = lambda a, b, n: [(a + (b - a) * i / n, a + (b - a) * (i + 1) / n) for i in range(n)]
    for a, b in seg(-hw, hw, 2): g.quad((a, .3, 0), (b, .3, 0), (b, h, 0), (a, h, 0), wl); g.quad((-a, .3, -d), (-b, .3, -d), (-b, h, -d), (-a, h, -d), wl, dens=.4)
    for a, b in seg(0, d, 2): g.quad((hw, .3, -a), (hw, .3, -b), (hw, h, -b), (hw, h, -a), wl); g.quad((-hw, .3, a - d), (-hw, .3, b - d), (-hw, h, b - d), (-hw, h, a - d), wl)
    g.box((-hw - .05, -.05, -d - .05), (hw + .05, .3, .05), "concrete", skip="ny", bev=.015)
    if wood or style % 2:
        for sx in (-1, 1):
            for z in (0, -d): x = sx * hw; g.box((min(x, x - sx * .13) - (.025 if sx < 0 else 0), .3, z - (.13 if z < 0 or 1 else 0) if z == 0 else z - .025), (max(x, x - sx * .13) + (.025 if sx > 0 else 0), h, z + .025 if z == 0 else z + .13), "trim", bev=.006)
    if h > 4: g.box((-hw - .03, 2.78, -d - .03), (hw + .03, 2.94, .04), "trim", bev=.01)
    roof(g, -hw, hw, -d, 0, h, 2.1, rf, wl); gutter(g, -hw - .45, hw + .45, h - .2, .48, (hw - .15,)); chimney(g, hw - 2.2, hw - 1.6, h + .6, h + 2.9, -d / 2 - .3, -d / 2 + .3)
    dx = -hw * .25; k = at(g, (dx - .5, .14, .012)); door_leaf(g, "front" if style % 2 == 0 else "back", 1.0, 2.03, .05, (1,)); g.xf = k; casing(g, "x", 0, dx, 1.0, .1, 2.17, 1, .1, .06)
    g.box((dx - .8, 0, 0), (dx + .8, .14, .9), "concrete", bev=.012, skip="ny,nz"); g.box((dx - .42, .14, .12), (dx + .42, .155, .62), "rubber", bev=.004, skip="ny")
    # Vordach auf zwei Pfosten mit weissem Gelaender
    g.box((dx - .98, 2.33, 0), (dx + .98, 2.45, 1.06), "trim", bev=.012, skip="nz"); g.quad((dx - 1.05, 2.45, 1.12), (dx + 1.05, 2.45, 1.12), (dx + 1.05, 2.86, 0), (dx - 1.05, 2.86, 0), rf); g.tri((dx + 1.05, 2.45, 1.12), (dx + 1.05, 2.45, 0), (dx + 1.05, 2.86, 0), "trim"); g.tri((dx - 1.05, 2.45, 0), (dx - 1.05, 2.45, 1.12), (dx - 1.05, 2.86, 0), "trim")
    for sx in (-1, 1):
        px = dx + sx * .84; g.box((px - .05, 0, .9), (px + .05, 2.33, 1.0), "frame", bev=.008); g.box((px - .08, 0, .87), (px + .08, .16, 1.03), "frame", bev=.008); g.box((px - .035, .92, .04), (px + .035, .98, .92), "frame", bev=.008); g.box((px - .025, .24, .04), (px + .025, .28, .92), "frame")
        for i in range(6): z = .13 + i * .135; g.box((px - .016, .28, z), (px + .016, .92, z + .032), "frame", dens=.5)
    g.box((dx + .66, 1.85, 0), (dx + .74, 2.02, .1), "metal_dark", bev=.01); g.box((dx + .665, 1.8, .02), (dx + .735, 1.86, .09), "white", bev=.01)
    kk = style * 3 + lit
    for wx in (-hw * .72, hw * .3, hw * .72):
        if abs(wx - dx) < 1.3: continue
        window_unit(g, wx, 1.6, 1.3, 1.3, wtex(WINDOWS[kk % 8])); kk += 3
        if wood or style % 3 == 0:       # Fensterlaeden
            for sx in (-1, 1): a = wx + sx * .93; g.box((a - .17, .97, 0), (a + .17, 2.23, .035), "shutter", bev=.006, skip="nz"); [g.box((a - .13, 1.03 + i * .058, .035), (a + .13, 1.065 + i * .058, .048), "shutter", skip="nz", dens=.5) for i in range(20)]
    if h > 4:
        for wx in (-hw * .6, 0, hw * .6): window_unit(g, wx, 4.2, 1.2, 1.2, wtex(WINDOWS[kk % 8])); kk += 5
    for sz in (-d * .3, -d * .7):
        for sx, o in ((1, 1), (-1, 2)): k = at(g, (sx * hw, 0, sz), 90 * sx); window_unit(g, 0, 1.6, 1.2, 1.2, wtex(WINDOWS[(kk + o) % 8])); g.xf = k
        kk += 1
    if garage:
        gx = hw if garage > 0 else -hw - 3.6; g.box((gx, 0, -6), (gx + 3.6, 2.5, -.6), wl, skip="py,ny" + (",nx" if garage > 0 else ",px")); g.box((gx - .08, 2.5, -6.1), (gx + 3.68, 2.62, -.5), "trim", bev=.01, mats={"py": "roof_dark"}); x0, x1 = gx + .4, gx + 3.2
        casing(g, "x", -.6, gx + 1.8, 2.8, 0, 2.2, 1, .12, .05); g.quad((x0, 0, -.59), (x1, 0, -.59), (x1, 2.2, -.59), (x0, 2.2, -.59), "garage", uv=(0, 0, 1, 1)); g.cyl((gx + 1.8 - .06, .95, -.58), .012, .12, 6, "metal_dark", axis="x")
        iv = np.linalg.inv(M); lc = lambda q: (iv @ np.append(np.array(q[:3], float), 1))[[0, 2]]; blocked = lambda u: gx - .2 < u[0] < gx + 3.8 and -.6 < u[1] < 4.4
        free = not any(blocked(lc(t["data"]["p"])) for t in MK if t["kind"] == "tree") and not any(blocked(lc(np.array(t["data"]["a"]) * (1 - v) + np.array(t["data"]["c"]) * v)) for t in MK if t["kind"] == "fence" for v in np.linspace(0, 1, 40))
        if free: tile(T, [(M @ np.array([x, .02, z, 1]))[:3] for x, z in ((gx + .3, 4.0), (gx + 3.3, 4.0), (gx + 3.3, -.6), (gx + .3, -.6))], "driveway", (0, 1, 0), 3)
        print("einfahrt", free, [round(float(v), 1) for v in M[:3, 3]]); p = M @ np.array([gx + 3.9 if garage > 0 else gx - .3, 0, -.9, 1]); yw = math.degrees(math.atan2(M[0, 2], M[2, 2]))
        put("metal_trash_can", p[:3], yw + 20, .9, tris=1800, parts=["=metal_trash_can", "=metal_trash_can_handle_left", "=metal_trash_can_handle_right", "=metal_trash_can_lid"])
    tile(T, [(M @ np.array([x, .03, z, 1]))[:3] for x, z in ((dx - .6, 4.0), (dx + .6, 4.0), (dx + .6, .9), (dx - .6, .9))], "sidewalk", (0, 1, 0), 3); yw = math.degrees(math.atan2(M[0, 2], M[2, 2]))
    if style % 3 == 0: p = M @ np.array([hw + .3, 0, -d * .5, 1]); put("exterior_aircon_unit", p[:3], yw + 90, .9, tris=2000, parts=["=exterior_aircon_unit"])
    if style % 3 == 1: p = M @ np.array([-hw - .25, .0, -d * .5, 1]); put("utility_box_01", p[:3], yw - 90, .8, tris=1500)
    g.xf = k0
def fence(T, m):
    d = m["data"]; a, c = V(*d["a"]), V(*d["c"]); h = d["h"]; ax = 0 if abs(c[0] - a[0]) > .01 else 2; L = c[ax] - a[ax]; s0 = a if L > 0 else c; L = abs(L); u = V(1, 0, 0) if ax == 0 else V(0, 0, 1); n = V(0, 0, 1) if ax == 0 else V(1, 0, 0); mid = (a + c) / 2; g = T.at(mid[0], mid[2]); k = g.xf.copy(); M = np.eye(4); M[:3, 0] = u; M[:3, 2] = n if ax == 0 else n; M[:3, 3] = s0
    if ax == 2: M[:3, 0] = V(0, 0, 1); M[:3, 2] = V(-1, 0, 0)
    g.xf = k @ M
    if d["mat"] == "hedge": hedge(T, g, 0, L, -.42, .42, h, g.xf)
    else:
        x = 0
        while x < L - .02: w = min(.145, L - x); dy = rnd.uniform(-.05, .02); g.box((x + .004, .04, -.012 + rnd.uniform(-.005, .005)), (x + w - .004, h + dy, .012), "fence", dens=.6); x += .15
        for y in (.32, h - .35): g.box((0, y, -.06), (L, y + .09, -.013), "fence", dens=.6); 
        for x in np.arange(0, L + .1, 2.4): g.box((min(x, L - .1), 0, -.13), (min(x, L - .1) + .1, h + .06, -.05), "fence", dens=.6)
    g.xf = k
def hedge(T, g, x0, x1, z0, z1, h, xf):
    g.box((x0 + .1, 0, z0 + .12), (x1 - .1, h - .14, z1 - .12), "hedge", dens=.35); vs = []; fs = []; uv = []; A = (x1 - x0) * h * 2 + (x1 - x0) * (z1 - z0); n = int(A * 24)
    for _ in range(n):
        r = rnd.random() * (2 * h + (z1 - z0)); x = rnd.uniform(x0, x1)
        if r < h: p, nn = (x, max(.1, r), z1 - .1), (0, .25, 1)
        elif r < 2 * h: p, nn = (x, max(.1, r - h), z0 + .1), (0, .25, -1)
        else: p, nn = (x, h - .1, rnd.uniform(z0 + .1, z1 - .1)), (0, 1, 0)
        nn = V(*nn) + V(rnd.gauss(0, .5), rnd.gauss(0, .4), rnd.gauss(0, .5)); nn /= np.linalg.norm(nn); t = np.cross(nn, V(rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))); t /= np.linalg.norm(t); b = np.cross(nn, t); s = rnd.uniform(.17, .3); p = V(*p) + nn * rnd.uniform(-.02, .07); i = len(vs)
        for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1)): vs.append(tuple((xf @ np.append(p + t * a * s + b * c * s, 1))[:3])); uv.append((a * .5 + .5, c * .5 + .5))
        fs.append((i, i + 1, i + 2, i + 3))
    mesh_prop("hedge", vs, fs, uv, "c:hedge_card")
def scatter_leaves(areas, n, smin=.05, smax=.1):
    """einzelne trockene Blaetter; areas = [(x0, z0, x1, z1, y, Gewicht)]"""
    by = {}; W = [a[5] for a in areas]
    for _ in range(n):
        a = rnd.choices(areas, W)[0]; x, z = rnd.uniform(a[0], a[2]), rnd.uniform(a[1], a[3])
        if noise2(x * .7, z * .7) < rnd.random() * .8: continue
        vs, fs, uv = by.setdefault(zone_of(x, z), ([], [], [])); s = rnd.uniform(smin, smax); r = rnd.uniform(0, 6.28); c, q = math.cos(r) * s, math.sin(r) * s; y = a[4] + .006 + rnd.uniform(0, .012); i = len(vs); t1, t2 = rnd.uniform(-.25, .5) * s, rnd.uniform(-.2, .5) * s
        vs += [(x - c + q, y, z - q - c), (x + c + q, y + max(0, t1), z + q - c), (x + c - q, y + max(0, t2), z + q + c), (x - c - q, y, z - q + c)]; u, v = rnd.randrange(4) / 4, rnd.randrange(4) / 4; uv += [(u, v), (u + .25, v), (u + .25, v + .25), (u, v + .25)]; fs.append((i + 3, i + 2, i + 1, i))
    for z, (vs, fs, uv) in by.items(): mesh_prop("laub_" + z, vs, fs, uv, "c:leaves", False)
def tufts(areas, dens, smin=.28, smax=.62, gate=.38):
    """Grasbueschel aus gekreuzten Karten; areas = [(x0, z0, x1, z1, y)]"""
    by = {}
    for x0, z0, x1, z1, y in areas:
        for _ in range(int((x1 - x0) * (z1 - z0) * dens)):
            x, z = rnd.uniform(x0, x1), rnd.uniform(z0, z1); q = noise2(x * .45, z * .45, 5) * .65 + noise2(x * 1.7, z * 1.7, 9) * .35; e = min(x - x0, x1 - x, z - z0, z1 - z); q += max(0, .35 - e) * .5
            if q < gate: continue
            if -105.4 < x < -102.6 and 38.8 < z < 43.8: continue      # Weg und Stufen vor Nr. 17
            vs, fs, uv = by.setdefault(zone_of(x, z), ([], [], [])); h = rnd.uniform(smin, smax) * (.55 + q * .7); w = h * rnd.uniform(.9, 1.3); a0 = rnd.uniform(0, 3.14); u = rnd.randrange(4) / 4
            for k in range(2):
                a = a0 + k * 1.57 + rnd.uniform(-.3, .3); c, s = math.cos(a) * w / 2, math.sin(a) * w / 2; lx, lz = rnd.gauss(0, .1) * h, rnd.gauss(0, .1) * h; i = len(vs)
                vs += [(x - c, y - .02, z - s), (x + c, y - .02, z + s), (x + c + lx, y + h, z + s + lz), (x - c + lx, y + h, z - s + lz)]; uv += [(u + .004, 0), (u + .246, 0), (u + .246, 1), (u + .004, 1)]; fs.append((i, i + 1, i + 2, i + 3))
    for z, (vs, fs, uv) in by.items(): mesh_prop("gras_" + z, vs, fs, uv, "c:grass_card", False)
def lamp_post(g, p, yaw, on):
    k = at(g, p, yaw); g.cyl((0, 0, 0), .11, .5, 10, "metal_dark", rt=.09); g.cyl((0, .5, 0), .075, 5.6, 10, "metal_dark", rt=.05, caps=False); pr = None
    for i in range(7): t = i / 6; q = (0, 6.0 + .28 * math.sin(t * 1.4), t * 1.75); (g.beam(pr, q, .028, "metal_dark") if pr else None); pr = q
    g.box((-.13, 6.14, 1.66), (.13, 6.3, 2.36), "metal_dark", bev=.04); g.box((-.1, 6.09, 1.8), (.1, 6.15, 2.28), "sodium" if on else "lamp_off", bev=.03); g.box((-.05, 1.0, .06), (.05, 1.35, .1), "metal_dark", bev=.01); g.xf = k
def wire(pts, r=.011):
    vs = []; fs = []; uv = []
    for a, b in zip(pts, pts[1:]):
        a, b = V(*a), V(*b); n = 14; L = np.linalg.norm(b - a); prev = None
        for i in range(n + 1):
            t = i / n; p = a + (b - a) * t - V(0, 1, 0) * math.sin(math.pi * t) * L * .022; i0 = len(vs); vs += [tuple(p + V(0, r, 0)), tuple(p + V(r, -r * .6, r)), tuple(p + V(-r, -r * .6, -r))]; uv += [(t, 0), (t, .5), (t, 1)]
            if i: 
                for q in range(3): fs.append((i0 - 3 + q, i0 - 3 + (q + 1) % 3, i0 + (q + 1) % 3, i0 + q))
    mesh_prop("draht", vs, fs, uv, "rubber")
def build():
    reset(); EMIT.update({"sodium": ((1, .55, .18), 14), "w:win_lit1": ((1, .66, .3), 1.5), "w:win_lit2": ((1, .7, .36), 1.3), "w:win_tv": ((.35, .5, 1), .8), "w:win_school_lit": ((.85, 1, .82), 1.2)}); sky("belfast_sunset_puresky", .62, rot=SK["bl"]); light("SUN", (-8, 1.75, -6.0), 5.5, (1, .52, .24), .02, (0, 0, 0)); T = Town()
    play = lambda m: 1.0 if (-62 < m[0] < 20 and -42 < m[2] < 96) or (-142 < m[0] <= -62 and 36 < m[2] < 60) else (.35 if (-150 < m[0] < 34 and -48 < m[2] < 108) else .12)
    onroad = lambda m: (-46 < m[0] < -36 and -40 < m[2] < 92) or (-140 < m[0] < -26 and 43 < m[2] < 53) or (-36 < m[0] < -14.3 and -6 < m[2] < 24) or (-14 < m[0] < 18 and 11 < m[2] < 24)
    for q, P, c, n in quads(("school", "school_out", "yard", "streets", "houses", "house17", "signs", "garden17"), skip=("house", "fence", "window", "lampbox"), layer=1):
        m = q["m"]
        if m in ("hedge", "chainlink", "t:door_front") or (m == "metal_dark" and gname(q) in ("yard", "school_out")): continue
        if m in WIN_MAP:
            w, h = np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[3] - P[0]); g = T.at(c[0], c[2]); k = g.xf.copy(); M = np.eye(4); M[:3, 0] = (P[1] - P[0]) / w; M[:3, 1] = (P[3] - P[0]) / h; M[:3, 2] = n; M[:3, 3] = c; g.xf = M
            if gname(q) == "house17": g.quad((-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0), "w:win_dark3", uv=(0, 0, 1, 1))
            else: window_unit(g, 0, 0, w, h, wtex(m), sashes=2, trim=.07 if "school" in m else .09)
            g.xf = k; continue
        if m == "t:white" and q["l"]: 
            if n[1] > .9: m = "road_paint"
            else: m = "white"
        if m == "grass": m = "leaves_ground" if rnd.random() < 0 else "grass"; P = [p + V(0, .0, 0) for p in P]
        if m in ("roof_dark",) and gname(q) == "house17" and abs(n[1]) < .99: continue
        if gname(q) == "house17" and m == "siding" and len(P) == 3: continue
        if m == "sidewalk" and abs(n[1]) < .5: m = "curb"
        if len(P) == 3: T.at(c[0], c[2]).tri(*P, m); continue
        big = max(np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[3] - P[0]))
        if q.get("uv") or big < 6: T.at(c[0] + n[0] * .3, c[2] + n[2] * .3).quad(*P, m, uv=q["uv"] if q.get("uv") and m[1] == ":" else None)
        elif m == "grass": tile(T, P, m, n, 6.0, .8, lambda p: 0 if onroad(p) else play(p))
        else: tile(T, P, m, n, 8.0, 1.0 if abs(n[1]) < .5 or play(c) else 1.0)
    # Bordsteine
    for x, za, zb in ((-38.0, -40, 43), (-44.0, -40, 43), (-38.0, 53, 92), (-44.0, 53, 92)):
        s = 1 if x > -41 else -1; a, b = sorted((x - s * .02, x + s * .13))
        for z in np.arange(za, zb, 1.0): T.at(x, z).box((a, -.1, z + .004), (b, .092, min(z + .996, zb)), "curb", bev=.014, skip="ny", dens=.5)
    for z, xa, xb in ((45.0, -140, -44), (45.0, -38, -26), (51.0, -140, -44), (51.0, -38, -26)):
        s = -1 if z < 48 else 1; a, b = sorted((z - s * .02, z + s * .13))
        for x in np.arange(xa, xb, 1.0): T.at(x, z).box((x + .004, -.1, a), (min(x + .996, xb), .092, b), "curb", bev=.014, skip="ny", dens=.5)
    # Risse und Flicken auf der Fahrbahn
    for i in range(34):
        if i % 2: x, z = rnd.uniform(-43, -39), rnd.uniform(-36, 90)
        else: x, z = rnd.uniform(-136, -46), rnd.uniform(46, 50)
        s = rnd.uniform(1.0, 2.1); a = rnd.uniform(0, 6.28); c_, s_ = math.cos(a) * s, math.sin(a) * s; T.at(x, z).quad((x - c_ + s_, .006, z - s_ - c_), (x - c_ - s_, .006, z - s_ + c_), (x + c_ - s_, .006, z + s_ + c_), (x + c_ + s_, .006, z + s_ - c_), "c:cracks", uv=(0, 0, 1, 1), dens=.3)
    for i in range(16):
        if i % 2: x, z = rnd.uniform(-43, -39.4), rnd.uniform(-34, 88)
        else: x, z = rnd.uniform(-134, -48), rnd.uniform(46, 50)
        w, h = rnd.uniform(.5, 1.3), rnd.uniform(.6, 2.2); r_ = lambda: rnd.uniform(.86, 1.1); T.at(x, z).quad(*[(x + sx * w * r_(), .004, z + sz * h * r_()) for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1))], "asphalt_patch")
    for x, z in ((-40, 20), (-70, 49.5), (-108, 46.5), (-41.6, -14), (-28, 14)): put("water_manhole_cover", (x, -.045 if 1 else 0, z), rnd.uniform(0, 90), 1.12, tris=1600)
    # Haeuser, Zaeune, Baeume, Laternen
    for m in MK:
        if m["kind"] == "house": house(T, m)
        elif m["kind"] == "fence": fence(T, m)
    for (x0, y0, z0, x1, y1, z1) in ((-14.25, 0, -14.6, 30, 2.4, -13.8), (18, 0, -13.8, 18.8, 2.4, 24), (-110.6, 0, 39.2, -110.0, 1.5, 43), (-98.0, 0, 39.2, -97.4, 1.5, 43)):
        if x1 - x0 > z1 - z0:
            for a in np.arange(x0, x1, 6): b = min(a + 6, x1); hedge(T, T.at((a + b) / 2, z0), a, b, z0, z1, y1, np.eye(4))
        else:
            M = np.eye(4); M[:3, 0] = V(0, 0, 1); M[:3, 2] = V(-1, 0, 0); M[:3, 3] = ((x0 + x1) / 2, 0, 0)
            for a in np.arange(z0, z1, 6): b = min(a + 6, z1); g = T.at(x0, (a + b) / 2); g.xf = M; hedge(T, g, a, b, -(x1 - x0) / 2, (x1 - x0) / 2, y1, M); g.xf = np.eye(4)
    hs = {}
    for i, m in enumerate(q for q in MK if q["kind"] == "tree"):
        d = m["data"]; tree(d["p"], int(d["kind"]), d["s"] * 1.0, (i * 67) % 360)
    for m in MK:
        if m["kind"] == "bush": p = m["data"]["p"]; put("searsia_lucida", (p[0], -.05, p[2]), rnd.uniform(0, 360), .85 * m["data"]["s"], tris=6000, parts=["searsia_lucida_%s_" % rnd.choice("cde")])
    lit = []
    for m in MK:
        if m["kind"] == "streetlamp":
            d = m["data"]; p = d["p"]; lamp_post(T.at(p[0], p[2]), p, d["yaw"], d["on"]); a = math.radians(d["yaw"]); hd = (p[0] + math.sin(a) * 2.05, p[1] + 6.05, p[2] + math.cos(a) * 2.05); l = light("SPOT", hd, 2600, (1, .58, .24), .12, (hd[0], 0, hd[2])); l.data.spot_size = 2.7; l.data.spot_blend = .8; lit.append((p, l, d["on"]))
    # Zaun um den Hof
    def chain(a, b):
        a, b = V(*a), V(*b); L = np.linalg.norm(b - a); n = max(1, round(L / 3)); u = (b - a) / L
        for i in range(n):
            p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n; g = T.at((p + q)[0] / 2 + .01, (p + q)[2] / 2 - .01); up = V(0, 2.12, 0); l = L / n; g.quad(p + V(0, .03, 0), q + V(0, .03, 0), q + up, p + up, "c:chainlink", uv=(0, 0, l / .075, 2.1 / .075), dens=.3); g.cyl(tuple(p), .03, 2.25, 8, "metal"); g.beam(p + up, q + up, .017, "metal")
        T.at(b[0] + .01, b[2] - .01).cyl(tuple(b), .03, 2.25, 8, "metal")
    chain((-36, 0, -6), (-36, 0, 6.9)); chain((-36, 0, 11.1), (-36, 0, 24)); chain((-36, 0, 24), (18, 0, 24)); chain((-36, 0, -6), (-14.25, 0, -6))
    # Hof: Fahrradstaender, Baenke, Korb, Vordachpfosten
    g = T.geo["yard"]
    for k in range(6): z = 16.0 + k * .7; [g.cyl((x, 0, z), .02, .78, 8, "chrome", caps=False) for x in (-33.45, -31.98)]; g.cyl((-33.47, .78, z), .02, 1.51, 8, "chrome", axis="x")
    for z in (2.0, 15.5): put("painted_wooden_bench", (-18.8, 0, z + .22), 180 if z > 10 else 0, (2.05, 1.0, 1.0), tris=600)
    g.cyl((-25, 0, 21.5), .06, 3.0, 10, "metal_dark"); g.box((-25.9, 2.65, 21.2), (-24.1, 3.7, 21.24), "white", bev=.008); [g.box(a, b, "red") for a, b in (((-25.3, 2.85, 21.19), (-24.7, 2.89, 21.2)), ((-25.3, 3.25, 21.19), (-24.7, 3.29, 21.2)), ((-25.3, 2.85, 21.19), (-25.26, 3.29, 21.2)), ((-24.74, 2.85, 21.19), (-24.7, 3.29, 21.2)))]
    for i in range(16): a, b = i * math.tau / 16, (i + 1) * math.tau / 16; g.beam((-25 + math.cos(a) * .225, 2.85, 20.93 + math.sin(a) * .225), (-25 + math.cos(b) * .225, 2.85, 20.93 + math.sin(b) * .225), .009, "red")
    for z in (7.37, 10.02): g.cyl((-16.02, 0, z), .07, 2.5, 12, "metal_dark")
    g.box((-15.6, 2.44, 8.3), (-14.8, 2.5, 9.1), "lamp_cold", bev=.01); light("AREA", (-15.2, 2.42, 8.7), 60, (.85, .97, .88), .7, (-15.2, 0, 8.7)); casing(g, "z", -14.25, 8.7, 1.7, 0, 2.3, -1, .1, .05, "metal_dark"); put("rubber_boots", (0, -90, 0), 0, 1, tris=1800) if 0 else None
    put("security_light", (-14.4, 3.0, 3.0), -90, .8, tris=1200)
    # Haus Nr. 17: Dach, Fenster, Vordach
    g = T.geo["bk_w"]; roof(g, -110.1, -97.9, 29.9, 39.1, 2.9, 2.2, "roof_dark", "siding", .5); k = at(g, (0, 0, 39.1)); gutter(g, -110.6, -97.4, 2.7, .53, (-98.05,)); g.xf = k
    for c, w in ((-107.4, 1.5), (-100.6, 1.3)): casing(g, "x", 39.1, c, w, 1.0, 2.2, 1, .1, .045); g.box((c - w / 2 - .14, .93, 39.1), (c + w / 2 + .14, 1.0, 39.23), "trim", bev=.008); g.quad((c - w / 2, 1.0, 39.1), (c - w / 2, 1.0, 38.9), (c - w / 2, 2.2, 38.9), (c - w / 2, 2.2, 39.1), "trim")
    casing(g, "x", 39.1, -104, 1.0, .15, 2.2, 1, .11, .05)
    for sx in (-1, 1):
        px = -104 + sx * 1.0; g.box((px - .055, 0, 40.24), (px + .055, 2.46, 40.35), "frame", bev=.008); g.box((px - .035, 1.05, 39.12), (px + .035, 1.12, 40.26), "frame", bev=.008); g.box((px - .025, .32, 39.12), (px + .025, .37, 40.26), "frame")
        for i in range(8): z = 39.2 + i * .135; g.box((px - .016, .37, z), (px + .016, 1.05, z + .032), "frame", dens=.5)
        for z in (39.0, 30.0): x = -104 + sx * 6.1; g.box((min(x, x - sx * .13) - (.03 if sx < 0 else 0), .25, z - .1), (max(x, x - sx * .13) + (.03 if sx > 0 else 0), 2.9, z + .13), "trim", bev=.006)
    g.quad((-105.2, 2.56, 40.5), (-102.8, 2.56, 40.5), (-102.8, 3.0, 39.1), (-105.2, 3.0, 39.1), "roof_dark"); g.tri((-102.8, 2.56, 40.5), (-102.8, 2.56, 39.1), (-102.8, 3.0, 39.1), "trim"); g.tri((-105.2, 2.56, 39.1), (-105.2, 2.56, 40.5), (-105.2, 3.0, 39.1), "trim")
    g.box((-104.07, 2.3, 39.62), (-103.93, 2.45, 39.78), "ceramic", bev=.02); g.box((-104.45, .15, 39.25), (-103.55, .165, 39.75), "rubber", bev=.004)
    # Briefkasten mit gewoelbtem Deckel
    # Autos
    for m in MK:
        if m["kind"] != "car": continue
        d = m["data"]; p, y, f = d["p"], d["yaw"], d["file"]
        if abs(p[0] + 94.5) < .1: continue
        if p[0] < -110: put("covered_car", p, y + 0, 1.0, tris=9000)
        elif "wagon" in f: car("wagon", p, y, "paint_beige")
        elif "hatch" in f: car("hatch", p, y, "paint_blue")
        elif "sedan" in f: car("sedan", p, y, "paint_red")
        else: car("pickup", p, y, "paint_white")
    keep = list(PROPS); PROPS.clear(); car("wagon", (-94.5, 0, 49.8), -90, "paint_black"); van = join_props("van"); PROPS.extend(keep)
    # Muelltonnen, Hydrant, Sperren, Saecke
    TC = ["=metal_trash_can_rust", "=metal_trash_can_rust_handle_left", "=metal_trash_can_rust_handle_right", "=metal_trash_can_rust_lid"]
    for p in ((-45.3, .08, -3.5), (-76.0, .08, 44.3), (-108.6, .08, 52.5), (-45.4, .08, 22.0)): put("metal_trash_can", p, rnd.uniform(0, 360), 1.0, tris=1500, parts=TC); put("trashbag", (p[0] + rnd.choice((-.1, .1)), p[1], p[2] + .72), rnd.uniform(0, 360), .95, tris=1800)
    put("fire_hydrant", (-45.2, .08, 41.0), 90, 1.0, tris=6000, parts=["=fire_hydrant", "=fire_hydrant_cap_01", "=fire_hydrant_cap_02", "=fire_hydrant_cap_03"])
    for x, z, yaw in ((-28.5, 48.0, 90), (-41.0, -37.0, 0)):
        for off in (-1.9, 0, 1.9): a = math.radians(yaw); put("concrete_road_barrier", (x + math.cos(a) * off, 0, z - math.sin(a) * off + (0)), yaw, 1.15, tris=1800)
        g = T.at(x, z); k = at(g, (x, 0, z), yaw)
        for sx in (-1.4, 1.4): g.box((sx - .04, 0, .55), (sx + .04, 1.5, .63), "metal_white", bev=.006)
        for y in (.95, 1.27): [g.box((-1.8 + i * .3, y, .63), (-1.5 + i * .3, y + .22, .66), "red" if i % 2 else "white") for i in range(12)]
        g.xf = k
    # Strommasten mit Leitungen
    for line in ([(x, 54.1) for x in (-46.8, -67.5, -91, -114, -137)], [(-47.0, z) for z in (-34, -14.5, 14, 36)]):
        tops = []
        for x, z in line: g = T.at(x, z); g.cyl((x, 0, z), .13, 8.6, 10, "bark", rt=.09); al = abs(line[0][0] - line[1][0]) > 1; bx = (lambda s: (x, 8.0, z + s)) if al else (lambda s: (x + s, 8.0, z)); g.beam(bx(-.95), bx(.95), .055, "bark"); [g.cyl((bx(s)[0], 8.05, bx(s)[2]), .035, .13, 8, "ceramic") for s in (-.85, 0, .85)]; tops.append([(bx(s)[0], 8.2, bx(s)[2]) for s in (-.85, 0, .85)] + [(x, 6.9, z)])
        for i in range(4): wire([t[i] for t in tops], .011 if i < 3 else .02)
    # Gras, Unkraut, Laub, Aeste
    GR = ["grass_medium_02_a", "grass_medium_02_b", "grass_medium_02_c", "grass_medium_02_d", "grass_medium_02_e"]
    yards = [(-50.2, -40, -46.2, 42.6), (-35.6, 24.6, -31.8, 42.6), (-64, 39.5, -46.4, 42.8), (-140, 39.5, -64, 42.8), (-140, 53.2, -46.4, 56.6), (-35.7, 53.4, -31.8, 92), (-50.2, 53.4, -46.3, 92)]
    for a in yards:
        n = int((a[2] - a[0]) * (a[3] - a[1]) * .75)
        for _ in range(n):
            x, z = rnd.uniform(a[0], a[2]), rnd.uniform(a[1], a[3])
            if noise2(x * .35, z * .35, 2) > .42: put("grass_medium_02", (x, -.05, z), rnd.uniform(0, 360), rnd.uniform(.7, 1.25), tris=150, parts=["=" + rnd.choice(GR[2:])])
    for _ in range(150):
        x, z = rnd.uniform(-14, 17), rnd.uniform(-13.5, -.8); put("grass_medium_02", (x, -.05, z), rnd.uniform(0, 360), rnd.uniform(.7, 1.3), tris=150, parts=["=" + rnd.choice(GR[2:])])
    tufts([(*a, -.04) for a in yards] + [(-14, -13.6, 17.8, -1.2, -.04), (-141, 57, -46, 62, -.04)], 4.2 if not FAST else 3.2)
    tufts([(*a, -.04) for a in yards] + [(-14, -13.6, 17.8, -1.2, -.04)], 9, .07, .2, .3)
    tufts([(-46.1, -40, -45.8, 43, .05), (-36.2, -40, -35.9, 43, .05), (-140, 42.8, -46, 43.1, .05), (-140, 52.9, -46, 53.2, .05), (-36.3, -6, -35.8, 6.6, -.02), (-36.3, 11.3, -35.8, 24, -.02), (-36, 23.6, 18, 24.1, -.02), (-14.5, 11.3, -14, 23, -.02), (-36, -6.2, -14.5, -5.6, -.02), (-110.2, 39.1, -105.2, 39.5, -.04), (-102.8, 39.1, -97.9, 39.5, -.04)], 7, .16, .4, .3)
    for _ in range(60): put("weed_plant_02", rnd.choice([(-46.05, .06, rnd.uniform(-38, 42)), (-35.95, .06, rnd.uniform(-38, 42)), (rnd.uniform(-138, -47), .06, 42.95), (rnd.uniform(-138, -47), .06, 53.05)]), rnd.uniform(0, 360), rnd.uniform(.9, 1.6), tris=350, parts=["weed_plant_02_%s_" % rnd.choice("abc")])
    for _ in range(26): x, z = rnd.choice([(rnd.uniform(-50, -46.5), rnd.uniform(-38, 42)), (rnd.uniform(-138, -48), rnd.uniform(40, 42.8)), (rnd.uniform(-34, -16), rnd.uniform(-5, 6)), (rnd.uniform(-138, -48), rnd.uniform(53.5, 56))]); put("dry_branches_medium_01", (x, -.03, z), rnd.uniform(0, 360), rnd.uniform(.7, 1.1), tris=700, parts=["=dry_branches_medium_01_" + rnd.choice("abc")])
    scatter_leaves([(a[0], a[1], a[2], a[3], -.035, (a[2] - a[0]) * (a[3] - a[1])) for a in yards] + [(-46, -40, -44.1, 43, .08, 420), (-38, -40, -36, 43, .08, 420), (-44, -40, -43.3, 44, 0, 420), (-38.7, -40, -38, 44, 0, 420), (-140, 43, -46, 45, .08, 560), (-140, 45, -44, 45.8, 0, 460), (-140, 50.2, -44, 51, 0, 460), (-140, 51, -46, 53, .08, 560), (-44, -38, -38, 90, .0, 260), (-138, 45, -46, 51, 0, 260), (-36, -6, -14.5, 24, 0, 330), (-36, 20, 18, 24, 0, 300), (-14, -13, 18, -.5, -.035, 260), (-46, 53, -44, 92, .08, 160), (-38, 53, -36, 92, .08, 160)], 21000 if not FAST else 9000)
    # Horizont
    for a, b in (((-150, -62), (46, -62)), ((46, -62), (46, 112)), ((46, 112), (-150, 112)), ((-150, 112), (-150, -62))):
        L = math.dist(a, b); n = round(L / 50); 
        for i in range(n):
            p = [a[j] + (b[j] - a[j]) * i / n for j in (0, 1)]; q = [a[j] + (b[j] - a[j]) * (i + 1) / n for j in (0, 1)]; T.at((p[0] + q[0]) / 2, (p[1] + q[1]) / 2).quad((p[0], -.5, p[1]), (q[0], -.5, q[1]), (q[0], 11, q[1]), (p[0], 11, p[1]), "c:treeline", uv=(i * .37 % 1, 0, .7, 1), dens=.05)
    dummy((-104.45, .15, 38.98), (-103.55, 2.2, 39.02), (.25, .1, .06)); dummy((-111, 0, 31), (-97, 2.6, 38.8), (.02, .02, .02)); dummy((-14.2, 0, 7.85), (-14.1, 2.3, 9.55), (.2, .25, .22)); dummy((.01, 0, .1), (8.9, 3.1, 7), (.35, .33, .28)); dummy((-.2, 3.2, -.2), (9.2, 3.39, 7))
    LAMPS = lit; T.sort_props(); return T, van, lit
def outside():
    T, van, lit = build(); only = [a for a in argv[1:] if a in ZN]
    if PREV:
        for k in ZN: ob, _ = build_arch(T.geo[k], k, 2048, 30); PROPS.extend(T.pr[k]); 
        tot = join_props("alles")
        for i, c in enumerate([((-41, 1.7, 14), (-45, 1.6, 40), 90), ((-41, 1.7, 30), (-41, 2.2, -20), 90), ((-88, 1.7, 47), (-108, 1.4, 40), 90), ((-20, 1.7, 9), (-41, 1.6, 6), 90), ((-60, 1.7, 48), (-100, 1.5, 49), 90), ((-104, 1.7, 46.5), (-103.6, 1.6, 39), 90)]): shot(WORK + "prev_out_%d.png" % i, *c, samples=40)
        return
    live = {"bk_w": [("lamp17", [l for p, l, on in lit if not on], 3.0), ("porch", [light("POINT", (-103.99, 2.26, 39.72), 45, (1, 1, 1), .06)], 3.0)]}; allv = [o for v in live.values() for q in v for o in q[1]]
    arch = {k: build_arch(T.geo[k], k, 2048, 40) for k in ZN}; pr = {}
    for k in ZN: PROPS.extend(T.pr[k]); pr[k] = join_props(k + "_props")
    for k in only or ZN:
        for o in allv: o.hide_render = True
        a, img = arch[k]; s = 20 if FAST else 90; meta = {"range": 4.0, "replaces": ["school_out", "yard", "streets", "houses", "house17", "signs", "garden17"] if k == "yard" else []}
        meta["box"] = {"yard": [-36.4, -1, -62, 46, 12, 24.5], "st_n": [-62, -1, -62, -36.4, 12, 22], "st_s": [-62, -1, 22, 46, 12, 112], "bk_e": [-92, -1, 22, -62, 12, 112], "bk_w": [-150, -1, 39.12, -92, 12, 112]}[k]
        bake(a, img, pr[k], k, s, 4.0); LIVE.clear(); LIVE.extend(live.get(k, []))
        if LIVE: meta["live"] = bake_live(a, pr[k], k, 2048, max(20, s // 2))
        px = {"yard": (-35, -5, 17, 23), "st_n": (-47, -39, -35, 21), "st_s": (-47, 23, -27, 91), "bk_e": (-91, 41, -63, 55), "bk_w": (-139, 41, -93, 55)}[k]; st = 2.0; nx, nz = int((px[2] - px[0]) / st) + 1, int((px[3] - px[1]) / st) + 1; meta["probes"] = bake_probes(probe_mesh((px[0], px[1]), nx, nz, st, 1.1), (px[0], px[1]), nx, nz, st, 1.1, max(32, s // 2)); objs = [a, pr[k]]
        if k == "bk_w" or k == "bk_e" and 1:
            if k == "bk_e": van.name = "node_van"; bake(None, None, van, "van", s, 4.0) if 0 else None
        if -94.5 <= -92 and k == "bk_w": van.name = "node_van"; bake(None, None, van, "van", s, 4.0); objs.append(van)
        export_keep(objs, k); json.dump(meta, open(OUT + k + ".json", "w"))
def export_keep(objs, name):
    """wie export, laesst die Bilder in den Materialien der uebrigen Zonen stehen"""
    objs = split_mats(objs); bpy.ops.object.select_all(action="DESELECT"); st = {}; back = []
    for o in objs:
        if not o: continue
        o.select_set(True)
        for i, m in enumerate(o.data.materials):
            if m.node_tree and any(n.type == "TEX_IMAGE" for n in m.node_tree.nodes):
                q = st.get(m.name) or bpy.data.materials.new(m.name.split("|")[0]); st[m.name] = q; o.data.materials[i] = q; back.append((o, i, m))
    nm = {}
    for o in objs:
        if o:
            for m in o.data.materials: nm[m.name] = m
    bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", use_selection=True, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_tangents=False, export_animations=False, export_apply=False); print("GLB", name, os.path.getsize(OUT + name + ".glb") // 1024, "KB")
    for o, i, m in back: o.data.materials[i] = m        # sonst werfen die Laubkarten dieser Zone in den naechsten Backlaeufen volle Schatten
if __name__ == "__main__": outside()
