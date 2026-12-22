class_name World
extends Node3D
# Die ganze Stadt in einem Stueck: Schule -> Schulstrasse -> Birkenweg -> Haus Nr. 17.
# Norden = -Z, Westen = -X. Innenraeume liegen auf Render-Layer 2 (eigenes Licht), aussen Layer 1.

const IN := 2
const OUT := 1

# Wichtige Orte
const SEAT := Vector3(7.5, 0, 1.2)
const CLASS_DOOR := Vector3(1.4, 0, 7.1)
const EXIT := Vector3(-14.1, 0, 8.7)
const GATE := Vector3(-36.0, 0, 9.0)
const CORNER := Vector3(-41.0, 0, 48.0)
const HOUSE_X := -104.0
const HOUSE_DOOR := Vector3(-104.0, 0.15, 39.0)
const FLOOR_H := 0.15

var doors := {}
var lights := {}
var nodes := {}
var anchors := {}
var lamps: Array = []          # {pos, light, glow, on}
var zones: Array = []          # {name, box}
var soft_walls: Array = []     # {box, text}
var swings: Array = []         # {pivot, amp, speed, phase}
var _t := 0.0
var rnd := RandomNumberGenerator.new()

func _ready() -> void:
	rnd.seed = 1812
	_materials()
	_school()
	_yard()
	_streets()
	_houses()
	_john_house()
	_street_props()
	WorldSets.build(self)

func _materials() -> void:
	Mats.DEF["lino_hall"] = {"tex": "lino_speck", "size": 2.0, "surf": "lino"}
	Mats.DEF["board_dyn"] = {"tex": "board_a", "size": 1.0, "sh": "unlit", "tint": Color(0.75, 0.75, 0.75)}
	Mats.DEF["sunpatch"] = {"tex": "white", "size": 1.0, "sh": "add", "tint": Color(0.5, 0.2, 0.06)}
	Mats.DEF["lamp_off"] = {"tex": "white", "size": 1.0, "tint": Color(0.35, 0.37, 0.36)}
	Mats.DEF["red"] = {"tex": "white", "size": 1.0, "tint": Color(0.6, 0.08, 0.06)}
	Mats.DEF["frame"] = {"tex": "white", "size": 1.0, "tint": Color(0.62, 0.62, 0.58)}
	Mats.DEF["tv_screen"] = {"tex": "tvnoise", "size": 1.0, "sh": "unlit", "tint": Color(0.7, 0.8, 1.0), "em": 0.4}
	Mats.DEF["grass_mem"] = {"tex": "grass", "size": 3.0, "surf": "grass", "tint": Color(1.25, 1.4, 0.95)}
	Mats.DEF["pillow"] = {"tex": "cloth", "size": 0.8, "tint": Color(1.3, 1.28, 1.2), "surf": "carpet"}
	Mats.DEF["mattress"] = {"tex": "cloth", "size": 1.0, "tint": Color(1.0, 0.98, 0.9), "surf": "carpet"}

func _process(dt: float) -> void:
	_t += dt
	for s in swings:
		var p: Node3D = s.pivot
		p.rotation.x = sin(_t * s.speed + s.phase) * s.amp

func zone_at(p: Vector3) -> String:
	for z in zones:
		if (z.box as AABB).has_point(p):
			return z.name
	return "dusk"

func add_zone(name: String, lo: Vector3, hi: Vector3) -> void:
	zones.append({"name": name, "box": AABB(lo, hi - lo)})

# --- Kleinteile -------------------------------------------------------------

func desk(b: Build, x: float, z: float, with_chair := true) -> void:
	Build.mark("desk", {"x": x, "z": z}, b.xf.translated_local(b.origin))
	b.box(Vector3(x - 0.27, 0.72, z - 0.36), Vector3(x + 0.27, 0.76, z + 0.36), "desk", false)
	b.box(Vector3(x - 0.25, 0.58, z - 0.34), Vector3(x + 0.2, 0.6, z + 0.34), "metal_dark", false)
	for dx in [-0.24, 0.24]:
		for dz in [-0.33, 0.33]:
			b.box(Vector3(x + dx - 0.015, 0, z + dz - 0.015), Vector3(x + dx + 0.015, 0.72, z + dz + 0.015), "metal_dark", false)
	b.collide(Vector3(x - 0.27, 0, z - 0.36), Vector3(x + 0.27, 0.76, z + 0.36), "wood")
	if with_chair:
		chair(b, x + 0.62, z)
	Build.unmark()

func chair(b: Build, x: float, z: float) -> void:
	Build.mark("chair", {"x": x, "z": z}, b.xf.translated_local(b.origin))
	b.box(Vector3(x - 0.2, 0.43, z - 0.2), Vector3(x + 0.2, 0.46, z + 0.2), "wood", false)
	b.box(Vector3(x + 0.18, 0.62, z - 0.2), Vector3(x + 0.21, 0.86, z + 0.2), "wood", false)
	for dx in [-0.18, 0.18]:
		for dz in [-0.18, 0.18]:
			b.box(Vector3(x + dx - 0.012, 0, z + dz - 0.012), Vector3(x + dx + 0.012, 0.86 if dx > 0 else 0.43, z + dz + 0.012), "metal_dark", false)
	Build.unmark()

func lamp_box(b: Build, pos: Vector3, along_x: bool, on: bool) -> void:
	Build.mark("lampbox", {"p": Build.rec_v(pos), "ax": along_x, "on": on})
	var hx := 0.6 if along_x else 0.12
	var hz := 0.12 if along_x else 0.6
	b.box(pos - Vector3(hx, 0.05, hz), pos + Vector3(hx, 0, hz), "lamp_cold" if on else "lamp_off", false)
	Build.unmark()

func window_frame(b: Build, axis: String, at: float, c: float, w: float, y0: float, y1: float, thick := 0.24) -> void:
	Build.mark("window", {"axis": axis, "at": at, "c": c, "w": w, "y0": y0, "y1": y1, "thick": thick})
	# Rahmen + Sprossen um eine Wandoeffnung
	var t := 0.05
	var h := thick * 0.5
	if axis == "x":
		b.box(Vector3(c - w / 2, y0, at - h), Vector3(c + w / 2, y0 + t, at + h + 0.06), "frame", false)
		b.box(Vector3(c - w / 2, y1 - t, at - h), Vector3(c + w / 2, y1, at + h), "frame", false)
		b.box(Vector3(c - w / 2, y0, at - h), Vector3(c - w / 2 + t, y1, at + h), "frame", false)
		b.box(Vector3(c + w / 2 - t, y0, at - h), Vector3(c + w / 2, y1, at + h), "frame", false)
		b.box(Vector3(c - t / 2, y0, at - 0.02), Vector3(c + t / 2, y1, at + 0.02), "frame", false)
		b.box(Vector3(c - w / 2, (y0 + y1) / 2 - t / 2, at - 0.02), Vector3(c + w / 2, (y0 + y1) / 2 + t / 2, at + 0.02), "frame", false)
		b.collide(Vector3(c - w / 2, y0, at - 0.04), Vector3(c + w / 2, y1, at + 0.04), "glass")
	else:
		b.box(Vector3(at - h, y0, c - w / 2), Vector3(at + h + 0.06, y0 + t, c + w / 2), "frame", false)
		b.box(Vector3(at - h, y1 - t, c - w / 2), Vector3(at + h, y1, c + w / 2), "frame", false)
		b.box(Vector3(at - h, y0, c - w / 2), Vector3(at + h, y1, c - w / 2 + t), "frame", false)
		b.box(Vector3(at - h, y0, c + w / 2 - t), Vector3(at + h, y1, c + w / 2), "frame", false)
		b.box(Vector3(at - 0.02, y0, c - t / 2), Vector3(at + 0.02, y1, c + t / 2), "frame", false)
		b.collide(Vector3(at - 0.04, y0, c - w / 2), Vector3(at + 0.04, y1, c + w / 2), "glass")
	Build.unmark()

