class_name Mats
extends RefCounted
# Materialkatalog. Jede Textur ist klein (PSX), nearest gefiltert, mit Kachelgroesse in Metern.

const SH := {
	"psx": preload("res://shaders/psx.gdshader"),
	"cut": preload("res://shaders/psx_cut.gdshader"),
	"unlit": preload("res://shaders/psx_unlit.gdshader"),
	"add": preload("res://shaders/psx_add.gdshader"),
}

# name -> {tex, size (Meter pro Kachel), sh, tint, em, surf}
static var DEF := {
	"asphalt": {"tex": "asphalt", "size": 3.0, "surf": "asphalt"},
	"asphalt_yard": {"tex": "asphalt2", "size": 3.5, "surf": "asphalt", "tint": Color(0.9, 0.9, 0.92)},
	"sidewalk": {"tex": "paving", "size": 2.0, "surf": "concrete"},
	"curb": {"tex": "concrete", "size": 1.5, "surf": "concrete", "tint": Color(0.8, 0.8, 0.8)},
	"concrete": {"tex": "concrete", "size": 2.5, "surf": "concrete"},
	"grass": {"tex": "grass", "size": 3.0, "surf": "grass"},
	"dirt": {"tex": "dirt", "size": 3.0, "surf": "gravel"},
	"gravel": {"tex": "gravel", "size": 2.0, "surf": "gravel"},
	"brick": {"tex": "brick", "size": 2.0, "surf": "concrete"},
	"brick_dark": {"tex": "brick2", "size": 2.0, "surf": "concrete"},
	"plaster": {"tex": "plaster", "size": 3.0, "surf": "concrete"},
	"plaster_yellow": {"tex": "plaster", "size": 3.0, "tint": Color(1.0, 0.9, 0.66), "surf": "concrete"},
	"plaster_grey": {"tex": "plaster", "size": 3.0, "tint": Color(0.66, 0.68, 0.72), "surf": "concrete"},
	"plaster_red": {"tex": "plaster", "size": 3.0, "tint": Color(0.75, 0.48, 0.42), "surf": "concrete"},
	"plaster_green": {"tex": "plaster", "size": 3.0, "tint": Color(0.58, 0.68, 0.56), "surf": "concrete"},
	"siding": {"tex": "siding", "size": 2.0, "surf": "wood"},
	"siding_blue": {"tex": "siding", "size": 2.0, "tint": Color(0.62, 0.7, 0.8), "surf": "wood"},
	"roof": {"tex": "roof", "size": 2.5, "surf": "concrete"},
	"roof_dark": {"tex": "roof", "size": 2.5, "tint": Color(0.5, 0.5, 0.55), "surf": "concrete"},
	"wood": {"tex": "wood", "size": 1.6, "surf": "wood"},
	"wood_dark": {"tex": "wood", "size": 1.6, "tint": Color(0.5, 0.42, 0.36), "surf": "wood"},
	"wood_floor": {"tex": "woodfloor", "size": 2.0, "surf": "wood"},
	"planks": {"tex": "planks", "size": 2.0, "surf": "wood"},
	"fence": {"tex": "fence", "size": 2.0, "surf": "wood"},
	"lino": {"tex": "lino", "size": 2.0, "surf": "lino"},
	"lino_hall": {"tex": "lino2", "size": 2.0, "surf": "lino"},
	"tiles": {"tex": "tiles", "size": 1.5, "surf": "tile"},
	"carpet": {"tex": "carpet", "size": 2.0, "surf": "carpet"},
	"carpet_red": {"tex": "carpet", "size": 2.0, "tint": Color(0.75, 0.4, 0.36), "surf": "carpet"},
	"wallpaper": {"tex": "wallpaper", "size": 1.5, "surf": "wood"},
	"wallpaper2": {"tex": "wallpaper2", "size": 1.5, "surf": "wood"},
	"school_wall": {"tex": "schoolwall", "size": Vector2(2.0, 3.2), "surf": "concrete"},
	"ceiling": {"tex": "ceiling", "size": 1.2, "surf": "concrete"},
	"ceiling_house": {"tex": "plaster", "size": 3.0, "tint": Color(0.8, 0.8, 0.78), "surf": "concrete"},
	"metal": {"tex": "metal", "size": 1.5, "surf": "metal"},
	"metal_dark": {"tex": "metal", "size": 1.5, "tint": Color(0.35, 0.36, 0.4), "surf": "metal"},
	"metal_white": {"tex": "metal", "size": 1.5, "tint": Color(1.3, 1.3, 1.3), "surf": "metal"},
	"rust": {"tex": "rust", "size": 1.5, "surf": "metal"},
	"locker": {"tex": "locker", "size": Vector2(0.45, 1.9), "surf": "metal"},
	"board": {"tex": "board", "size": 1.0, "surf": "wood"},
	"desk": {"tex": "laminate", "size": 1.2, "surf": "wood"},
	"fabric": {"tex": "cloth", "size": 1.0, "surf": "carpet"},
	"blanket": {"tex": "blanket", "size": 1.2, "surf": "carpet"},
	"sheet": {"tex": "cloth", "size": 1.0, "tint": Color(1.25, 1.22, 1.15), "surf": "carpet"},
	"hedge": {"tex": "hedge", "size": 1.5, "surf": "grass"},
	"bark": {"tex": "bark", "size": 1.0, "surf": "wood"},
	"leaves": {"tex": "leaves", "size": 1.0, "sh": "cut", "surf": "grass"},
	"chainlink": {"tex": "chainlink", "size": 0.55, "sh": "cut", "surf": "metal"},
	"black": {"tex": "white", "size": 1.0, "tint": Color(0.02, 0.02, 0.025), "surf": "concrete"},
	"white": {"tex": "white", "size": 1.0, "surf": "concrete"},
	"skin": {"tex": "white", "size": 1.0, "tint": Color(0.78, 0.6, 0.5), "surf": "carpet"},
	"glass_dark": {"tex": "window_dark", "size": 1.0, "surf": "glass"},
	"lamp_on": {"tex": "white", "size": 1.0, "sh": "unlit", "tint": Color(1.0, 0.93, 0.75), "em": 0.6},
	"lamp_cold": {"tex": "white", "size": 1.0, "sh": "unlit", "tint": Color(0.82, 0.95, 1.0), "em": 0.5},
	"lamp_sodium": {"tex": "white", "size": 1.0, "sh": "unlit", "tint": Color(1.0, 0.62, 0.25), "em": 0.8},
	"void_grid": {"tex": "grid", "size": 2.0, "sh": "unlit", "tint": Color(0.3, 1.0, 0.6), "surf": "void"},
	"hull": {"tex": "hull", "size": 2.0, "surf": "metal"},
	"hull_floor": {"tex": "grate", "size": 1.5, "surf": "metal"},
}

