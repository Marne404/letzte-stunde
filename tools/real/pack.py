# Baut die nachladbaren Pakete der realistischen Fassung fuer den Browser:
#   docs/real_g*.pck.gz   Netze, Licht-Daten (alle Geraete)
#   docs/real_d*.pck.gz   Texturen fuer Desktop-Grafikkarten (S3TC)
#   docs/real_m*.pck.gz   Texturen fuer Tablets/Handys (ETC2), halbe Groesse
#   docs/real.json        Verzeichnis mit Groessen und Fassung
# Aufruf: tools/.venv/bin/python tools/real/pack.py [d] [m]
import os, sys, re, glob, json, gzip, shutil, subprocess, hashlib
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + "/../..") + "/"; A = "assets/real/"; W = R + "dl/real/pack/"; OUT = R + "docs/"; PART = 44e6
which = sys.argv[1:] or ["d", "m"]
used = {l.strip() for l in open(R + "tools/real/ph_used.txt")} if os.path.exists(R + "tools/real/ph_used.txt") else None
def limit(rel, v):
    d, n = rel.split("/")[2], os.path.basename(rel); q = 1 if v == "d" else 2; e = n.rsplit(".", 1)[0]
    if d == "ph": z = {"d": 1024, "n": 512, "a": 256}.get(e[-1]) or (512 if "_diff" in e or "alpha" in e or "_col" in e else 256); return z // q
    if d == "people": return ({"d": 1024, "n": 512, "a": 256}.get(e[-1], 512)) // q
    if d == "zones": return (1024 if n.startswith("lx_") or "mem_" in n or "void" in n else 2048) // q
    if d == "tex": return 1024 // q
    if d == "sky": return 4096 // q
    return 1024
def project(v):
    P = W + v + "/"; os.makedirs(P, exist_ok=True); s3 = v == "d"
    open(P + "project.godot", "w").write('config_version=5\n[application]\nconfig/name="pack"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\ntextures/vram_compression/import_s3tc_bptc=%s\ntextures/vram_compression/import_etc2_astc=%s\n' % (str(s3).lower(), str(not s3).lower())); keep = set()
    def one(f):
        rel = f[len(R):]; o = P + rel; os.makedirs(os.path.dirname(o), exist_ok=True); st = os.stat(f); tag = o + ".tag"; k = "%d %d %d w2" % (st.st_mtime, st.st_size, limit(rel, v))
        if not (os.path.exists(tag) and open(tag).read() == k and os.path.exists(o)):
            im = Image.open(f); z = limit(rel, v); m = max(im.size)
            if m > z: im = im.resize((max(4, round(im.size[0] * z / m / 4) * 4), max(4, round(im.size[1] * z / m / 4) * 4)), Image.LANCZOS)
            im.save(o, **({"quality": 95} if o.endswith("jpg") else {})); s = open(f + ".import").read(); s = s[s.index("[params]"):]; d_ = rel.split("/")[2]
            if d_ in ("tex", "zones", "sky"): s = re.sub(r"compress/mode=\d", "compress/mode=1", s); s = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=" + {"zones": "0.95", "sky": "0.9"}.get(d_, "0.85"), s)
            open(o + ".import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n' % rel + s); open(tag, "w").write(k)
        return rel
    fs = [f for f in glob.glob(R + A + "**/*", recursive=True) if f.endswith((".png", ".jpg"))]
    if used is not None: fs = [f for f in fs if "/ph/" not in f or os.path.basename(f) in used]
    with ThreadPoolExecutor(4) as ex: rel = list(ex.map(one, fs))
    for f in glob.glob(P + A + "**/*", recursive=True):       # Verwaistes im Arbeitsordner entfernen
        if os.path.isfile(f) and f[len(P):].removesuffix(".tag").removesuffix(".import") not in rel: os.remove(f)
    for _ in range(2): subprocess.run(["timeout", "900", "godot", "--headless", "--path", P, "--import"], capture_output=True)
    return P, rel
def entries(P, rel):
    """(Pfad im Paket, Bytes) fuer eine importierte Datei"""
    s = open(P + rel + ".import").read(); dst = re.findall(r'^path(?:\.\w+)?="res://([^"]+)"', s, re.M); imp = re.search(r'importer="([^"]+)"', s)[1]; typ = re.search(r'type="([^"]+)"', s)[1]
    if not dst or not os.path.exists(P + dst[0]): raise SystemExit("nicht importiert: " + rel)
    return [(rel + ".import", ('[remap]\n\nimporter="%s"\ntype="%s"\npath="res://%s"\n' % (imp, typ, dst[0])).encode()), (dst[0], open(P + dst[0], "rb").read())]
def pack(items, stem):
    for f in glob.glob(OUT + stem + "[0-9]*.pck.gz"): os.remove(f)
    parts = [[]]; n = 0
    for e in items:
        k = sum(len(b) for _, b in e)
        if n and n + k > PART: parts.append([]); n = 0
        parts[-1] += e; n += k
    out = []
    for i, p in enumerate(parts):
        t = W + "teil/"; shutil.rmtree(t, ignore_errors=True); os.makedirs(t); lst = []
        for q, (path, b) in enumerate(p): open(t + str(q), "wb").write(b); lst.append(["res://" + path, t + str(q)])
        json.dump(lst, open(t + "liste.json", "w")); open(t + "pack.gd", "w").write('extends SceneTree\nfunc _init():\n\tvar p := PCKPacker.new()\n\tp.pck_start("%sx.pck")\n\tfor e in JSON.parse_string(FileAccess.get_file_as_string("%sliste.json")):\n\t\tp.add_file(e[0], e[1])\n\tp.flush()\n\tquit()\n' % (t, t)); r = subprocess.run(["godot", "--headless", "--path", t, "--script", t + "pack.gd"], capture_output=True, text=True)
        if not os.path.exists(t + "x.pck"): raise SystemExit(r.stdout + r.stderr)
        name = "%s%d.pck.gz" % (stem, i + 1); raw = open(t + "x.pck", "rb").read(); z = gzip.compress(raw, 7, mtime=0); open(OUT + name, "wb").write(z); out.append([name, len(z)]); print(name, len(raw) >> 10, "->", len(z) >> 10, "KB", len(p), "Dateien", flush=True)
    return out
idx = json.load(open(OUT + "real.json")) if os.path.exists(OUT + "real.json") else {}
geo = [[(f[len(R):], open(f, "rb").read())] for f in sorted(glob.glob(R + A + "**/*.json", recursive=True))] + [entries(R, f[len(R):]) for f in sorted(glob.glob(R + A + "**/*.glb", recursive=True))]
idx["g"] = pack(geo, "real_g")
for v in which: P, rel = project(v); idx[v] = pack([entries(P, r) for r in sorted(rel)], "real_" + v)
idx["v"] = hashlib.sha1("".join(hashlib.sha1(open(OUT + n, "rb").read()).hexdigest() for k in ("g", "d", "m") for n, _ in idx.get(k, [])).encode()).hexdigest()[:10]
json.dump(idx, open(OUT + "real.json", "w")); print({k: round(sum(s for _, s in idx[k]) / 1e6, 1) for k in ("g", "d", "m") if k in idx}, "MB, Fassung", idx["v"])