# --- Schule -----------------------------------------------------------------

func _school() -> void:
	var b := Build.new(self, "school", IN)
	b.tess = 1.8
	# Klassenzimmer 9 x 7
	b.box(Vector3(-0.1, -0.2, -0.1), Vector3(9.1, 0, 7.1), "lino", true)
	b.box(Vector3(-0.1, 3.2, -0.1), Vector3(9.1, 3.4, 7.1), "ceiling", false)
	var wins := []
	for wx in [2.0, 4.5, 7.0]:
		wins.append({"at": wx, "w": 1.8, "y0": 1.0, "y1": 2.5})
	b.wall("x", 0.0, 9.0, -0.1, 0, 3.2, 0.2, "school_wall", "brick", wins, true, IN, OUT)
	for wx in [2.0, 4.5, 7.0]:
		window_frame(b, "x", -0.1, wx, 1.8, 1.0, 2.5)
		# Abendlicht auf dem Boden
		b.quad(Vector3(wx - 0.2, 0.012, 2.9), Vector3(wx + 1.5, 0.012, 2.9), Vector3(wx + 0.7, 0.012, 0.7), Vector3(wx - 1.0, 0.012, 0.7), "sunpatch")
	b.wall("z", 0.0, 7.0, -0.1, 0, 3.2, 0.2, "school_wall", "black", [], true)
	b.wall("z", 0.0, 7.0, 9.1, 0, 3.2, 0.2, "black", "school_wall", [], true)
	b.wall("x", 0.0, 9.0, 7.1, 0, 3.2, 0.2, "school_wall", "school_wall", [{"at": 1.4, "w": 1.0, "y0": 0.0, "y1": 2.1}], true)
	# Tafel, Uhr, Plakate
	var bo := Build.object(self, "board", IN)
	bo.plate(Vector3(0.03, 1.6, 3.5), "px", 3.6, 1.5, "board_dyn")
	bo.commit()
	nodes["board"] = bo.root
	b.box(Vector3(0.0, 0.8, 1.6), Vector3(0.12, 0.85, 5.4), "wood", false)
	b.plate(Vector3(0.03, 2.75, 3.5), "px", 0.42, 0.42, "c:clock")
	b.plate(Vector3(8.97, 1.6, 1.6), "nx", 0.7, 1.0, "t:poster_rules")
	b.plate(Vector3(8.97, 1.6, 5.2), "nx", 0.7, 1.0, "t:poster_arche")
	b.plate(Vector3(5.0, 1.6, 6.97), "nz", 0.7, 1.0, "t:poster_concert")
	b.plate(Vector3(7.2, 1.5, 6.97), "nz", 1.6, 1.0, "t:cork")
	# Pulte: 4 Reihen (x) mal 4 Spalten (z), Blick nach Westen zur Tafel
	for rx in [2.9, 4.2, 5.5, 6.8]:
		for cz in [1.2, 2.7, 4.2, 5.7]:
			if rx == 6.8 and cz == 2.7:
				continue
			desk(b, rx, cz)
	# Johns Platz: ein eigenes Objekt (im "sauberen" Ende gibt es ihn nicht mehr)
	var jd := Build.object(self, "john_desk", IN)
	desk(jd, 6.8, 2.7)
	jd.plate(Vector3(6.8, 0.765, 2.7), "py", 0.3, 0.3, "c:carve")
	jd.commit()
	nodes["john_desk"] = jd.root
	b.plate(Vector3(6.8, 0.765, 1.15), "py", 0.2, 0.26, "t:notebook")
	# Lehrerpult
	b.box(Vector3(1.0, 0, 3.9), Vector3(1.7, 0.78, 5.5), {"all": "wood_dark", "py": "desk"}, true)
	chair(b, 0.6, 4.7)
	# Heizkoerper unter den Fenstern
	for wx in [2.0, 4.5, 7.0]:
		b.box(Vector3(wx - 0.7, 0.15, 0.02), Vector3(wx + 0.7, 0.75, 0.14), "metal_white", false)
	# Leuchten: hinten aus (schummrig)
	for lz in [1.6, 3.5, 5.4]:
		lamp_box(b, Vector3(2.6, 3.2, lz), true, true)
		lamp_box(b, Vector3(6.2, 3.2, lz), true, false)
	lights["class_a"] = Props.omni(self, Vector3(2.6, 2.7, 3.5), Color(0.82, 0.95, 0.8), 0.85, 7.0, IN)
	lights["class_sun1"] = Props.omni(self, Vector3(3.2, 1.6, 0.9), Color(1.0, 0.5, 0.22), 1.3, 5.5, IN)
	lights["class_sun2"] = Props.omni(self, Vector3(6.6, 1.6, 0.9), Color(1.0, 0.5, 0.22), 1.3, 5.5, IN)
	add_zone("class", Vector3(-0.1, -1, -0.1), Vector3(9.1, 4, 7.1))
	doors["class"] = Door.make(self, Vector3(0.9, 0, 7.1), 0.0, "door_class", "door_class", 1.0, 2.1, IN)
	doors["class"].open_angle = -105.0

	# Flur 30 x 3
	b.box(Vector3(-14.1, -0.2, 7.2), Vector3(16.1, 0, 10.2), "lino_hall", true)
	b.box(Vector3(-14.1, 3.2, 7.2), Vector3(16.1, 3.4, 10.2), "ceiling", false)
	b.wall("x", -14.0, 16.0, 10.3, 0, 3.2, 0.2, "black", "school_wall", [], true)
	b.wall("z", 7.2, 10.2, 16.1, 0, 3.2, 0.2, "black", "school_wall", [], true)
	b.wall("z", 7.2, 10.2, -14.1, 0, 3.2, 0.2, "school_wall", "brick", [{"at": 8.7, "w": 1.7, "y0": 0.0, "y1": 2.3}], true, IN, OUT)
	# Nachbarklassen als geschlossene Bloecke (Flurseite verputzt)
	b.box(Vector3(-14.0, 0, 0.0), Vector3(-0.2, 3.2, 7.2), {"all": "", "pz": "school_wall"}, true)
	b.box(Vector3(9.2, 0, 0.0), Vector3(16.0, 3.2, 7.2), {"all": "", "pz": "school_wall"}, true)
	for dx in [-10.0, -4.5, 12.0]:
		b.plate(Vector3(dx, 1.05, 7.225), "pz", 1.0, 2.1, "t:door_class_dark")
		b.plate(Vector3(dx + 0.85, 1.7, 7.225), "pz", 0.4, 0.15, "t:sign_2b")
	b.plate(Vector3(2.25, 1.7, 7.225), "pz", 0.4, 0.15, "t:sign_2b")
	b.plate(Vector3(16.0, 1.05, 8.7), "nx", 1.0, 2.1, "t:door_class_dark")
	# Spinde an der Suedwand
	var lx := -12.0
	while lx < 14.5:
		if lx > -2.2 and lx < 1.4:
			lx += 0.45
			continue
		b.box(Vector3(lx, 0, 9.8), Vector3(lx + 0.45, 1.9, 10.2), {"all": "metal_dark", "nz": "locker"}, false)
		lx += 0.45
	b.collide(Vector3(-12.0, 0, 9.8), Vector3(-2.2, 1.9, 10.2), "metal")
	b.collide(Vector3(1.4, 0, 9.8), Vector3(14.5, 1.9, 10.2), "metal")
	b.plate(Vector3(-0.4, 1.5, 10.17), "nz", 2.4, 1.3, "t:cork")
	b.plate(Vector3(-1.1, 1.5, 10.15), "nz", 0.6, 0.85, "t:poster_fire")
	b.plate(Vector3(0.3, 1.5, 10.15), "nz", 0.6, 0.85, "t:poster_concert")
	b.plate(Vector3(6.5, 1.6, 7.225), "pz", 0.7, 1.0, "t:poster_arche")
	b.box(Vector3(-13.9, 0, 9.6), Vector3(-13.5, 0.7, 10.0), "metal_dark", true)
	b.box(Vector3(15.5, 0.9, 7.3), Vector3(15.75, 1.4, 7.45), "red", false)
	# Ausgangsschild
	b.plate(Vector3(-13.97, 2.6, 8.7), "px", 0.8, 0.3, "u:sign_ausgang")
	var i := 0
	for hx in [-11.0, -6.0, -1.0, 4.0, 9.0, 14.0]:
		var on := i != 3
		lamp_box(b, Vector3(hx, 3.2, 8.7), true, on)
		if on:
			lights["hall_%d" % i] = Props.omni(self, Vector3(hx, 2.7, 8.7), Color(0.8, 0.95, 0.82), 0.8, 6.0, IN)
		i += 1
	b.commit()
	add_zone("hall", Vector3(-14.1, -1, 7.1), Vector3(16.1, 4, 10.3))
	doors["exit_l"] = Door.make(self, Vector3(-14.1, 0, 7.85), -90.0, "door_exit", "door_exit", 0.85, 2.3, IN | OUT)
	doors["exit_r"] = Door.make(self, Vector3(-14.1, 0, 9.55), 90.0, "door_exit", "door_exit", 0.85, 2.3, IN | OUT)
	doors["exit_l"].open_angle = -95.0
	doors["exit_r"].open_angle = 95.0
	doors["exit_l"].snd_open = "door_heavy"
	doors["exit_r"].snd_open = ""

	# Aussenhuelle
	var o := Build.new(self, "school_out", OUT)
	o.tess = 3.5
	o.box(Vector3(-14.25, 0, -0.25), Vector3(-0.15, 3.4, 7.0), {"all": "brick", "pz": ""}, false, "py,ny")
	o.box(Vector3(9.15, 0, -0.25), Vector3(16.3, 3.4, 7.0), {"all": "brick", "pz": ""}, false, "py,ny")
	o.box(Vector3(-14.25, 0, 10.4), Vector3(16.3, 3.4, 10.6), "brick", true, "py,ny")
	o.box(Vector3(16.2, 0, 7.0), Vector3(16.3, 3.4, 10.4), "brick", true, "py,ny")
	o.box(Vector3(-14.3, 3.4, -0.3), Vector3(16.35, 7.2, 10.65), {"all": "brick", "py": "concrete"}, false, "ny")
	o.box(Vector3(-14.5, 7.2, -0.5), Vector3(16.55, 7.5, 10.85), "concrete", false)
	o.collide(Vector3(-14.25, 0, -0.25), Vector3(-0.15, 7, 7.0), "concrete")
	o.collide(Vector3(9.15, 0, -0.25), Vector3(16.3, 7, 7.0), "concrete")
	# Fenster der Fassade
	for wx in [-12.0, -9.0, -6.0, -3.0, 11.0, 14.0]:
		o.plate(Vector3(wx, 1.75, -0.27), "nz", 1.8, 1.5, "t:window_school")
	for wx in range(-12, 16, 3):
		o.plate(Vector3(wx, 5.2, -0.32), "nz", 1.8, 1.5, "t:window_school")
		o.plate(Vector3(wx, 5.2, 10.67), "pz", 1.8, 1.5, "t:window_school" if wx != 3 else "u:window_school_lit")
		o.plate(Vector3(wx, 1.75, 10.62), "pz", 1.8, 1.5, "t:window_school")
	for wz in [1.5, 4.5]:
		o.plate(Vector3(-14.27, 1.75, wz), "nx", 1.8, 1.5, "t:window_school")
		o.plate(Vector3(-14.32, 5.2, wz), "nx", 1.8, 1.5, "t:window_school")
	o.plate(Vector3(-14.32, 5.2, 8.7), "nx", 1.8, 1.5, "t:window_school")
	o.plate(Vector3(-14.33, 3.0, 8.7), "nx", 5.0, 0.6, "t:sign_school")
	# Vordach
	o.box(Vector3(-16.2, 2.5, 7.2), Vector3(-14.25, 2.65, 10.2), "concrete", false)
	o.box(Vector3(-16.1, 0, 7.3), Vector3(-15.95, 2.5, 7.45), "metal_dark", true)
	o.box(Vector3(-16.1, 0, 9.95), Vector3(-15.95, 2.5, 10.1), "metal_dark", true)
	o.commit()
	lights["entrance"] = Props.omni(self, Vector3(-15.2, 2.3, 8.7), Color(0.85, 0.95, 0.85), 0.9, 6.0, OUT)

