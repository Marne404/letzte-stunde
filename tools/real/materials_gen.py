# Materialkatalog der realistischen Fassung. "avg" = gewuenschte mittlere Farbe (sRGB 0-255), daraus wird die Toenung berechnet.
# Schreibt tools/real/materials.json (Blender) und assets/real/materials.json (Godot) und legt die Texturen passend ab.
import json, os, sys
from PIL import Image
R = os.path.dirname(os.path.abspath(__file__)) + "/../../"; T = R + "dl/real/tex/"; O = R + "assets/real/ph/"; os.makedirs(O, exist_ok=True)
# name: (Textur, Kachel m, Farbe, {sat, rough, nor, wet, res})
M = {
"asphalt": ("asphalt_02", 3.0, (88, 87, 87), dict(wet=.6, res=2)), "asphalt_yard": ("worn_asphalt", 3.5, (86, 83, 80), dict(wet=.6, sat=.6, res=2)),
"sidewalk": ("concrete_pavers", 2.0, (112, 108, 102), dict(wet=.3)), "curb": ("concrete_wall_008", 1.5, (118, 115, 108), {}), "concrete": ("concrete_wall_008", 2.5, (124, 120, 112), {}),
"grass": ("withered_grass", 2.6, (110, 101, 74), dict(res=2, patchy=[.74, .9, .66])), "leaves_ground": ("forest_leaves_02", 2.4, (98, 74, 46), dict(res=2, sat=.85)), "grass_mem": ("leafy_grass", 2.6, (98, 112, 56), dict(res=2, patchy=[.8, .95, .7])),
"dirt": ("playground_sand", 2.0, (148, 126, 92), {}), "gravel": ("gravel_floor", 2.0, (120, 110, 98), {}),
"brick": ("red_brick_03", 2.0, (100, 70, 59), dict(res=2, nor=1.3, grime=.7)), "brick_dark": ("dark_brick_wall", 1.6, (78, 64, 54), {}),
"plaster": ("worn_plaster_wall", 3.0, (144, 136, 121), dict(grime=1)), "plaster_yellow": ("yellow_plaster", 3.0, (148, 129, 90), dict(sat=.9, grime=1)), "plaster_grey": ("grey_plaster_02", 3.0, (120, 119, 116), dict(sat=.7, grime=1)),
"plaster_red": ("damaged_plaster", 3.0, (130, 96, 82), dict(sat=.9, grime=1)), "plaster_green": ("beige_wall_001", 3.0, (108, 115, 96), dict(grime=1)),
"siding": ("weathered_plank_siding", 2.0, (140, 135, 124), dict(sat=.6, res=2, nor=1.5, grime=1)), "siding_blue": ("weathered_plank_siding", 2.0, (82, 94, 104), dict(sat=.45, res=2, nor=1.5, grime=1)),
"roof": ("clay_roof_tiles_02", 2.5, (88, 62, 52), dict(sat=.7)), "roof_dark": ("grey_roof_tiles_02", 2.5, (68, 68, 72), {}),
"wood": ("wood_table_worn", 1.2, (118, 84, 54), dict(sat=.85)), "wood_dark": ("wood_cabinet_worn_long", 1.2, (62, 42, 30), dict(sat=.7)), "wood_floor": ("old_wood_floor", 2.0, (98, 76, 56), dict(res=2)),
"planks": ("weathered_planks", 1.6, (104, 91, 78), {}), "fence": ("weathered_planks", 1.8, (80, 70, 60), dict(grime=.8)),
"lino": ("linoleum_brown", 1.6, (118, 98, 74), dict(rough=.62, sat=.75, res=2)), "lino_hall": ("terrazzo_tiles", 2.0, (126, 118, 102), dict(rough=.55, sat=.6, res=2)), "tiles": ("floor_tiles_06", 1.4, (142, 136, 126), dict(rough=.7)),
"carpet": ("dirty_carpet", .75, (92, 80, 66), dict(nor=.4, sat=.7)), "carpet_red": ("dirty_carpet", .75, (74, 44, 38), dict(sat=.4, nor=.4)),
"wallpaper": ("decrepit_wallpaper", 2.2, (146, 131, 104), {}), "wallpaper2": ("decrepit_wallpaper", 2.2, (108, 114, 94), dict(sat=.8)),
"school_wall": ("painted_plaster_wall", 2.4, (180, 171, 149), dict(res=2, grime=.35)), "school_low": ("painted_plaster_wall", 2.4, (92, 108, 88), dict(rough=.5)),
"ceiling": ("ceiling_interior", 2.4, (180, 173, 158), dict(sat=.6)), "ceiling_house": ("ceiling_interior", 2.6, (158, 150, 134), dict(sat=.7)),
"metal": ("metal_plate", 1.2, (112, 110, 106), dict(sat=.15, rough=.8)), "metal_dark": ("metal_plate", 1.0, (44, 44, 46), dict(sat=.2, rough=.8)), "metal_white": ("concrete_wall_008", 1.2, (168, 162, 146), dict(rough=.5, sat=.7, nor=.25)),
"rust": ("rusty_painted_metal", 1.5, (109, 66, 48), {}), "locker": ("green_metal_rust", 1.5, (84, 104, 104), dict(rough=.75)),
"desk": ("wood_table_worn", 1.2, (150, 116, 78), dict(sat=.8)), "frame": ("white_planks_clean", 1.6, (146, 140, 127), {}), "trim": ("white_planks_clean", 1.6, (128, 121, 106), {}),
"fabric": ("rough_linen", .6, (134, 122, 104), dict(sat=.12)), "blanket": ("rough_linen", .7, (104, 40, 34), dict(sat=.1)), "mattress": ("rough_linen", .7, (176, 166, 148), dict(sat=.1)), "pillow": ("rough_linen", .6, (184, 176, 160), dict(sat=.1)),
"sheet": ("rough_linen", .6, (182, 172, 150), dict(sat=.1)), "curtain": ("velour_velvet", .8, (92, 72, 54), dict(sat=.15)),
"hedge": ("forest_leaves_02", 1.6, (52, 54, 34), dict(sat=.5)), "bark": ("bark_willow", 1.0, (66, 58, 48), dict(sat=.7)), "garage": ("wooden_garage_door", 2.6, (84, 62, 50), dict(grime=.8)),
"black": ("", 1, (22, 22, 23), dict(rough=.7)), "white": ("", 1, (214, 210, 200), dict(rough=.6)), "red": ("", 1, (140, 26, 20), dict(rough=.4)), "glass": ("", 1, (30, 32, 36), dict(rough=.06)),
"lamp_cold": ("", 1, (235, 245, 238), dict(em=(.86, 1, .92, 7))), "lamp_on": ("", 1, (245, 230, 200), dict(em=(1, .82, .55, 7))), "lamp_off": ("", 1, (196, 196, 188), dict(rough=.3)),
"hull": ("painted_plaster_wall", 2.4, (134, 138, 142), dict(sat=.12, rough=.5, nor=.35, grime=.5, spec=.7)), "hull_floor": ("metal_grate_rusty", 1.5, (92, 92, 94), dict(sat=.25)), "chrome": ("", 1, (150, 150, 150), dict(rough=.18, metal=1)),
"door_school": ("concrete_wall_008", 1.6, (92, 108, 112), dict(rough=.45, nor=.2, sat=.5)), "door_steel": ("green_metal_rust", 2.2, (78, 92, 88), dict(rough=.6)), "door_front_w": ("wood_cabinet_worn_long", 1.6, (92, 44, 30), dict(rough=.7)),
"door_dark_w": ("wood_cabinet_worn_long", 1.6, (74, 48, 32), dict(rough=.7)), "door_white_w": ("white_planks_clean", 3.0, (176, 168, 150), dict(rough=.7, nor=.4)), "steel_scuffed": ("metal_plate", 1.5, (118, 118, 116), dict(sat=.1, rough=.6, metal=1)),
"wired": ("", 1, (26, 32, 32), dict(rough=.12)), "pane_dark": ("", 1, (14, 16, 20), dict(rough=.06)), "brass": ("", 1, (150, 116, 58), dict(rough=.3, metal=1)),
"tyre": ("", 1, (28, 28, 28), dict(rough=.85)), "rim": ("metal_plate", .6, (74, 73, 71), dict(sat=.1, rough=.7, metal=.35)), "bumper": ("metal_plate", 1, (98, 98, 100), dict(sat=.1, rough=.5, metal=.7)), "car_glass": ("", 1, (12, 14, 17), dict(rough=.05, spec=1)),
"headlight": ("", 1, (150, 152, 150), dict(rough=.08)), "headlight_on": ("", 1, (250, 240, 210), dict(em=(1, .9, .7, 9))), "taillight": ("", 1, (92, 12, 10), dict(rough=.15)),
"paint_blue": ("grey_plaster_02", 3, (74, 88, 102), dict(spec=.8, sat=.2, rough=.32, nor=.06)), "paint_beige": ("grey_plaster_02", 3, (138, 128, 106), dict(spec=.8, sat=.3, rough=.34, nor=.06)), "paint_red": ("grey_plaster_02", 3, (92, 28, 24), dict(spec=.8, sat=.2, rough=.34, nor=.06)), "paint_black": ("grey_plaster_02", 3, (24, 25, 28), dict(spec=.8, sat=.1, rough=.26, nor=.05)), "paint_white": ("rusty_painted_metal", 2.2, (150, 146, 134), dict(sat=.45, rough=.6, nor=.4)), "paint_green": ("grey_plaster_02", 3, (62, 78, 66), dict(sat=.2, rough=.34, nor=.06)),
"enamel": ("grey_plaster_02", 2, (178, 172, 152), dict(sat=.3, rough=.28, nor=.08)), "tile_white": ("", 1, (182, 178, 164), dict(rough=.18)), "ceramic": ("", 1, (150, 134, 104), dict(rough=.2)), "lampshade": ("rough_linen", .4, (176, 150, 108), dict(sat=.1)),
"coat_dark": ("rough_linen", .5, (38, 40, 46), dict(sat=.1)), "coat_brown": ("rough_linen", .5, (82, 60, 40), dict(sat=.1)),
"sodium": ("", 1, (255, 190, 110), dict(em=(1, .5, .14, 14))), "road_paint": ("concrete_wall_008", 1.2, (138, 134, 122), {}), "asphalt_patch": ("asphalt_02", 2.0, (64, 64, 65), dict(wet=.4)), "shutter": ("weathered_planks", 1.0, (58, 72, 66), dict(sat=.4)),
"metal_slide": ("metal_plate", 1.4, (150, 150, 152), dict(sat=.1, rough=.45, metal=.9)), "paint_yellow": ("grey_plaster_02", 3, (178, 132, 34), dict(sat=.2, rough=.4, nor=.1)), "void_floor": ("asphalt_02", 3.0, (38, 39, 40), dict(wet=1.0, rough=.6)), "brain": ("", 1, (206, 158, 146), dict(rough=.3, spec=.8)), "tank_glass": ("", 1, (30, 50, 48), dict(rough=.05)),
"lamp_globe": ("", 1, (206, 200, 186), dict(rough=.35)), "driveway": ("concrete_floor_worn_001", 3.0, (92, 89, 84), dict(wet=.4)), "rubber": ("", 1, (30, 30, 30), dict(rough=.9)), "grass_far": ("withered_grass", 2.6, (110, 101, 74), dict(patchy=[.74, .9, .66])), "void_grid": ("", 2, (6, 6, 7), dict(rough=.25)),
}
lin = lambda v: v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4
avg = {}
def average(t):
    if t not in avg:
        im = Image.open(T + t + "_diffuse.jpg").convert("RGB").resize((64, 64), Image.BOX); p = list(im.getdata()); avg[t] = [sum(lin(q[i] / 255) for q in p) / len(p) for i in range(3)]
    return avg[t]
