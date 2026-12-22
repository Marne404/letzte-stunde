# Blender-Bibliothek fuer die realistische Fassung: Geometrie sammeln, Modelle setzen, Licht backen, GLB schreiben.
# Koordinaten in Godot-Achsen (x, y hoch, z); Umrechnung nach Blender erst beim Mesh-Bau: (x, -z, y).
import bpy, bmesh, json, math, os, random, sys
import numpy as np
from mathutils import Matrix, Vector
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + "/../..") + "/"; DL = R + "dl/real/"; WORK = DL + "work/"; OUT = R + "assets/real/zones/"
os.makedirs(OUT, exist_ok=True); os.makedirs(WORK + "lm", exist_ok=True)
rnd = random.Random(4711)
def B(p): return Vector((p[0], -p[2], p[1]))
def V(*a): return np.array(a, float)

# name -> (Texturdatei in dl/real/tex, Kachelgroesse m, Toenung)
MAT = json.load(open(R + "tools/real/materials.json"))
_avg = {}
def avg_color(key):
    """mittlere Farbe (linear) einer Materialdefinition, fuer die Lichtberechnung"""
    if key in _avg: return _avg[key]
    m = MAT.get(key); c = np.array([.5, .5, .5])
    if m and m.get("tex"):
        p = DL + "tex/%s_diffuse.jpg" % m["tex"]
        im = bpy.data.images.load(p); im.scale(16, 16); a = np.array(im.pixels[:]).reshape(-1, 4)[:, :3]; bpy.data.images.remove(im)
        a = np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); c = a.mean(0)
    elif key[:2] in ("t:", "u:", "c:", "w:"):
        for q in (R + "assets/real/tex/", R + "assets/textures/"):
            if os.path.exists(q + key[2:] + ".png"):
                im = bpy.data.images.load(q + key[2:] + ".png"); im.scale(16, 16); a = np.array(im.pixels[:]).reshape(-1, 4); a = a[a[:, 3] > .3][:, :3] if (a[:, 3] > .3).any() else a[:, :3]; bpy.data.images.remove(im); c = (a ** 2.2).mean(0); break
    if m: c = c * np.array(m.get("tint", [1, 1, 1]))
    _avg[key] = np.clip(c, 0, .9); return _avg[key]