# --- Schulhof ---------------------------------------------------------------

func _yard() -> void:
	var b := Build.new(self, "yard", OUT)
	b.tess = 4.0
	# Grundflaeche fuer alles
	b.box(Vector3(-150, -0.6, -60), Vector3(40, -0.04, 110), "grass", true, "ny,px,nx,pz,nz")
	b.box(Vector3(-36, -0.3, -6), Vector3(-14.25, 0.0, 24), "asphalt_yard", true, "ny")
	b.box(Vector3(-14.25, -0.3, 10.6), Vector3(18, 0.0, 24), "asphalt_yard", true, "ny")
	# Zaun (Maschendraht) mit Tor
	for seg in [[-6.0, 7.4], [10.6, 24.0]]:
		b.quad(Vector3(-36, 0, seg[0]), Vector3(-36, 0, seg[1]), Vector3(-36, 2.2, seg[1]), Vector3(-36, 2.2, seg[0]), "chainlink")
		b.collide(Vector3(-36.05, 0, seg[0]), Vector3(-35.95, 2.4, seg[1]), "metal")
		var z: float = seg[0]
		while z <= seg[1] + 0.01:
			b.box(Vector3(-36.04, 0, z - 0.04), Vector3(-35.96, 2.3, z + 0.04), "metal_dark", false)
			z += 3.35
	b.quad(Vector3(-36, 0, 24), Vector3(18, 0, 24), Vector3(18, 2.2, 24), Vector3(-36, 2.2, 24), "chainlink")
	b.collide(Vector3(-36, 0, 23.95), Vector3(18, 2.4, 24.05), "metal")
	b.quad(Vector3(-14.25, 0, -6), Vector3(-36, 0, -6), Vector3(-36, 2.2, -6), Vector3(-14.25, 2.2, -6), "chainlink")
	b.collide(Vector3(-36, 0, -6.05), Vector3(-14.25, 2.4, -5.95), "metal")
	b.collide(Vector3(-14.4, 0, -6), Vector3(-14.2, 2.4, -0.2), "metal")
	b.collide(Vector3(17.9, 0, 10.6), Vector3(18.1, 2.4, 24), "metal")
	# Torpfosten
	for gz in [7.2, 10.8]:
		b.box(Vector3(-36.3, 0, gz - 0.3), Vector3(-35.7, 2.6, gz + 0.3), "brick", true)
		b.box(Vector3(-36.36, 2.6, gz - 0.36), Vector3(-35.64, 2.72, gz + 0.36), "concrete", false)
	# Baenke, Fahrradstaender, Korb
	for bz in [2.0, 15.5]:
		b.box(Vector3(-20, 0.4, bz), Vector3(-17.6, 0.46, bz + 0.45), "planks", false)
		b.box(Vector3(-19.9, 0, bz + 0.05), Vector3(-19.8, 0.4, bz + 0.4), "concrete", false)
		b.box(Vector3(-17.8, 0, bz + 0.05), Vector3(-17.7, 0.4, bz + 0.4), "concrete", false)
		b.collide(Vector3(-20, 0, bz), Vector3(-17.6, 0.46, bz + 0.45), "wood")
	for k in 6:
		var rz := 16.0 + k * 0.7
		b.box(Vector3(-33.5, 0, rz), Vector3(-33.46, 0.8, rz + 0.04), "metal", false)
		b.box(Vector3(-32.0, 0, rz), Vector3(-31.96, 0.8, rz + 0.04), "metal", false)
		b.box(Vector3(-33.5, 0.78, rz), Vector3(-31.96, 0.82, rz + 0.04), "metal", false)
	b.collide(Vector3(-33.5, 0, 16.0), Vector3(-31.96, 0.82, 19.6), "metal")
	b.box(Vector3(-25.08, 0, 21.4), Vector3(-24.92, 3.05, 21.56), "metal_dark", true)
	b.box(Vector3(-25.9, 2.6, 21.2), Vector3(-24.1, 3.7, 21.28), "t:white", false)
	# Rasen noerdlich der Schule (Blick aus dem Klassenfenster) mit Hecke
	b.box(Vector3(-14.25, 0, -14.6), Vector3(30, 2.4, -13.8), "hedge", true)
	b.box(Vector3(18.0, 0, -13.8), Vector3(18.8, 2.4, 24.0), "hedge", false)
	b.commit()
	for t in [[2.0, -6.0, 1], [6.5, -9.5, 3], [11.0, -5.0, 2], [-4.0, -8.0, 4], [-9.5, -4.0, 5], [15.0, -10.0, 6]]:
		tree(Vector3(t[0], 0, t[1]), t[2], rnd.randf_range(0.9, 1.25))
	tree(Vector3(-30.0, 0, 0.5), 2, 1.2)
	tree(Vector3(-27.0, 0, 20.5), 5, 1.1)
	soft_walls.append({"box": AABB(Vector3(-14.2, -1, 10.6), Vector3(34, 5, 14)), "text": ""})

