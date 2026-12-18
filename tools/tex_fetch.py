#!/usr/bin/env python3
"""Laedt Poly-Haven-Texturen (CC0) und rechnet sie auf PSX-Format herunter."""
import json, os, sys, urllib.request, concurrent.futures as cf
from PIL import Image, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "dl", "ph")
OUT = os.path.join(ROOT, "assets", "textures")

# name: (polyhaven-id, groesse, farben, ausschnitt 0..1, saettigung, helligkeit)
MAP = {
    "asphalt": ("asphalt_02", 128, 24, 0.5, 0.8, 0.9),
    "asphalt2": ("worn_asphalt", 128, 24, 0.5, 0.8, 0.95),
    "paving": ("concrete_pavers", 128, 24, 0.5, 0.8, 0.95),
    "concrete": ("concrete_floor_02", 128, 24, 0.6, 0.8, 0.95),
    "grass": ("sparse_grass", 128, 28, 0.5, 0.75, 0.75),
    "dirt": ("dirt", 128, 24, 0.5, 0.8, 0.85),
    "gravel": ("gravel_floor", 128, 24, 0.5, 0.8, 0.9),
    "brick": ("red_brick_03", 128, 28, 0.5, 0.85, 0.9),
    "brick2": ("dark_brick_wall", 128, 28, 0.5, 0.85, 0.95),
    "plaster": ("white_rough_plaster", 128, 20, 0.6, 0.8, 0.9),
    "siding": ("weathered_plank_siding", 128, 24, 0.5, 0.7, 1.0),
    "roof": ("clay_roof_tiles_02", 128, 28, 0.6, 0.8, 0.8),
    "wood": ("oak_veneer_01", 128, 24, 0.5, 0.9, 0.85),
    "woodfloor": ("wood_floor_worn", 128, 28, 0.6, 0.85, 0.85),
    "planks": ("weathered_brown_planks", 128, 28, 0.6, 0.8, 0.85),
    "fence": ("brown_planks_09", 128, 28, 0.6, 0.75, 0.8),
    "lino": ("linoleum_brown", 128, 24, 0.5, 0.7, 1.0),
    "lino2": ("old_linoleum_flooring_01", 128, 24, 0.5, 0.75, 0.95),
    "tiles": ("floor_tiles_06", 128, 24, 0.5, 0.8, 0.95),
    "carpet": ("dirty_carpet", 128, 24, 0.5, 0.85, 0.9),
    "wallpaper_src": ("decrepit_wallpaper", 128, 28, 0.5, 0.85, 0.95),
    "ceiling": ("ceiling_interior", 128, 20, 0.5, 0.7, 1.0),
    "metal": ("metal_plate", 128, 24, 0.5, 0.7, 0.9),
    "rust": ("rusty_metal_02", 128, 28, 0.5, 0.9, 0.9),
    "fabric": ("fabric_pattern_07", 128, 24, 0.5, 0.8, 0.9),
    "blanket": ("quatrefoil_jacquard_fabric", 128, 28, 0.45, 0.85, 0.85),
    "cloth": ("hessian_230", 128, 20, 0.4, 0.6, 0.9),
    "sleeve": ("denim_fabric_03", 64, 16, 0.35, 0.8, 0.7),
    "knit": ("knitted_fleece", 64, 16, 0.35, 0.8, 0.8),
    "bark": ("bark_brown_02", 128, 24, 0.5, 0.8, 0.8),
    "leaf_ground": ("forest_leaves_02", 128, 28, 0.5, 0.8, 0.8),
    "hull": ("metal_plate_02", 128, 24, 0.5, 0.6, 0.85),
    "grate": ("metal_grate_rusty", 128, 24, 0.5, 0.6, 0.85),
    "corrugated": ("corrugated_iron_02", 128, 24, 0.5, 0.7, 0.9),
    "shutter": ("painted_metal_shutter", 128, 24, 0.5, 0.8, 0.9),
    "blockwall": ("concrete_block_wall_02", 128, 24, 0.5, 0.8, 0.95),
    "paintwall": ("painted_plaster_wall", 128, 24, 0.5, 0.85, 0.95),
    "beigewall": ("beige_wall_001", 128, 20, 0.5, 0.85, 0.95),
    "door_wood": ("rough_pine_door", 128, 24, 0.6, 0.85, 0.85),
    "darkwood": ("dark_wood", 128, 24, 0.5, 0.85, 0.85),
    "laminate": ("laminate_floor_02", 128, 24, 0.5, 0.8, 0.9),
    "leather": ("brown_leather", 64, 16, 0.4, 0.8, 0.8),
    "yellowplaster": ("yellow_plaster", 128, 20, 0.5, 0.8, 0.95),
    "garage": ("wooden_garage_door", 128, 24, 1.0, 0.8, 0.9),
    "moss": ("concrete_moss", 128, 24, 0.5, 0.8, 0.9),
    "greenrust": ("green_metal_rust", 128, 24, 0.5, 0.8, 0.9),
}

def fetch(name):
    pid = MAP[name][0]
    raw = os.path.join(RAW, pid + ".jpg")
    if os.path.exists(raw) and os.path.getsize(raw) > 10000:
        return name, True
    try:
        req = urllib.request.Request("https://api.polyhaven.com/files/" + pid, headers={"User-Agent": "tex-fetch"})
        d = json.load(urllib.request.urlopen(req, timeout=30))
        maps = d.get("Diffuse") or d.get("diffuse") or d.get("Color")
        url = maps["1k"]["jpg"]["url"]
        req = urllib.request.Request(url, headers={"User-Agent": "tex-fetch"})
        data = urllib.request.urlopen(req, timeout=60).read()
        open(raw, "wb").write(data)
        return name, True
    except Exception as e:
        return name, "FEHLER %s" % e

def process(name):
    pid, size, colors, crop, sat, bri = MAP[name]
    img = Image.open(os.path.join(RAW, pid + ".jpg")).convert("RGB")
    w, h = img.size
    cw = int(w * crop)
    img = img.crop((0, 0, cw, cw)) if crop < 1.0 else img
    img = img.resize((size, size), Image.LANCZOS)
    img = ImageEnhance.Color(img).enhance(sat)
    img = ImageEnhance.Brightness(img).enhance(bri)
    img = ImageEnhance.Contrast(img).enhance(1.12)
    img = img.quantize(colors, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    img.save(os.path.join(OUT, name + ".png"))

if __name__ == "__main__":
    os.makedirs(RAW, exist_ok=True)
    names = sys.argv[1:] or list(MAP)
    with cf.ThreadPoolExecutor(8) as ex:
        for name, ok in ex.map(fetch, names):
            if ok is not True:
                print(name, ok)
            else:
                process(name)
    print("fertig:", len(names))