class Geo:
    """Sammelt Vierecke/Dreiecke je Material. Jedes Viereck ist ein eigenes Rechteck in der Lichtkarte."""
    def __init__(s): s.f = []; s.xf = np.eye(4); s.dens = 1.0
    def tr(s, p): return (s.xf @ np.append(np.asarray(p, float), 1))[:3]
    def quad(s, a, b, c, d, mat, uv=None, col=(1, 1, 1), dens=None, sm=None):
        P = [s.tr(p) for p in (a, b, c, d)]; w = np.linalg.norm(P[1] - P[0]); h = np.linalg.norm(P[3] - P[0])
        if w < 1e-5 or h < 1e-5: return
        if uv is None:
            ms = MAT.get(mat, {}).get("size", 1.0); ms = ms if isinstance(ms, list) else [ms, ms]
            ua = (P[1] - P[0]) / w; va = (P[3] - P[0]) / h; uv = [(p @ ua / ms[0], p @ va / ms[1]) for p in P]
        else:
            x, y, uw, uh = uv; uv = [(x, 1 - y - uh), (x + uw, 1 - y - uh), (x + uw, 1 - y), (x, 1 - y)]
        s.f.append((P, uv, mat, col, w, h, (dens or 1) * s.dens))
    def tri(s, a, b, c, mat, col=(1, 1, 1)):
        P = [s.tr(p) for p in (a, b, c)]; e = P[1] - P[0]; w = np.linalg.norm(e); ua = e / w; n = np.cross(e, P[2] - P[0]); n /= np.linalg.norm(n); va = np.cross(n, ua)
        ms = MAT.get(mat, {}).get("size", 1.0); ms = ms if isinstance(ms, list) else [ms, ms]
        s.f.append((P, [(p @ ua / ms[0], p @ va / ms[1]) for p in P], mat, col, w, abs((P[2] - P[0]) @ va), s.dens))
    def box(s, lo, hi, mat, skip="", bev=0.0, col=(1, 1, 1), mats=None, dens=None):
        x0, y0, z0 = lo; x1, y1, z1 = hi; m = lambda k: (mats or {}).get(k, mat); b = min(bev, (x1 - x0) * .4, (y1 - y0) * .4, (z1 - z0) * .4); q = lambda *a: s.quad(*a, col=col, dens=dens)
        if "px" not in skip: q((x1, y0 + b, z1 - b), (x1, y0 + b, z0 + b), (x1, y1 - b, z0 + b), (x1, y1 - b, z1 - b), m("px"))
        if "nx" not in skip: q((x0, y0 + b, z0 + b), (x0, y0 + b, z1 - b), (x0, y1 - b, z1 - b), (x0, y1 - b, z0 + b), m("nx"))
        if "pz" not in skip: q((x0 + b, y0 + b, z1), (x1 - b, y0 + b, z1), (x1 - b, y1 - b, z1), (x0 + b, y1 - b, z1), m("pz"))
        if "nz" not in skip: q((x1 - b, y0 + b, z0), (x0 + b, y0 + b, z0), (x0 + b, y1 - b, z0), (x1 - b, y1 - b, z0), m("nz"))
        if "py" not in skip: q((x0 + b, y1, z1 - b), (x1 - b, y1, z1 - b), (x1 - b, y1, z0 + b), (x0 + b, y1, z0 + b), m("py"))
        if "ny" not in skip: q((x0 + b, y0, z0 + b), (x1 - b, y0, z0 + b), (x1 - b, y0, z1 - b), (x0 + b, y0, z1 - b), m("ny"))
        if b > 0:
            for sx, X, Xi in ((1, x1, x1 - b), (-1, x0, x0 + b)):
                for sz, Z, Zi in ((1, z1, z1 - b), (-1, z0, z0 + b)):   # senkrechte Kanten
                    a, c = ((Xi, Z), (X, Zi)) if sx * sz > 0 else ((X, Zi), (Xi, Z)); q((a[0], y0 + b, a[1]), (c[0], y0 + b, c[1]), (c[0], y1 - b, c[1]), (a[0], y1 - b, a[1]), mat)
                for sy, Y, Yi in ((1, y1, y1 - b), (-1, y0, y0 + b)):   # Kanten entlang z
                    p = [(Xi, Y), (X, Yi)]; p = p if sx * sy > 0 else p[::-1]; q((p[1][0], p[1][1], z1 - b), (p[1][0], p[1][1], z0 + b), (p[0][0], p[0][1], z0 + b), (p[0][0], p[0][1], z1 - b), mat)
            for sz, Z, Zi in ((1, z1, z1 - b), (-1, z0, z0 + b)):
                for sy, Y, Yi in ((1, y1, y1 - b), (-1, y0, y0 + b)):   # Kanten entlang x
                    p = [(Yi, Z), (Y, Zi)]; p = p if sz * sy > 0 else p[::-1]; q((x0 + b, *p[0]), (x1 - b, *p[0]), (x1 - b, *p[1]), (x0 + b, *p[1]), mat)
    def cyl(s, base, r, h, n, mat, rt=None, caps=True, axis="y"):
        rt = r if rt is None else rt; ax = {"y": (V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)), "x": (V(0, 0, 1), V(1, 0, 0), V(0, 1, 0)), "z": (V(0, 1, 0), V(0, 0, 1), V(1, 0, 0))}[axis]; b = V(*base)
        c = [ax[0] * math.cos(i * math.tau / n) + ax[2] * math.sin(i * math.tau / n) for i in range(n + 1)]
        for i in range(n):
            s.quad(b + c[i + 1] * r, b + c[i] * r, b + c[i] * rt + ax[1] * h, b + c[i + 1] * rt + ax[1] * h, mat)
            if caps: s.tri(b + ax[1] * h, b + ax[1] * h + c[i + 1] * rt, b + ax[1] * h + c[i] * rt, mat)
    def beam(s, a, b, t, mat, t2=None):
        a, b = V(*a), V(*b); d = b - a; L = np.linalg.norm(d); y = d / L; x = np.cross(y, V(0, 0, -1) if abs(y[2]) < .9 else V(1, 0, 0)); x /= np.linalg.norm(x); z = np.cross(x, y); k = s.xf.copy()
        m = np.eye(4); m[:3, 0] = x; m[:3, 1] = y; m[:3, 2] = z; m[:3, 3] = a; s.xf = k @ m; t2 = t2 or t; s.box((-t, 0, -t2), (t, L, t2), mat); s.xf = k