static var _cache := {}
static var _tex := {}
static var _missing := {}
static var board := ""            # Text, der gerade an der Tafel steht

static func live() -> Dictionary:
	return _cache

# Tafelbild wechseln (in beiden Grafikstilen)
static func set_board(n: String) -> void:
	board = n
	mat("board_dyn").set_shader_parameter("tex", Real.art(n) if Real.on else tex(n))
	if Real.on:
		Real.board_changed(tex(n))

static func tex(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name]
	var t: Texture2D = null
	for ext in ["png", "jpg"]:
		var p: String = "res://assets/textures/%s.%s" % [name, ext]
		if ResourceLoader.exists(p):
			t = load(p)
			break
	if t == null:
		if not _missing.has(name):
			_missing[name] = true
			push_warning("Textur fehlt: " + name)
		t = _checker(name)
	_tex[name] = t
	return t

static func _checker(name: String) -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var h := float(name.hash() % 1000) / 1000.0
	var c1 := Color.from_hsv(h, 0.35, 0.55)
	var c2 := Color.from_hsv(h, 0.35, 0.4)
	if name == "white":
		c1 = Color.WHITE
		c2 = Color.WHITE
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, c1 if ((x / 4 + y / 4) % 2 == 0) else c2)
	return ImageTexture.create_from_image(img)

static func size(name: String) -> Vector2:
	var d: Dictionary = DEF.get(name, {})
	var s = d.get("size", 1.0)
	if s is Vector2:
		return s
	return Vector2(float(s), float(s))

static func surf(name: String) -> String:
	var d: Dictionary = DEF.get(name, {})
	return d.get("surf", "concrete")

static func mat(name: String) -> ShaderMaterial:
	if _cache.has(name):
		return _cache[name]
	var d: Dictionary = DEF.get(name, {})
	if d.is_empty():
		# Freie Textur: "t:dateiname" (psx), "u:..." (unlit), "c:..." (cutout), "a:..." (additiv)
		var kind := "psx"
		var tn := name
		if name.length() > 2 and name[1] == ":":
			tn = name.substr(2)
			match name[0]:
				"u": kind = "unlit"
				"c": kind = "cut"
				"a": kind = "add"
		d = {"tex": tn, "sh": kind}
	var m := ShaderMaterial.new()
	m.shader = SH[d.get("sh", "psx")]
	m.set_shader_parameter("tex", tex(d.get("tex", "white")))
	m.set_shader_parameter("tint", d.get("tint", Color.WHITE))
	m.set_shader_parameter("emission", d.get("em", 0.0))
	_cache[name] = m
	return m

# Eigenstaendige Kopie (fuer animierte Parameter)
static func unique(name: String) -> ShaderMaterial:
	return mat(name).duplicate() as ShaderMaterial