out = {}; res = {}
for n, (t, size, col, o) in M.items():
    c = [lin(v / 255) for v in col]; e = {"tex": t, "size": size, "lin": c}
    if t:
        a = average(t); l = sum(x * y for x, y in zip(a, (.2126, .7152, .0722))); s = o.get("sat", 1); a = [l + (x - l) * s for x in a]; e["tint"] = [round(x / max(y, .002), 4) for x, y in zip(c, a)]; res[t] = max(res.get(t, 1), o.get("res", 1))
    else: e["tint"] = [round(x, 4) for x in c]
    for k in ("sat", "rough", "nor", "wet", "metal", "em", "grime", "spec", "patchy"):
        if k in o: e[k] = o[k]
    out[n] = e
json.dump(out, open(R + "tools/real/materials.json", "w"), indent=0)

IMP = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=%d\ncompress/high_quality=false\ncompress/lossy_quality=0.8\ncompress/normal_map=%d\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'
def put(src, dst, px, nor=0, mode=2):
    if os.path.exists(dst): return
    im = Image.open(src); im = im.convert("RGBA" if "A" in im.getbands() and dst.endswith("png") else "RGB")
    if max(im.size) > px: im = im.resize((px * im.width // max(im.size), px * im.height // max(im.size)), Image.LANCZOS)
    im.save(dst, quality=93) if dst.endswith("jpg") else im.save(dst); open(dst + ".import", "w").write(IMP % (mode, 1 if nor else 0))
for t, r in res.items():
    for a, b, n in (("diffuse", "d", 0), ("nor_gl", "n", 1), ("arm", "a", 0)): put(T + "%s_%s.jpg" % (t, a), O + "%s_%s.jpg" % (t, b), 1024 * r if b != "a" else 1024, n)
# Modelle
MD = R + "dl/real/mod/"; props = {}
for m in sorted(os.listdir(MD)):
    f = MD + "%s/%s_1k.gltf" % (m, m)
    if not os.path.exists(f): continue
    g = json.load(open(f)); im = lambda i: g["images"][g["textures"][i]["source"]]["uri"]
    for q in g.get("materials", []):
        p = q.get("pbrMetallicRoughness", {}); e = {"cut": q.get("alphaMode", "OPAQUE") != "OPAQUE", "two": q.get("doubleSided", False)}
        for k, s in (("d", p.get("baseColorTexture")), ("n", q.get("normalTexture")), ("a", p.get("metallicRoughnessTexture"))):
            if s: u = im(s["index"]); e[k] = m + "__" + os.path.basename(u); e["src_" + k] = MD + m + "/" + u
        props["ph:%s:%s" % (m, q["name"].split(".")[0])] = e
json.dump(props, open(R + "dl/real/work/props.json", "w"), indent=0)
used = json.load(open(R + "tools/real/used.json")) if os.path.exists(R + "tools/real/used.json") else []
pd = {}
for k in used:
    if k not in props: print("unbekannt", k); continue
    e = props[k]; q = {"cut": e["cut"], "two": e["two"]}
    for c in "dna":
        if c in e: put(e["src_" + c], O + e[c], 1024, c == "n"); q[c] = e[c]
    pd[k] = q
json.dump({"mats": out, "props": pd}, open(R + "assets/real/materials.json", "w"))
print(len(out), "Materialien,", len(res), "Fotosets,", len(pd), "Modellmaterialien")