EMIT = {}          # Material -> (Farbe, Staerke) fuers Backen
_bm = {}
BAKEV = []          # Schalter: 1 = beim Backen zaehlt die Karte selbst als undurchsichtig (sonst bekommen durchsichtige Ecken kein Licht)
def card_alpha(nt, src, dst):
    N = nt.nodes; L = nt.links; lp = N.new("ShaderNodeLightPath"); v = N.new("ShaderNodeValue"); v.outputs[0].default_value = 0; BAKEV.append(v)
    a = N.new("ShaderNodeMath"); a.operation = "ADD"; L.new(lp.outputs["Is Shadow Ray"], a.inputs[0]); L.new(lp.outputs["Is Diffuse Ray"], a.inputs[1])
    s = N.new("ShaderNodeMath"); s.operation = "SUBTRACT"; s.use_clamp = True; L.new(v.outputs[0], s.inputs[0]); L.new(a.outputs[0], s.inputs[1])
    m = N.new("ShaderNodeMath"); m.operation = "MAXIMUM"; L.new(src, m.inputs[0]); L.new(s.outputs[0], m.inputs[1]); L.new(m.outputs[0], dst)
def bake_mode(on):
    for v in BAKEV: v.outputs[0].default_value = 1 if on else 0
def soften_cards(me, a):
    """Karten: Ecken im Boden/Stamm nicht schwarz lassen, Licht je Karte angleichen"""
    ids = {i for i, m in enumerate(me.materials) if m and m.name.startswith("c:")}
    if not ids: return a
    n = len(me.polygons); mi = np.empty(n, np.int32); me.polygons.foreach_get("material_index", mi); tot = np.empty(n, np.int32); me.polygons.foreach_get("loop_total", tot); st = np.empty(n, np.int32); me.polygons.foreach_get("loop_start", st); vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", vi)
    f = np.nonzero(np.isin(mi, list(ids)) & (tot == 4))[0]
    if not len(f): return a
    q = vi[st[f][:, None] + np.arange(4)]; c = a[q]; s = np.sort(c, axis=1); top = s[:, 2:].mean(1, keepdims=True); a[q] = np.maximum(c * .45 + top * .55, top * .6); return a
def bmat(key, img=None):
    k = key + ("|" + img.name if img else "")
    if k in _bm: return _bm[k]
    m = bpy.data.materials.new(key); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; c = avg_color(key); b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = .9; b.inputs["Specular IOR Level"].default_value = 0
    if key in EMIT: b.inputs["Emission Color"].default_value = (*EMIT[key][0], 1); b.inputs["Emission Strength"].default_value = EMIT[key][1]
    if key.startswith("c:"):
        im = next((q + key[2:] + ".png" for q in (R + "assets/real/tex/", R + "assets/textures/") if os.path.exists(q + key[2:] + ".png")), None)
        if im: t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(im, check_existing=True); uvn = nt.nodes.new("ShaderNodeUVMap"); uvn.uv_map = "UVMap"; nt.links.new(uvn.outputs[0], t.inputs[0]); card_alpha(nt, t.outputs[1], b.inputs["Alpha"])
    if img: t = nt.nodes.new("ShaderNodeTexImage"); t.image = img; nt.nodes.active = t; t.select = True
    _bm[k] = m; return m

def pack(rects, size, pad=2):
    """Regal-Packer; rects: (w,h) in Texeln; gibt Positionen oder None"""
    o = sorted(range(len(rects)), key=lambda i: -rects[i][1]); pos = [None] * len(rects); x = y = pad; row = 0
    for i in o:
        w, h = rects[i]
        if x + w + pad > size: x = pad; y += row + pad; row = 0
        if y + h + pad > size or w + 2 * pad > size: return None
        pos[i] = (x, y); x += w + pad; row = max(row, h)
    return pos