func tree(pos: Vector3, kind: int, scale := 1.0, summer := false) -> Node3D:
	Build.mark("tree", {"p": Build.rec_v(pos), "kind": kind, "s": scale, "summer": summer})
	var f := "nature/tree0%d%s.glb" % [clampi(kind, 1, 6), "" if summer else "_winter"]
	var tx := "nature/tree0%d_%s" % [clampi(kind, 1, 6), "summer" if summer else "winter"]
	var n := Props.spawn(self, f, pos + Vector3(0, 0.3, 0), rnd.randf_range(0, 360), scale * 1.9, {"cut": true, "tex": tx})
	var body := StaticBody3D.new()
	body.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.28
	sh.height = 3.0
	cs.shape = sh
	cs.position.y = 1.5
	body.add_child(cs)
	add_child(body)
	body.position = pos
	Build.unmark()
	return n

func bush(pos: Vector3, kind: int, scale := 1.0, summer := false) -> Node3D:
	Build.mark("bush", {"p": Build.rec_v(pos), "kind": kind, "s": scale, "summer": summer})
	var f := "nature/bush0%d%s.glb" % [clampi(kind, 1, 3), "" if summer else "_winter"]
	var tx := "nature/bush%d_%s" % [clampi(kind, 1, 3), "summer" if summer else "winter"]
	var n := Props.spawn(self, f, pos, rnd.randf_range(0, 360), scale * 1.3, {"cut": true, "tex": tx})
	Build.unmark()
	return n

# --- Strassen ---------------------------------------------------------------

func _streets() -> void:
	var b := Build.new(self, "streets", OUT)
	b.tess = 4.0
	var sw := 0.08
	# Schulstrasse (Nord-Sued), Fahrbahn x -44..-38
	b.box(Vector3(-44, -0.3, -40), Vector3(-38, 0.0, 45), "asphalt", true, "ny")
	b.box(Vector3(-44, -0.3, 51), Vector3(-38, 0.0, 92), "asphalt", true, "ny")
	for seg in [[-40.0, 43.0], [53.0, 92.0]]:
		b.box(Vector3(-38, -0.3, seg[0]), Vector3(-36, sw, seg[1]), "sidewalk", true, "ny")
		b.box(Vector3(-46, -0.3, seg[0]), Vector3(-44, sw, seg[1]), "sidewalk", true, "ny")
	# Birkenweg (Ost-West), Fahrbahn z 45..51
	b.box(Vector3(-140, -0.3, 45), Vector3(-26, 0.0, 51), "asphalt", true, "ny")
	for seg in [[-140.0, -44.0], [-38.0, -26.0]]:
		b.box(Vector3(seg[0], -0.3, 43), Vector3(seg[1], sw, 45), "sidewalk", true, "ny")
		b.box(Vector3(seg[0], -0.3, 51), Vector3(seg[1], sw, 53), "sidewalk", true, "ny")
	# Mittelstriche
	var z := -38.0
	while z < 90.0:
		if z < 43.0 or z > 53.0:
			b.plate(Vector3(-41, 0.012, z), "py", 0.14, 2.2, "t:white", null, Color(0.62, 0.62, 0.58))
		z += 6.0
	var x := -138.0
	while x < -28.0:
		if x < -46.0 or x > -36.0:
			b.plate(Vector3(x, 0.012, 48), "py", 2.2, 0.14, "t:white", null, Color(0.62, 0.62, 0.58))
		x += 6.0
	for m in [Vector3(-40.0, 0.013, 20.0), Vector3(-70.0, 0.013, 49.5), Vector3(-108.0, 0.013, 46.5)]:
		b.plate(m, "py", 0.8, 0.8, "c:manhole")
	b.commit()
	# Weltgrenzen (unsichtbar)
	var w := Build.new(self, "limits", OUT)
	w.collide(Vector3(-60, -1, -41), Vector3(-20, 6, -40), "concrete")
	w.collide(Vector3(-60, -1, 100), Vector3(-20, 6, 101), "concrete")
	w.collide(Vector3(-141, -1, 30), Vector3(-140, 6, 70), "concrete")
	w.collide(Vector3(-27, -1, 40), Vector3(-26, 6, 56), "concrete")
	add_zone("deadend", Vector3(-50, -2, 70), Vector3(-30, 8, 102))
	_cracks()

# Risse in der Welt: Stufe 1 = Vermisstenzettel ueberall, Stufe 2 = dazu das Ende der Strasse als Gitter
func _cracks() -> void:
	var c := Build.object(self, "crack1", IN)
	for k in 8:
		c.plate(Vector3(-1.45 + k * 0.3, 1.5 + (k % 3) * 0.16 - 0.16, 10.13 - k * 0.001), "nz", 0.3, 0.4, "t:missing")
	for px in [-8.0, 4.4, 8.6, 13.5]:
		c.plate(Vector3(px, 1.55, 7.232), "pz", 0.36, 0.48, "t:missing")
	c.plate(Vector3(8.96, 1.6, 3.4), "nx", 0.42, 0.56, "t:missing")
	c.layers = OUT
	c.plate(Vector3(-36.31, 1.6, 7.2), "nx", 0.4, 0.53, "t:missing")
	c.plate(Vector3(-45.27, 1.5, 44.47), "pz", 0.3, 0.4, "t:missing")
	c.plate(Vector3(-37.52, 1.5, 12.0), "nx", 0.3, 0.4, "t:missing")
	c.plate(Vector3(-37.52, 1.5, 30.0), "nx", 0.3, 0.4, "t:missing")
	for lx in [-56.0, -78.0, -99.0]:
		c.plate(Vector3(lx, 1.5, 43.73), "pz", 0.3, 0.4, "t:missing")
	c.commit()
	c.root.visible = false
	nodes["crack1"] = c.root
	var v := Build.object(self, "crack2", OUT)
	v.tess = 6.0
	v.plate(Vector3(-41, 0.03, 98), "py", 26.0, 12.0, "void_grid", Rect2(0, 0, 13, 6))
	v.plate(Vector3(-41, 10, 104), "nz", 60.0, 30.0, "u:white", null, Color(0, 0, 0))
	v.plate(Vector3(-139.5, 0.03, 48), "py", 5.0, 18.0, "void_grid", Rect2(0, 0, 2.5, 9))
	v.commit()
	v.root.visible = false
	nodes["crack2"] = v.root