def build_arch(geo, name, size, dens):
    """Geo -> Mesh mit UVMap (Kachel) + LM (Lichtkarte). dens = Texel je Meter, wird bei Platzmangel gesenkt."""
    F = geo.f; img = bpy.data.images.new("lm_" + name, size, size, alpha=False, float_buffer=True)
    while True:
        rects = []; rot = []
        for f in F:
            d = dens * f[6]; w, h = max(2, math.ceil(f[4] * d) + 1), max(2, math.ceil(f[5] * d) + 1); r = h > w; rot.append(r); rects.append((h, w) if r else (w, h))
        pos = pack(rects, size)
        if pos: break
        dens *= .96
    print("LM", name, size, "dichte", round(dens, 1), "flaechen", len(F))
    me = bpy.data.meshes.new(name); vs = []; fs = []; uv1 = []; uv2 = []; cols = []; mats = []; mi = []
    for f, p, (rw, rh), r in zip(F, pos, rects, rot):
        P, uv, mat, col = f[:4]; n = len(P); i0 = len(vs); vs += [B(q) for q in P]; fs.append(tuple(range(i0, i0 + n))); uv1 += uv
        if n == 4: loc = [(0, 0), (1, 0), (1, 1), (0, 1)]
        else:
            e = P[1] - P[0]; e = e / np.linalg.norm(e); t = (P[2] - P[0]) @ e / f[4]; lo = min(0, t); hi = max(1, t); loc = [((0 - lo) / (hi - lo), 0), ((1 - lo) / (hi - lo), 0), ((t - lo) / (hi - lo), 1)]
        for u, v in loc:
            if r: u, v = 1 - v, u
            uv2.append(((p[0] + .5 + u * (rw - 1)) / size, (p[1] + .5 + v * (rh - 1)) / size))
        cols += [(*col, 1)] * n
        if mat not in mats: mats.append(mat)
        mi.append(mats.index(mat))
    me.from_pydata(vs, [], fs); 
    a = me.uv_layers.new(name="UVMap"); a.data.foreach_set("uv", np.array(uv1, np.float32).ravel()); a = me.uv_layers.new(name="LM"); a.data.foreach_set("uv", np.array(uv2, np.float32).ravel())
    c = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); c.data.foreach_set("color", np.array(cols, np.float32).ravel())
    for m in mats: me.materials.append(bmat(m, img))
    me.polygons.foreach_set("material_index", mi); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob); return ob, img

# --- Poly-Haven-Modelle ---------------------------------------------------------
_lib = {}
def model(name, tris=None, parts=None):
    """laedt ein Modell einmal, vereint es, vereinfacht auf tris Dreiecke; Materialnamen 'ph:<modell>:<material>'"""
    k = (name, tris, tuple(parts or ()))
    if k in _lib: return _lib[k]
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=DL + "mod/%s/%s_1k.gltf" % (name, name)); new = [o for o in bpy.data.objects if o not in old]
    ms = [o for o in new if o.type == "MESH" and (not parts or any((o.name.split(".")[0] == p[1:]) if p[0] == "=" else (p in o.name) for p in parts))]
    bm = bmesh.new(); mats = []
    for o in ms:
        me = o.data.copy(); me.transform(o.matrix_world); mp = []
        for m in o.data.materials:
            n = "ph:%s:%s" % (name, m.name.split(".")[0] if m else "x")
            if n not in mats: mats.append(n)
            mp.append(mats.index(n))
        idx = np.zeros(len(me.polygons), np.int32); me.polygons.foreach_get("material_index", idx); idx = np.array(mp or [0])[np.clip(idx, 0, max(0, len(mp) - 1))]; me.polygons.foreach_set("material_index", idx.astype(np.int32))
        while len(me.uv_layers) > 1: me.uv_layers.remove(me.uv_layers[-1])
        if me.uv_layers: me.uv_layers[0].name = "UVMap"
        bm.from_mesh(me)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for n in mats:
        src = next((m for o in ms for m in o.data.materials if m and "ph:%s:%s" % (name, m.name.split(".")[0]) == n), None); mm = bpy.data.materials.get(n)
        if not mm:
            mm = bpy.data.materials.new(n); mm.use_nodes = True; b = mm.node_tree.nodes["Principled BSDF"]; b.inputs["Specular IOR Level"].default_value = 0; b.inputs["Roughness"].default_value = 1; c = (.3, .3, .3, 1)
            if src:
                im = next((x.image for x in src.node_tree.nodes if x.type == "TEX_IMAGE" and x.image and "diff" in x.image.name.lower()), None)
                if im: q = im.copy(); q.scale(8, 8); a = np.array(q.pixels[:]).reshape(-1, 4)[:, :3]; c = (*((a ** 2.2).mean(0)), 1); bpy.data.images.remove(q)
            b.inputs["Base Color"].default_value = c
        me.materials.append(mm)
    for o in new: bpy.data.objects.remove(o)
    if tris:
        n = sum(len(p.vertices) - 2 for p in me.polygons)
        if n > tris:
            o = bpy.data.objects.new("t", me); bpy.context.collection.objects.link(o); d = o.modifiers.new("d", "DECIMATE"); d.ratio = tris / n; dg = bpy.context.evaluated_depsgraph_get(); me2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o); me = me2
    co = np.array([v.co for v in me.vertices]); me["lo"] = co.min(0).tolist(); me["hi"] = co.max(0).tolist(); _lib[k] = me; return me

PROPS = []
def put(name, pos, yaw=0, scale=1.0, tris=None, parts=None, ground=True, rot=None, center=True):
    """Modell hinstellen: pos in Godot-Achsen, yaw wie rotation_degrees.y; Unterkante auf pos.y"""
    me = model(name, tris, parts); lo, hi = me["lo"], me["hi"]; s = scale if hasattr(scale, "__len__") else (scale,) * 3; cx, cy = ((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2) if center else (0, 0)
    M = Matrix.Translation(B(pos)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((s[0], s[2], s[1], 1)) @ Matrix.Translation((-cx, -cy, -lo[2] if ground else 0))
    o = bpy.data.objects.new(name, me); o.matrix_world = M; bpy.context.collection.objects.link(o); PROPS.append(o); return o

def mesh_prop(name, verts, faces, uvs, mat, smooth=True):
    me = bpy.data.meshes.new(name); me.from_pydata([B(v) for v in verts], [], faces); u = me.uv_layers.new(name="UVMap"); k = 0
    for p in me.polygons:
        p.use_smooth = smooth
        for i in p.vertices: u.data[k].uv = uvs[i]; k += 1
    me.materials.append(bmat(mat)); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); PROPS.append(o); return o

def join_props(name):
    """alle PROPS zu einem Mesh (Instanzen aufgeloest)"""
    if not PROPS: return None
    bm = bmesh.new(); mats = []; cnt = {}
    for o in PROPS:
        cnt[o.name.split('.')[0]] = cnt.get(o.name.split('.')[0], 0) + len(o.data.vertices)
        me = o.data.copy(); me.transform(o.matrix_world)
        if o.matrix_world.determinant() < 0: me.flip_normals()
        mp = []
        for m in o.data.materials:
            if m not in mats: mats.append(m)
            mp.append(mats.index(m))
        idx = np.zeros(len(me.polygons), np.int32); me.polygons.foreach_get("material_index", idx); me.polygons.foreach_set("material_index", np.array(mp or [0])[np.clip(idx, 0, max(0, len(mp) - 1))].astype(np.int32)); bm.from_mesh(me); bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    for o in PROPS: bpy.data.objects.remove(o)
    PROPS.clear(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); print("props", name, len(me.vertices), "Ecken", {k: v for k, v in sorted(cnt.items(), key=lambda q: -q[1])[:7]}); return o

# --- Licht ------------------------------------------------------------------------
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.view_settings.view_transform = "Standard"; sc.cycles.use_denoising = True
    _bm.clear(); _lib.clear(); PROPS.clear(); LIVE.clear()
def sky(hdr=None, strength=1.0, color=None, rot=0):
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True; nt = w.node_tree; bg = nt.nodes["Background"]; bg.inputs[1].default_value = strength
    if color: bg.inputs[0].default_value = (*color, 1)
    if hdr:
        e = nt.nodes.new("ShaderNodeTexEnvironment"); e.image = bpy.data.images.load(DL + "hdr/" + hdr + ".hdr"); m = nt.nodes.new("ShaderNodeMapping"); t = nt.nodes.new("ShaderNodeTexCoord"); m.inputs["Rotation"].default_value[2] = math.radians(rot); nt.links.new(t.outputs["Generated"], m.inputs[0]); nt.links.new(m.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], bg.inputs[0])