func set_cracks(level: int) -> void:
	nodes["crack1"].visible = level >= 1
	nodes["crack2"].visible = level >= 2

# --- Haeuser ----------------------------------------------------------------

const WALLS := ["plaster", "plaster_yellow", "brick", "siding", "plaster_grey", "plaster_red", "plaster_green", "siding_blue", "brick_dark"]
const WINDOWS := ["t:window_dark", "t:window_dark", "t:window_dark", "u:window_lit", "t:window_dark", "u:window_lit2", "t:window_dark", "u:window_tv"]

# Haus in lokalen Koordinaten: Front zeigt nach +Z, Mitte der Front liegt im Ursprung.
func house(b: Build, origin: Vector3, yaw_deg: float, w: float, d: float, style: int, garage := 0, lit_bias := 0) -> void:
	Build.mark("house", {"w": w, "d": d, "style": style, "garage": garage, "lit": lit_bias}, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), origin))
	b.xf = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), origin)
	var wall: String = WALLS[style % WALLS.size()]
	var roof := "roof" if style % 3 != 1 else "roof_dark"
	var h := 2.9 if style % 4 != 2 else 5.4
	var hw := w * 0.5
	b.box(Vector3(-hw, 0, -d), Vector3(hw, h, 0), {"all": wall, "py": "", "ny": ""}, true)
	b.box(Vector3(-hw - 0.05, -0.05, -d - 0.05), Vector3(hw + 0.05, 0.3, 0.05), {"all": "concrete", "ny": ""}, false)
	b.gable(Vector3(-hw, h, -d), Vector3(hw, h, 0), 2.1, "x", roof, wall, 0.45)
	b.box(Vector3(hw - 2.2, h + 0.6, -d * 0.5 - 0.3), Vector3(hw - 1.6, h + 2.9, -d * 0.5 + 0.3), "brick_dark", false)
	# Tuer + Stufe
	var dx := -hw * 0.25
	b.plate(Vector3(dx, 1.12, 0.03), "pz", 1.0, 2.05, "t:door_front" if style % 2 == 0 else "t:door_int_dark")
	b.box(Vector3(dx - 0.8, 0, 0), Vector3(dx + 0.8, 0.14, 0.9), "concrete", true)
	b.box(Vector3(dx - 0.9, 2.3, 0), Vector3(dx + 0.9, 2.4, 1.0), roof, false)
	# Fenster vorn / seitlich / oben
	var k := style * 3 + lit_bias
	for wx in [-hw * 0.72, hw * 0.3, hw * 0.72]:
		if abs(wx - dx) < 1.3:
			continue
		b.plate(Vector3(wx, 1.6, 0.03), "pz", 1.3, 1.3, WINDOWS[k % WINDOWS.size()])
		b.box(Vector3(wx - 0.75, 0.88, 0), Vector3(wx + 0.75, 0.94, 0.12), "concrete", false)
		k += 3
	if h > 4.0:
		for wx in [-hw * 0.6, 0.0, hw * 0.6]:
			b.plate(Vector3(wx, 4.2, 0.03), "pz", 1.2, 1.2, WINDOWS[k % WINDOWS.size()])
			k += 5
	for sz in [-d * 0.3, -d * 0.7]:
		b.plate(Vector3(hw + 0.03, 1.6, sz), "px", 1.2, 1.2, WINDOWS[(k + 1) % WINDOWS.size()])
		b.plate(Vector3(-hw - 0.03, 1.6, sz), "nx", 1.2, 1.2, WINDOWS[(k + 2) % WINDOWS.size()])
		k += 1
	if garage != 0:
		var gx0 := hw if garage > 0 else -hw - 3.6
		b.box(Vector3(gx0, 0, -6.0), Vector3(gx0 + 3.6, 2.5, -0.6), {"all": wall, "py": roof, "ny": ""}, true)
		b.plate(Vector3(gx0 + 1.8, 1.1, -0.57), "pz", 2.8, 2.2, "t:garage_door")
		b.box(Vector3(gx0 + 0.3, -0.02, -0.6), Vector3(gx0 + 3.3, 0.02, 4.0), "concrete", false, "ny")
	# Weg zur Tuer
	b.box(Vector3(dx - 0.6, -0.02, 0.9), Vector3(dx + 0.6, 0.03, 4.0), "sidewalk", false, "ny")
	b.xf = Transform3D.IDENTITY
	Build.unmark()

func fence_run(b: Build, a: Vector3, c: Vector3, mat := "fence", h := 1.7) -> void:
	Build.mark("fence", {"a": Build.rec_v(a), "c": Build.rec_v(c), "mat": mat, "h": h})
	# gerade Zaun-/Heckenstrecke entlang X oder Z
	var lo := Vector3(min(a.x, c.x), 0, min(a.z, c.z))
	var hi := Vector3(max(a.x, c.x), h, max(a.z, c.z))
	var t := 0.06 if mat != "hedge" else 0.45
	if hi.x - lo.x < 0.01:
		lo.x -= t; hi.x += t
	else:
		lo.z -= t; hi.z += t
	b.box(lo, hi, mat, true)
	Build.unmark()