def light(kind, pos, power, color=(1, 1, 1), size=.1, aim=None, size_y=None):
    l = bpy.data.lights.new("l", kind); l.energy = power; l.color = color
    if kind == "SUN": l.angle = size
    elif kind == "AREA": l.size = size; l.shape = "RECTANGLE"; l.size_y = size_y or size
    else: l.shadow_soft_size = size
    o = bpy.data.objects.new("l", l); o.location = B(pos)
    if aim is not None: o.rotation_euler = (B(aim) - B(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(o); return o

def denoise(px):
    """OIDN ueber den Compositor; px: HxWx3"""
    sc = bpy.data.scenes.new("dn"); h, w = px.shape[:2]; im = bpy.data.images.new("dnin", w, h, float_buffer=True, alpha=False); im.pixels.foreach_set(np.concatenate([px, np.ones((h, w, 1), np.float32)], 2).astype(np.float32).ravel())
    p = WORK + "lm/_dn_in.exr"; im.filepath_raw = p; im.file_format = "OPEN_EXR"; im.save(); bpy.data.images.remove(im); im = bpy.data.images.load(p)
    sc.render.resolution_x = w; sc.render.resolution_y = h; sc.render.resolution_percentage = 100; cam = bpy.data.objects.new("dc", bpy.data.cameras.new("dc")); sc.collection.objects.link(cam); sc.camera = cam
    g = bpy.data.node_groups.new("dn", "CompositorNodeTree"); g.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor"); sc.compositing_node_group = g
    a = g.nodes.new("CompositorNodeImage"); a.image = im; d = g.nodes.new("CompositorNodeDenoise"); o = g.nodes.new("NodeGroupOutput"); g.links.new(a.outputs[0], d.inputs[0]); g.links.new(d.outputs[0], o.inputs[0])
    sc.render.use_compositing = True; sc.render.engine = "CYCLES"; sc.cycles.samples = 1; sc.view_settings.view_transform = "Raw"; sc.render.image_settings.file_format = "OPEN_EXR"; sc.render.image_settings.color_depth = "32"; q = WORK + "lm/_dn_out.exr"; sc.render.filepath = q
    bpy.ops.render.render(write_still=True, scene=sc.name); r = bpy.data.images.load(q); r.colorspace_settings.name = "Non-Color"; out = np.empty(w * h * r.channels, np.float32); r.pixels.foreach_get(out); out = out.reshape(h, w, -1)[..., :3].copy(); bpy.data.images.remove(r); bpy.data.images.remove(im); bpy.data.scenes.remove(sc); return out

def bake(arch, img, props, name, samples=256, rng=4.0):
    sc = bpy.context.scene; sc.cycles.samples = samples; sc.cycles.max_bounces = 8; sc.cycles.diffuse_bounces = 6; sc.cycles.sample_clamp_indirect = 8; b = sc.render.bake; b.use_pass_direct = True; b.use_pass_indirect = True; b.use_pass_color = False; b.margin = 3
    def go(o, target):
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        if target == "IMAGE_TEXTURES": o.data.uv_layers.active = o.data.uv_layers["LM"]
        bake_mode(target != "IMAGE_TEXTURES"); bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target=target, margin=3); bake_mode(False)
    if arch:
        go(arch, "IMAGE_TEXTURES"); s = img.size[0]; px = np.empty(s * s * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(s, s, 4)[..., :3]; np.save(WORK + "lm/%s.npy" % name, px); px = denoise(px)
        e = np.sqrt(np.clip(px / rng, 0, 1)); e = np.concatenate([e, np.ones((s, s, 1))], 2).astype(np.float32); o = bpy.data.images.new("o", s, s, alpha=False); o.colorspace_settings.name = "Non-Color"; o.pixels.foreach_set(e.ravel()); o.filepath_raw = OUT + "lm_%s.png" % name; o.file_format = "PNG"; o.save(); print("lichtkarte", name, "mittel", px.mean(), "max", np.percentile(px, 99.5))
    if props:
        me = props.data
        for c in list(me.color_attributes): me.color_attributes.remove(c)
        c = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); me.color_attributes.active_color = c; go(props, "VERTEX_COLORS"); a = np.empty(len(me.vertices) * 4, np.float32); c.data.foreach_get("color", a); a = a.reshape(-1, 4); a[:, :3] = soften_cards(me, a[:, :3].copy()); a[:, :3] = np.sqrt(np.clip(a[:, :3] / rng, 0, 1)); a[:, 3] = 1; c.data.foreach_set("color", a.ravel())

LIVE = []      # [(Name, Lampenobjekte, Spitzenwert)] hoechstens drei je Zone: schaltbare Lampen, eigener Lichtkanal
def bake_live(arch, props, name, size, samples):
    """je Lampe ein Kanal: Architektur -> lx_<zone>.png (RGB), Modelle -> UV2.xy + Farb-Alpha"""
    if not LIVE: return []
    sc = bpy.context.scene; sc.cycles.samples = samples; w = sc.world.node_tree.nodes["Background"]; ws = w.inputs[1].default_value; w.inputs[1].default_value = 0; em = []
    for m in bpy.data.materials:
        b = m.node_tree.nodes.get("Principled BSDF") if m.node_tree else None
        if b and b.inputs["Emission Strength"].default_value > 0: em.append((b, b.inputs["Emission Strength"].default_value)); b.inputs["Emission Strength"].default_value = 0
    lights = [o for o in bpy.data.objects if o.type == "LIGHT"]; vis = {o.name: o.hide_render for o in lights}; A = np.zeros((size, size, 3), np.float32); n = len(props.data.vertices) if props else 0; P = np.zeros((n, 3), np.float32)
    img = next(iter({x.image for m in arch.data.materials for x in m.node_tree.nodes if x.type == "TEX_IMAGE"}))
    def go(o, target):
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        if target == "IMAGE_TEXTURES": o.data.uv_layers.active = o.data.uv_layers["LM"]
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target=target, margin=3)
    for i, (ln, obs, peak) in enumerate(LIVE):
        for o in lights: o.hide_render = o not in obs
        go(arch, "IMAGE_TEXTURES"); px = np.empty(size * size * 4, np.float32); img.pixels.foreach_get(px); l = denoise(px.reshape(size, size, 4)[..., :3]).mean(2); nz = l[l > 1e-5]; k = np.percentile(nz, 99.3) if len(nz) else 1; A[..., i] = np.sqrt(np.clip(l / k, 0, 1))
        if n:
            me = props.data; c = me.color_attributes.new("tmp", "FLOAT_COLOR", "POINT"); me.color_attributes.active_color = c; go(props, "VERTEX_COLORS"); a = np.empty(n * 4, np.float32); c.data.foreach_get("color", a); P[:, i] = np.sqrt(np.clip(a.reshape(-1, 4)[:, :3].mean(1) / k, 0, 1)); me.color_attributes.remove(me.color_attributes["tmp"])
        print("lampe", ln, "k", round(float(k), 4))
    o = bpy.data.images.new("o", size, size, alpha=False); o.colorspace_settings.name = "Non-Color"; o.pixels.foreach_set(np.concatenate([A, np.ones((size, size, 1), np.float32)], 2).ravel()); o.filepath_raw = OUT + "lx_%s.png" % name; o.file_format = "PNG"; o.save()
    if n:
        me = props.data; c = me.color_attributes["Col"]; me.color_attributes.active_color = c; a = np.empty(n * 4, np.float32); c.data.foreach_get("color", a); a = a.reshape(-1, 4); a[:, 3] = P[:, 2]; c.data.foreach_set("color", a.ravel())
        u = me.uv_layers.new(name="LX"); idx = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", idx); u.data.foreach_set("uv", np.stack([P[idx, 0], 1 - P[idx, 1]], 1).ravel())      # glTF spiegelt v
    for o in lights: o.hide_render = vis[o.name]
    w.inputs[1].default_value = ws
    for b, v in em: b.inputs["Emission Strength"].default_value = v
    return [[ln, peak] for ln, _, peak in LIVE]