func _houses() -> void:
	var b := Build.new(self, "houses", OUT)
	b.tess = 3.2
	# Schulstrasse Westseite (Front nach Osten = yaw -90 dreht +Z auf +X)
	var st := 0
	for hz in [-26.0, -9.0, 8.0]:
		house(b, Vector3(-50.5, 0, hz), 90.0, 10.0, 8.0, st, 1 if st % 2 == 0 else 0, st)
		st += 2
	# Ecke + Birkenweg Nordseite (Front nach Sueden)
	var i := 0
	for hx in [-53.0, -70.0, -87.0, -121.0]:
		house(b, Vector3(hx, 0, 39.0), 0.0, 11.0, 8.5, 3 + i * 2, -1 if i % 2 == 0 else 0, i + 1)
		i += 1
	# Birkenweg Suedseite (Front nach Norden)
	i = 0
	for hx in [-53.0, -70.0, -87.0, -104.0, -121.0]:
		house(b, Vector3(hx, 0, 57.0), 180.0, 11.0, 8.5, 1 + i * 3, 1 if i % 2 == 1 else 0, i)
		i += 1
	# Schulstrasse Ostseite suedlich des Hofs + suedlich der Kreuzung
	house(b, Vector3(-31.5, 0, 33.5), -90.0, 9.0, 8.0, 6, 0, 2)
	house(b, Vector3(-31.5, 0, 62.0), -90.0, 9.0, 8.0, 4, 0, 5)
	# Zaeune/Hecken zwischen den Haeusern, damit niemand hinter die Kulisse laeuft
	fence_run(b, Vector3(-50.5, 0, -40), Vector3(-50.5, 0, -31))
	fence_run(b, Vector3(-50.5, 0, -21), Vector3(-50.5, 0, -14), "hedge", 1.9)
	fence_run(b, Vector3(-50.5, 0, -4), Vector3(-50.5, 0, 3))
	fence_run(b, Vector3(-50.5, 0, 13), Vector3(-50.5, 0, 22), "hedge", 1.9)
	fence_run(b, Vector3(-58.5, 0, 22), Vector3(-50.5, 0, 22), "hedge", 1.9)
	fence_run(b, Vector3(-64.5, 0, 39), Vector3(-58.5, 0, 39))
	fence_run(b, Vector3(-58.5, 0, 22), Vector3(-58.5, 0, 39), "hedge", 1.9)
	fence_run(b, Vector3(-81.5, 0, 39), Vector3(-75.5, 0, 39), "hedge", 1.9)
	fence_run(b, Vector3(-98.0, 0, 39), Vector3(-92.5, 0, 39))
	fence_run(b, Vector3(-115.5, 0, 39), Vector3(-110.0, 0, 39), "hedge", 1.9)
	fence_run(b, Vector3(-140, 0, 39), Vector3(-126.5, 0, 39))
	fence_run(b, Vector3(-47.5, 0, 57), Vector3(-46.2, 0, 57))
	for gx in [-64.5, -81.5, -98.5, -115.5]:
		fence_run(b, Vector3(gx, 0, 57), Vector3(gx + 6.0, 0, 57), "hedge" if int(gx) % 2 == 0 else "fence", 1.8)
	fence_run(b, Vector3(-140, 0, 57), Vector3(-126.5, 0, 57), "hedge", 1.9)
	fence_run(b, Vector3(-140, 0, 39), Vector3(-140, 0, 57), "hedge", 2.4)
	fence_run(b, Vector3(-31.5, 0, 24), Vector3(-31.5, 0, 29))
	fence_run(b, Vector3(-31.5, 0, 38), Vector3(-31.5, 0, 43), "hedge", 1.9)
	fence_run(b, Vector3(-31.5, 0, 53), Vector3(-31.5, 0, 57.5), "hedge", 1.9)
	fence_run(b, Vector3(-31.5, 0, 66.5), Vector3(-31.5, 0, 70))
	fence_run(b, Vector3(-50.5, 0, 61), Vector3(-50.5, 0, 70))
	fence_run(b, Vector3(-36, 0, -40), Vector3(-36, 0, -6), "hedge", 2.0)
	b.commit()
	for t in [[-49.0, -17.5, 2], [-48.5, 0.0, 4], [-49.5, 17.0, 1], [-62.0, 41.5, 3], [-79.0, 41.0, 5], [-95.0, 41.5, 6], [-113.0, 41.0, 2],
			[-61.0, 54.5, 1], [-78.0, 55.0, 4], [-95.5, 54.5, 3], [-112.5, 55.0, 5], [-129.0, 41.0, 6], [-131.0, 54.5, 2], [-33.5, 40.5, 3], [-48.0, 67.0, 1], [-33.0, 71.0, 4]]:
		tree(Vector3(t[0], 0, t[1]), t[2], rnd.randf_range(0.9, 1.3))
	for q in [[-47.5, -30.0, 1], [-47.5, 5.0, 2], [-58.0, 42.0, 3], [-74.0, 42.0, 1], [-66.0, 54.0, 2], [-100.0, 54.0, 3], [-117.0, 42.0, 1], [-34.5, 58.0, 2]]:
		bush(Vector3(q[0], 0, q[1]), q[2], rnd.randf_range(0.9, 1.4))

# --- Haus Nr. 17 (Mercer) ---------------------------------------------------

func _john_house() -> void:
	var b := Build.new(self, "house17", IN)
	b.tess = 1.6
	var x0 := -110.0; var x1 := -98.0; var z0 := 30.0; var z1 := 39.0
	var f := FLOOR_H
	var ch := f + 2.55
	var ext := "siding"
	# Aussenwaende (aussen Layer 1, innen Layer 2)
	b.wall("x", x0, x1, z1, 0, 2.9, 0.2, ext, "wallpaper", [
		{"at": HOUSE_X, "w": 1.0, "y0": 0.0, "y1": f + 2.05},
		{"at": -107.4, "w": 1.5, "y0": 1.0, "y1": 2.2}, {"at": -100.6, "w": 1.3, "y0": 1.0, "y1": 2.2}], true, OUT, IN)
	b.wall("x", x0, x1, z0, 0, 2.9, 0.2, "wallpaper", ext, [], true, IN, OUT)
	b.wall("z", z0, z1, x0, 0, 2.9, 0.2, "wallpaper", ext, [], true, IN, OUT)
	b.wall("z", z0, z1, x1, 0, 2.9, 0.2, ext, "wallpaper", [], true, OUT, IN)
	window_frame(b, "x", z1, -107.4, 1.5, 1.0, 2.2)
	window_frame(b, "x", z1, -100.6, 1.3, 1.0, 2.2)
	# Vorhaenge innen vor den Fenstern (Blick von aussen bleibt dunkel)
	b.plate(Vector3(-107.4, 1.6, z1 - 0.13), "nz", 1.6, 1.3, "t:curtain", Rect2(0, 0, 6, 1))
	b.plate(Vector3(-100.6, 1.6, z1 - 0.13), "nz", 1.4, 1.3, "t:curtain", Rect2(0, 0, 5, 1))
	var keep := b.layers
	b.layers = OUT
	b.plate(Vector3(-107.4, 1.6, z1 - 0.12), "pz", 1.5, 1.2, "t:window_dark")
	b.plate(Vector3(-100.6, 1.6, z1 - 0.12), "pz", 1.3, 1.2, "t:window_dark")
	b.gable(Vector3(x0 - 0.1, 2.9, z0 - 0.1), Vector3(x1 + 0.1, 2.9, z1 + 0.1), 2.2, "x", "roof_dark", ext, 0.5)
	b.box(Vector3(-101.5, 3.4, 33.6), Vector3(-100.9, 5.9, 34.2), "brick_dark", false)
	b.box(Vector3(x0 - 0.15, -0.05, z0 - 0.15), Vector3(x1 + 0.15, 0.25, z1 + 0.15), {"all": "concrete", "ny": "", "py": ""}, false)
	# Stufen, Vordach, Hausnummer, Namensschild
	b.box(Vector3(HOUSE_X - 0.9, 0, z1 + 0.1), Vector3(HOUSE_X + 0.9, f * 0.5, z1 + 1.5), "concrete", true)
	b.box(Vector3(HOUSE_X - 0.9, f * 0.5, z1 + 0.1), Vector3(HOUSE_X + 0.9, f, z1 + 1.0), "concrete", true)
	b.box(Vector3(HOUSE_X - 1.1, 2.45, z1 + 0.1), Vector3(HOUSE_X + 1.1, 2.55, z1 + 1.3), "roof_dark", false)
	b.plate(Vector3(HOUSE_X + 0.85, 1.75, z1 + 0.115), "pz", 0.28, 0.28, "t:sign_17")
	b.plate(Vector3(HOUSE_X + 0.85, 1.35, z1 + 0.115), "pz", 0.36, 0.09, "t:sign_mercer")
	b.box(Vector3(HOUSE_X - 0.6, -0.02, z1 + 1.5), Vector3(HOUSE_X + 0.6, 0.04, 43.0), "sidewalk", false, "ny")
	# Briefkasten am Gehweg
	b.box(Vector3(HOUSE_X + 1.3, 0, 42.4), Vector3(HOUSE_X + 1.38, 1.05, 42.48), "wood_dark", false)
	b.box(Vector3(HOUSE_X + 1.14, 1.05, 42.3), Vector3(HOUSE_X + 1.54, 1.3, 42.58), "metal_dark", true)
	b.plate(Vector3(HOUSE_X + 1.34, 1.17, 42.585), "pz", 0.34, 0.085, "t:sign_mercer")
	b.layers = keep
	# Boden + Decke
	b.box(Vector3(x0, 0, z0), Vector3(x1, f, z1), {"all": "wood_floor", "ny": ""}, true)
	b.box(Vector3(x0, ch, z0), Vector3(x1, ch + 0.2, z1), "ceiling_house", false)
	# Grundriss: Flur x -105..-103 (ganze Tiefe). Westen: Wohnzimmer (sued) + Johns Zimmer (nord).
	# Osten: Kueche (sued) + Elternschlafzimmer (nord).
	var wp := "wallpaper"
	b.wall("z", 33.4, z1 - 0.1, -105.1, f, ch, 0.14, wp, "wallpaper2", [{"at": 36.8, "w": 1.6, "y0": f, "y1": f + 2.1}], true)
	b.wall("z", z0 + 0.1, 33.4, -105.1, f, ch, 0.14, wp, wp, [{"at": 32.0, "w": 0.95, "y0": f, "y1": f + 2.05}], true)
	b.wall("z", 33.4, z1 - 0.1, -102.9, f, ch, 0.14, "wallpaper2", wp, [{"at": 36.2, "w": 0.95, "y0": f, "y1": f + 2.05}], true)
	b.wall("z", z0 + 0.1, 33.4, -102.9, f, ch, 0.14, "wallpaper2", wp, [{"at": 32.0, "w": 0.95, "y0": f, "y1": f + 2.05}], true)
	b.wall("x", x0 + 0.1, -105.1, 33.4, f, ch, 0.14, "wallpaper2", wp, [], true)
	b.wall("x", -102.9, x1 - 0.1, 33.4, f, ch, 0.14, "wallpaper2", "wallpaper2", [], true)
	# Bodenbelaege
	b.plate(Vector3(-107.5, f + 0.012, 36.15), "py", 4.6, 5.3, "carpet", Rect2(0, 0, 2.3, 2.6))
	b.plate(Vector3(-100.5, f + 0.012, 36.15), "py", 4.6, 5.3, "tiles", Rect2(0, 0, 3, 3.5))
	b.plate(Vector3(-100.5, f + 0.012, 31.75), "py", 4.6, 3.1, "carpet_red", Rect2(0, 0, 2.3, 1.5))
	b.plate(Vector3(-107.5, f + 0.012, 31.75), "py", 4.6, 3.1, "carpet", Rect2(0, 0, 2.3, 1.5))
	b.plate(Vector3(-104.0, f + 0.013, 37.4), "py", 0.9, 1.6, "carpet_red", Rect2(0, 0, 0.5, 0.8))
	# Flur: Garderobe, Schuhregal, Bild
	b.box(Vector3(-103.3, f, 37.3), Vector3(-102.97, f + 0.5, 38.5), "wood_dark", true)
	b.box(Vector3(-103.05, f + 1.6, 37.3), Vector3(-102.97, f + 1.7, 38.5), "wood_dark", false)
	b.plate(Vector3(-105.02, f + 1.5, 34.7), "px", 0.5, 0.65, "t:photo_family")
	b.plate(Vector3(-104.0, f + 1.5, z0 + 0.115), "pz", 0.7, 0.5, "t:photo_swing")
	# Kueche
	b.box(Vector3(-99.0, f, 33.6), Vector3(-98.2, f + 0.9, 38.6), {"all": "wood", "py": "tiles"}, true)
	b.box(Vector3(-102.7, f, 33.5), Vector3(-101.4, f + 0.76, 34.3), "desk", true)
	b.commit()
	# Tueren
	var fd := Door.make(self, Vector3(HOUSE_X - 0.5, f, z1), 0.0, "door_front", "door_int_dark", 1.0, 2.05, IN | OUT, 0.06)
	fd.open_angle = 100.0
	fd.snd_locked = "door_rattle"
	doors["front"] = fd
	var bd := Door.make(self, Vector3(-102.9, f, 31.525), -90.0, "door_int", "door_int", 0.95, 2.05, IN)
	bd.open_angle = 95.0
	doors["bedroom"] = bd
	var jd := Door.make(self, Vector3(-105.1, f, 32.475), 90.0, "door_int", "door_int", 0.95, 2.05, IN)
	jd.locked = true
	doors["john"] = jd
	var kd := Door.make(self, Vector3(-102.9, f, 35.725), -90.0, "door_int", "door_int", 0.95, 2.05, IN)
	kd.open_angle = 80.0
	doors["kitchen"] = kd
	add_zone("house", Vector3(x0, -1, z0), Vector3(x1, 4, z1 + 0.1))
	anchors["bed_door"] = Vector3(-102.9, f, 32.0)
	anchors["hall_in"] = Vector3(HOUSE_X, f, 37.6)
	anchors["bed_view"] = Vector3(-101.9, f, 32.0)
	anchors["mirror"] = Vector3(-100.6, f + 1.3, z0 + 0.168)
	# Moebel
	Props.spawn(self, "home/Sofa.glb", Vector3(-109.2, f, 36.0), 90.0, 1.0, {"layers": IN, "col": true, "surf": "carpet"})
	var tv := Props.spawn(self, "home/crt_tv.glb", Vector3(-105.75, f + 0.5, 34.6), -60.0, 1.0, {"layers": IN})
	nodes["tv"] = tv
	var tvb := Build.object(self, "tvstand", IN)
	tvb.box(Vector3(-106.2, f, 34.1), Vector3(-105.3, f + 0.5, 35.1), "wood_dark", true)
	tvb.commit()
	lights["tv"] = Props.omni(self, Vector3(-106.3, f + 0.9, 35.0), Color(0.55, 0.7, 1.0), 0.0, 5.5, IN)
	Props.spawn(self, "home/Fridge_Old.glb", Vector3(-98.75, f, 33.95), -90.0, 1.0, {"layers": IN, "col": true})
	Props.spawn(self, "home/rotary_phone.glb", Vector3(-103.12, f + 0.5, 37.9), 90.0, 1.0, {"layers": IN})
	_bedroom(f)
	# Aussenlicht an der Tuer
	lights["porch"] = Props.omni(self, Vector3(HOUSE_X, 2.3, z1 + 0.7), Color(1.0, 0.78, 0.5), 1.1, 5.5, OUT)
	nodes["porch_glow"] = Props.glow(self, Vector3(HOUSE_X, 2.32, z1 + 0.35), 0.9, Color(1.0, 0.75, 0.45))
	lights["hall"] = Props.omni(self, Vector3(HOUSE_X, f + 2.2, 35.5), Color(1.0, 0.8, 0.55), 0.0, 6.0, IN)
	lights["hall_door"] = Props.omni(self, Vector3(HOUSE_X, f + 1.6, 38.3), Color(1.0, 0.7, 0.4), 0.35, 3.2, IN)
	# Garten: Hecke links/rechts, Baum
	var g := Build.new(self, "garden17", OUT)
	g.box(Vector3(-110.6, 0, 39.2), Vector3(-110.0, 1.5, 43.0), "hedge", true)
	g.box(Vector3(-98.0, 0, 39.2), Vector3(-97.4, 1.5, 43.0), "hedge", true)
	g.commit()
	tree(Vector3(-107.6, 0, 41.2), 4, 1.15)