def split_mats(objs):
    """Modellpakete nach Material trennen (Eckfarben gehen im glTF-Export sonst ab dem zweiten Material verloren)"""
    out = []
    for o in objs:
        if not o or len(o.data.materials) < 2 or "Col" not in o.data.color_attributes: out.append(o); continue
        n = o.name; before = set(bpy.data.objects); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.separate(type="MATERIAL"); bpy.ops.object.mode_set(mode="OBJECT")
        for i, q in enumerate([o] + [q for q in bpy.data.objects if q not in before]):
            used = {p.material_index for p in q.data.polygons}; mt = q.data.materials[min(used)] if used else None; q.data.materials.clear(); q.data.materials.append(mt) if mt else None; q.name = "%s__%d" % (n, i); q.data.name = q.name; q.data.color_attributes.active_color = q.data.color_attributes["Col"]; q.data.color_attributes.render_color_index = q.data.color_attributes.active_color_index; out.append(q)
    return out
def export(objs, name):
    objs = split_mats(objs)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        if o: o.select_set(True)
    for m in bpy.data.materials:       # keine Bilder ins GLB
        if m.use_nodes:
            for n in [n for n in m.node_tree.nodes if n.type == "TEX_IMAGE"]: m.node_tree.nodes.remove(n)
    bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", use_selection=True, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_tangents=False, export_animations=False, export_apply=False)
    print("GLB", name, os.path.getsize(OUT + name + ".glb") // 1024, "KB")

def shot(path, pos, aim, fov=80, w=960, h=540, samples=48, exposure=0):
    sc = bpy.context.scene; c = bpy.data.cameras.new("c"); c.angle = math.radians(fov); c.clip_start = .05; o = bpy.data.objects.new("c", c); o.location = B(pos); o.rotation_euler = (B(aim) - B(pos)).to_track_quat("-Z", "Y").to_euler(); bpy.context.collection.objects.link(o); sc.camera = o; sc.render.resolution_x = w; sc.render.resolution_y = h; sc.cycles.samples = samples; sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = exposure; sc.render.filepath = path; bpy.ops.render.render(write_still=True); sc.view_settings.view_transform = "Standard"; bpy.data.objects.remove(o)

# --- Messpunkte fuer bewegliche Figuren: winzige Oktaeder, je Ecke eine Richtung -----------------
def probe_mesh(lo, nx, nz, step, y):
    vs = []; fs = []; r = .02
    for j in range(nz):
        for i in range(nx):
            c = V(lo[0] + i * step, y, lo[1] + j * step); k = len(vs)
            for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)): vs.append(B(c + V(*d) * r))
            for a, b, e in ((0, 2, 4), (4, 2, 1), (1, 2, 5), (5, 2, 0), (4, 3, 0), (1, 3, 4), (5, 3, 1), (0, 3, 5)): fs.append((k + a, k + e, k + b))
    me = bpy.data.meshes.new("probes"); me.from_pydata(vs, [], fs); me.update(); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    # Flaechen nach aussen drehen
    bm = bmesh.new(); bm.from_mesh(me)
    for f in bm.faces:
        k = f.verts[0].index // 6; c = sum((v.co for v in (bm.verts[:] if False else f.verts)), Vector()) / 3
        ce = B(V(lo[0] + (k % nx) * step, y, lo[1] + (k // nx) * step))
        if f.normal.dot(c - ce) < 0: f.normal_flip()
    bm.to_mesh(me); bm.free(); me.materials.append(bmat("white")); o = bpy.data.objects.new("probes", me); bpy.context.collection.objects.link(o); return o
def bake_probes(o, lo, nx, nz, step, y, samples):
    bpy.context.scene.cycles.samples = samples; me = o.data; c = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); me.color_attributes.active_color = c
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS")
    a = np.empty(len(me.vertices) * 4, np.float32); c.data.foreach_get("color", a); a = a.reshape(nz * nx, 6, 4)[..., :3].copy()
    dead = a.mean((1, 2)) < 2e-4; a[dead] = -1; print("messpunkte", nx * nz, "tot", int(dead.sum()), "mittel", a[~dead].mean((0, 1)) if (~dead).any() else None)
    if dead.any() and (~dead).any():
        ij = np.array([(i % nx, i // nx) for i in range(nx * nz)]); al = np.nonzero(~dead)[0]
        for i in np.nonzero(dead)[0]: a[i] = a[al[np.argmin(((ij[al] - ij[i]) ** 2).sum(1))]] * .6
    bpy.data.objects.remove(o); return {"o": [lo[0], y, lo[1]], "n": [nx, nz], "step": step, "data": [round(float(v), 4) for v in a.ravel()]}
_avg["board_dyn"] = np.array([.02, .03, .025])