func _bedroom(f: float) -> void:
	# Elternschlafzimmer: x -102.83..-98.1, z 30.1..33.33. Bett an der Ostwand, Spiegel an der Nordwand.
	var b := Build.new(self, "bedroom", IN)
	b.tess = 1.2
	# Bett (Kopfende Osten)
	b.box(Vector3(-100.6, f, 31.0), Vector3(-98.25, f + 0.32, 32.9), "wood_dark", true)
	b.box(Vector3(-100.55, f + 0.32, 31.05), Vector3(-98.4, f + 0.5, 32.85), "mattress", false)
	b.box(Vector3(-98.4, f, 30.95), Vector3(-98.2, f + 1.15, 32.95), "wood_dark", false)
	b.box(Vector3(-98.95, f + 0.5, 31.15), Vector3(-98.42, f + 0.6, 31.85), "pillow", false)
	b.box(Vector3(-98.95, f + 0.5, 32.05), Vector3(-98.42, f + 0.6, 32.75), "pillow", false)
	# Decke mit zwei Koerperformen
	b.box(Vector3(-100.58, f + 0.5, 31.03), Vector3(-99.15, f + 0.56, 32.87), "blanket", false)
	for cz in [31.5, 32.4]:
		b.box(Vector3(-100.45, f + 0.56, cz - 0.38), Vector3(-99.2, f + 0.78, cz + 0.38), "blanket", false)
		b.box(Vector3(-100.3, f + 0.78, cz - 0.2), Vector3(-99.4, f + 0.84, cz + 0.2), "blanket", false)
	# Nachttische
	for nz in [30.55, 33.0]:
		b.box(Vector3(-98.75, f, nz - 0.22), Vector3(-98.25, f + 0.5, nz + 0.22), "wood", true)
	# Kleiderschrank an der Suedwand
	b.box(Vector3(-102.3, f, 32.75), Vector3(-100.9, f + 2.0, 33.3), {"all": "wood_dark", "nz": "t:door_int_dark"}, true)
	# Spiegelrahmen an der Nordwand
	b.box(Vector3(-101.15, f + 0.55, 30.1), Vector3(-100.05, f + 2.05, 30.16), "wood_dark", false)
	b.plate(Vector3(-102.2, f + 1.5, 30.115), "pz", 0.5, 0.65, "t:photo_family")
	b.commit()
	lights["bed_lamp"] = Props.omni(self, Vector3(-98.6, f + 0.85, 30.6), Color(1.0, 0.72, 0.4), 0.0, 4.5, IN)
	nodes["bed_glow"] = Props.glow(self, Vector3(-98.6, f + 0.72, 30.6), 0.5, Color(1.0, 0.7, 0.4))
	nodes["bed_glow"].visible = false
	var lb := Build.object(self, "bedlamp", IN)
	lb.cyl(Vector3(-98.6, f + 0.5, 30.6), 0.04, 0.14, 6, "metal_dark")
	lb.cyl(Vector3(-98.6, f + 0.64, 30.6), 0.13, 0.17, 6, "fabric", false, 0.08)
	lb.commit()
	anchors["bed_heads"] = Vector3(-98.7, f + 0.62, 31.95)

# --- Strassenmoebel ---------------------------------------------------------

func street_lamp(pos: Vector3, yaw: float, on := true) -> Dictionary:
	Build.mark("streetlamp", {"p": Build.rec_v(pos), "yaw": yaw, "on": on})
	var n := Props.spawn(self, "street/lamp.glb", pos, yaw, 0.82, {"col": false})
	var body := Build.object(self, "lampcol", OUT)
	body.collide(pos + Vector3(-0.12, 0, -0.12), pos + Vector3(0.12, 3, 0.12), "metal")
	var head := pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 6.05, 2.1)
	var l := Props.omni(self, head + Vector3(0, -0.5, 0), Color(1.0, 0.6, 0.26), 2.2 if on else 0.0, 14.0, OUT, 1.3)
	var g := Props.glow(self, head + Vector3(0, -0.15, 0), 2.6, Color(1.0, 0.62, 0.28))
	g.visible = on
	var d := {"pos": head, "light": l, "glow": g, "on": on, "node": n, "base": pos}
	lamps.append(d)
	Build.unmark()
	return d

func car(file: String, pos: Vector3, yaw: float, opts := {}) -> Node3D:
	Build.mark("car", {"file": file, "p": Build.rec_v(pos), "yaw": yaw})
	var o := {"col": true, "surf": "metal"}
	o.merge(opts, true)
	var n := Props.spawn(self, file, pos, yaw, o.get("scale", 1.0), o)
	Build.unmark()
	return n

func _street_props() -> void:
	# Laternen: Schulstrasse Ostseite, Birkenweg abwechselnd. Die vor Nr. 17 ist kaputt.
	for lz in [-12.0, 12.0, 30.0]:
		street_lamp(Vector3(-37.4, 0.08, lz), -90.0)
	street_lamp(Vector3(-45.0, 0.08, 62.0), 90.0)
	for lx in [-56.0, -78.0]:
		street_lamp(Vector3(lx, 0.08, 43.6), 0.0)
	nodes["lamp17"] = street_lamp(Vector3(-99.0, 0.08, 43.6), 0.0, false)
	street_lamp(Vector3(-123.0, 0.08, 43.6), 0.0)
	for lx in [-66.0, -90.0, -113.0]:
		street_lamp(Vector3(lx, 0.08, 52.4), 180.0)
	# Autos
	car("veh/station_wagon.glb", Vector3(-39.2, 0, 2.0), 0.0)
	car("veh/hatchback.glb", Vector3(-43.0, 0, 31.0), 180.0)
	car("veh/abandoned_sedan.glb", Vector3(-63.0, 0, 46.2), 90.0)
	car("veh/rusted_pickup_truck.glb", Vector3(-83.0, 0, 55.5), 0.0)
	car("veh/hatchback.glb", Vector3(-118.0, 0, 49.9), -90.0, {"tint": Color(0.6, 0.7, 0.9)})
	nodes["van"] = car("veh/station_wagon.glb", Vector3(-94.5, 0, 49.8), -90.0, {"tint": Color(0.13, 0.13, 0.15), "unique": true})
	anchors["van"] = Vector3(-94.5, 0, 49.8)
	# Schilder, Hydrant, Muell, Sperre
	Props.spawn(self, "street/fire_hydrant.glb", Vector3(-45.2, 0.08, 41.0), 0.0, 1.0, {"col": true})
	nodes["barricade"] = Props.spawn(self, "street/road_closed_barricade.glb", Vector3(-28.5, 0, 48.0), 90.0, 1.0, {"col": true})
	nodes["barricade_n"] = Props.spawn(self, "street/road_closed_barricade.glb", Vector3(-41.0, 0, -37.0), 0.0, 1.0, {"col": true})
	for t in [Vector3(-45.3, 0.08, -3.5), Vector3(-76.0, 0.08, 44.3), Vector3(-108.6, 0.08, 52.5), Vector3(-45.4, 0.08, 22.0)]:
		Props.spawn(self, "misc/trashcan.fbx", t, rnd.randf_range(0, 360), 0.42, {"col": true, "tex": "trashcan"})
	var s := Build.new(self, "signs", OUT)
	s.box(Vector3(-45.3, 0, 44.4), Vector3(-45.24, 2.7, 44.46), "metal", true)
	s.plate(Vector3(-45.8, 2.5, 44.47), "pz", 1.0, 0.25, "t:sign_birkenweg")
	s.plate(Vector3(-45.8, 2.5, 44.39), "nz", 1.0, 0.25, "t:sign_birkenweg")
	s.plate(Vector3(-45.23, 2.5, 43.9), "px", 1.0, 0.25, "t:sign_schulstr")
	s.plate(Vector3(-45.31, 2.5, 43.9), "nx", 1.0, 0.25, "t:sign_schulstr")
	s.box(Vector3(-37.2, 0, 54.0), Vector3(-37.14, 2.4, 54.06), "metal", true)
	s.plate(Vector3(-37.17, 2.2, 53.98), "nz", 0.55, 0.3, "t:sign_dead")
	s.commit()
	anchors["dog"] = Vector3(-70.0, 0.5, 30.0)
	# Passantin: wartet verdeckt hinter dem Eckhaus, kommt um die Ecke und geht auf der
	# Bordsteinseite des Gehwegs nach Norden - an Schild, Hydrant und Muelltonnen vorbei.
	anchors["passerby_start"] = Vector3(-53.5, 0.08, 44.4)
	anchors["passerby_c1"] = Vector3(-46.3, 0.08, 44.2)
	anchors["passerby_c2"] = Vector3(-44.5, 0.08, 42.3)
	anchors["passerby_spot"] = Vector3(-44.5, 0.08, 31.0)
	anchors["passerby_end"] = Vector3(-44.5, 0.08, -38.0)
