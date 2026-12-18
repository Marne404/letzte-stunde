class_name WorldSets
extends RefCounted
# Schauplaetze ausserhalb der Stadt: Erinnerungen, die Leere, die Rakete, die Spiegel-Kabine.

const MEM := Vector3(500, 0, 0)
const HALLM := Vector3(540, 0, 0)
const VOID := Vector3(600, 0, 0)
const ROCKET := Vector3(1000, 0, 0)
const BOOTH := Vector3(0, -60, 0)
const L_BOOTH := 4

static func build(w: World) -> void:
	_memory(w)
	_hall_memory(w)
	_void(w)
	_rocket(w)
	_mirror(w)

# Schaukel mit beweglichen Sitzen
static func swing_set(w: World, pos: Vector3, yaw: float, layers: int, mat := "metal_dark") -> Array:
	var root := Node3D.new()
	w.add_child(root)
	root.position = pos
	root.rotation_degrees.y = yaw
	var b := Build.object(root, "frame", layers)
	var hgt := 2.35
	b.box(Vector3(-1.7, hgt, -0.04), Vector3(1.7, hgt + 0.08, 0.04), mat, false)
	for sx in [-1.7, 1.7]:
		for sz in [-1.0, 1.0]:
			b.beam(Vector3(sx, 0, sz), Vector3(sx, hgt + 0.04, 0), 0.035, mat)
	b.collide(Vector3(-1.75, 0, -0.15), Vector3(-1.65, hgt, 0.15), "metal")
	b.collide(Vector3(1.65, 0, -0.15), Vector3(1.75, hgt, 0.15), "metal")
	b.commit()
	var out := []
	for sx in [-0.75, 0.75]:
		var pivot := Node3D.new()
		root.add_child(pivot)
		pivot.position = Vector3(sx, hgt, 0)
		var s := Build.object(pivot, "seat", layers)
		s.box(Vector3(-0.24, -1.9, -0.09), Vector3(0.24, -1.86, 0.09), "planks", false)
		s.box(Vector3(-0.235, -1.9, -0.008), Vector3(-0.22, 0, 0.008), "metal", false)
		s.box(Vector3(0.22, -1.9, -0.008), Vector3(0.235, 0, 0.008), "metal", false)
		s.commit()
		var d := {"pivot": pivot, "amp": 0.0, "speed": 2.2, "phase": sx * 2.0, "root": root}
		w.swings.append(d)
		out.append(d)
	return out

static func _memory(w: World) -> void:
	var o := MEM
	var b := Build.new(w, "memory", 1)
	b.origin = o
	b.tess = 4.0
	b.box(Vector3(-40, -0.5, -40), Vector3(40, 0, 40), {"all": "grass_mem", "ny": ""}, true)
	b.box(Vector3(-2.5, 0, -1.5), Vector3(2.5, 0.02, 14), "gravel", false, "ny")
	# Sandkasten
	b.box(Vector3(5, 0, 2), Vector3(9, 0.03, 6), "dirt", false, "ny")
	for e in [[5.0, 2.0, 9.0, 2.15], [5.0, 5.85, 9.0, 6.0], [5.0, 2.0, 5.15, 6.0], [8.85, 2.0, 9.0, 6.0]]:
		b.box(Vector3(e[0], 0, e[1]), Vector3(e[2], 0.22, e[3]), "planks", false)
	# Zaun ringsum
	b.box(Vector3(-16, 0, -16.1), Vector3(16, 1.2, -16), "fence", true)
	b.box(Vector3(-16.1, 0, -16), Vector3(-16, 1.2, 16), "fence", true)
	b.box(Vector3(16, 0, -16), Vector3(16.1, 1.2, 16), "fence", true)
	b.box(Vector3(-16, 0, 16), Vector3(-3, 1.2, 16.1), "fence", true)
	b.box(Vector3(3, 0, 16), Vector3(16, 1.2, 16.1), "fence", true)
	# Bank
	b.box(Vector3(-7.2, 0.42, 3.0), Vector3(-5.0, 0.48, 3.5), "planks", false)
	b.box(Vector3(-7.2, 0.48, 3.44), Vector3(-5.0, 0.95, 3.5), "planks", false)
	b.box(Vector3(-7.1, 0, 3.05), Vector3(-7.0, 0.42, 3.45), "concrete", false)
	b.box(Vector3(-5.2, 0, 3.05), Vector3(-5.1, 0.42, 3.45), "concrete", false)
	b.collide(Vector3(-7.2, 0, 3.0), Vector3(-5.0, 0.95, 3.5), "wood")
	# Laternenpfahl mit Zettel
	b.box(Vector3(3.4, 0, 8.0), Vector3(3.56, 4.2, 8.16), "metal_dark", true)
	b.origin = Vector3.ZERO
	b.commit()
	var pl := Build.object(w, "mem_poster", 1)
	pl.plate(o + Vector3(3.48, 1.55, 8.175), "pz", 0.42, 0.56, "t:missing")
	pl.commit()
	pl.root.visible = false
	w.nodes["mem_poster"] = pl.root
	w.nodes["mem_swings"] = swing_set(w, o + Vector3(0, 0, -6), 0.0, 1)
	var pg := Props.spawn(w, "play/playground.glb", o + Vector3(-9.0, 0, -9.0), 0.0, 0.8, {})
	w.nodes["mem_playground"] = pg
	var summer := Node3D.new()
	var winter := Node3D.new()
	w.add_child(summer)
	w.add_child(winter)
	w.nodes["mem_summer"] = summer
	w.nodes["mem_winter"] = winter
	winter.visible = false
	var spots := [[-12, -13, 1], [-4, -14, 4], [6, -13.5, 2], [13, -11, 5], [-13.5, 2, 3], [13.5, 5, 6], [-11, 12, 2], [10, 13, 4], [-19, -6, 5], [20, -2, 1], [0, -21, 3], [-8, 21, 6], [9, 22, 1]]
	for s in spots:
		var p: Vector3 = o + Vector3(s[0], 0.3, s[1])
		Props.spawn(summer, "nature/tree0%d.glb" % s[2], p, w.rnd.randf_range(0, 360), 2.0, {"cut": true, "tex": "nature/tree0%d_summer" % s[2], "tint": Color(1.15, 1.2, 0.9)})
		Props.spawn(winter, "nature/tree0%d_winter.glb" % s[2], p, w.rnd.randf_range(0, 360), 2.0, {"cut": true, "tex": "nature/tree0%d_winter" % s[2]})
	for k in 14:
		var gp: Vector3 = o + Vector3(w.rnd.randf_range(-15, 15), 0, w.rnd.randf_range(-15, 15))
		if abs(gp.x - o.x) < 3.0:
			continue
		Props.spawn(summer, "nature/grass_bush.glb", gp, w.rnd.randf_range(0, 360), 1.2, {"cut": true, "tex": "nature/grass_bush_summer", "tint": Color(1.2, 1.3, 0.9)})
	w.add_zone("memory", o + Vector3(-45, -2, -45), o + Vector3(45, 20, 45))
	w.anchors["mem_start"] = o + Vector3(0, 0, 12)
	w.anchors["mem_swing"] = o + Vector3(-0.75, 0, -6)
	w.anchors["mem_poster"] = o + Vector3(3.48, 1.55, 8.3)

# Naechtlicher Flur vor dem Arbeitszimmer des Vaters
static func _hall_memory(w: World) -> void:
	var o := HALLM
	var b := Build.new(w, "hallmem", 2)
	b.origin = o
	b.tess = 1.4
	b.box(Vector3(-0.9, -0.2, -8.0), Vector3(0.9, 0, 1.5), "wood_floor", true)
	b.box(Vector3(-0.9, 2.5, -8.0), Vector3(0.9, 2.7, 1.5), "ceiling_house", false)
	b.wall("z", -8.0, 1.5, -0.95, 0, 2.5, 0.1, "wallpaper2", "black", [], true)
	b.wall("z", -8.0, 1.5, 0.95, 0, 2.5, 0.1, "black", "wallpaper2", [], true)
	b.wall("x", -0.9, 0.9, 1.55, 0, 2.5, 0.1, "black", "wallpaper2", [], true)
	b.wall("x", -0.9, 0.9, -8.0, 0, 2.5, 0.1, "wallpaper2", "black", [{"at": 0.0, "w": 0.95, "y0": 0.0, "y1": 2.05}], true)
	b.plate(Vector3(-0.89, 1.5, -3.0), "px", 0.5, 0.65, "t:photo_swing")
	b.plate(Vector3(0.89, 1.5, -5.2), "nx", 0.6, 0.45, "t:poster_arche")
	# helles Zimmer hinter der Tuer
	b.box(Vector3(-2.5, -0.2, -12.0), Vector3(2.5, 0, -8.05), "u:white", true)
	b.plate(Vector3(0, 1.4, -11.5), "pz", 5.0, 3.2, "u:white", null, Color(1.0, 0.9, 0.7))
	b.plate(Vector3(-2.4, 1.4, -10.0), "px", 4.0, 3.2, "u:white", null, Color(0.9, 0.8, 0.6))
	b.plate(Vector3(2.4, 1.4, -10.0), "nx", 4.0, 3.2, "u:white", null, Color(0.9, 0.8, 0.6))
	b.plate(Vector3(0, 2.72, -10.0), "ny", 5.0, 4.0, "u:white", null, Color(0.95, 0.85, 0.65))
	b.box(Vector3(-0.42, 0.0, -7.955), Vector3(0.42, 0.012, -7.9), "u:white", false, "", Color(1.0, 0.8, 0.5))
	b.collide(Vector3(-0.9, 0, -8.6), Vector3(0.9, 2.5, -8.4), "wood")
	b.origin = Vector3.ZERO
	b.commit()
	var d := Door.make(w, o + Vector3(-0.475, 0, -8.0), 0.0, "door_int_dark", "door_int_dark", 0.95, 2.05, 2)
	d.locked = true
	d.label_locked = ""
	d.open_angle = 92.0
	w.doors["study"] = d
	w.nodes["study_slit"] = Props.glow(w, o + Vector3(0, 0.02, -7.88), 0.5, Color(0.7, 0.5, 0.25))
	w.lights["study_slit"] = Props.omni(w, o + Vector3(0, 0.2, -7.4), Color(1.0, 0.7, 0.4), 0.8, 4.0, 2)
	w.lights["hallm_moon"] = Props.omni(w, o + Vector3(0, 2.2, -1.5), Color(0.45, 0.55, 0.9), 0.55, 7.0, 2)
	w.lights["study_room"] = Props.omni(w, o + Vector3(0, 1.6, -8.6), Color(1.0, 0.8, 0.55), 0.0, 9.0, 2)
	w.add_zone("memory_night", o + Vector3(-3, -2, -13), o + Vector3(3, 5, 2))
	w.anchors["hallm_start"] = o + Vector3(0, 0, 0.6)
	w.anchors["hallm_door"] = o + Vector3(0, 0, -7.0)
	w.anchors["hallm_father"] = o + Vector3(0, 0, -8.9)

static func _void(w: World) -> void:
	var o := VOID
	var b := Build.new(w, "void", 1)
	b.origin = o
	b.tess = 6.0
	b.box(Vector3(-60, -0.3, -60), Vector3(60, 0, 60), {"all": "", "py": "void_grid"}, true)
	b.origin = Vector3.ZERO
	b.commit()
	w.nodes["void_swings"] = swing_set(w, o + Vector3(0, 0, -9), 0.0, 1, "white")
	# Bruchstuecke der Erinnerung: eine Tuer ohne Haus, eine Laterne, ein Pult
	var f := Build.new(w, "void_bits", 1)
	f.origin = o
	f.box(Vector3(-7.6, 0, -3.0), Vector3(-7.5, 2.2, -2.9), "u:white", false)
	f.box(Vector3(-6.5, 0, -3.0), Vector3(-6.4, 2.2, -2.9), "u:white", false)
	f.box(Vector3(-7.6, 2.1, -3.0), Vector3(-6.4, 2.2, -2.9), "u:white", false)
	f.plate(Vector3(-7.0, 1.05, -2.95), "pz", 1.0, 2.05, "t:door_front")
	w.desk(f, 6.0, -1.0)
	f.origin = Vector3.ZERO
	f.commit()
	w.lights["void"] = Props.omni(w, o + Vector3(0, 3.5, -8.5), Color(0.8, 1.0, 0.9), 1.6, 12.0, 1)
	w.add_zone("void", o + Vector3(-65, -2, -65), o + Vector3(65, 30, 65))
	w.anchors["void_start"] = o + Vector3(0, 0, 6)
	w.anchors["void_swing"] = o + Vector3(0.75, 0, -9)
	w.anchors["void_john"] = o + Vector3(-0.75, 0, -9)

static func _rocket(w: World) -> void:
	var o := ROCKET
	var L := 2
	var b := Build.new(w, "rocket", L)
	b.origin = o
	b.tess = 2.0
	b.box(Vector3(-6, -0.3, -8), Vector3(6, 0, 9), "hull_floor", true)
	b.box(Vector3(-6, 4.0, -8), Vector3(6, 4.3, 9), "hull", false)
	b.wall("z", -8.0, 9.0, -6.05, 0, 4.0, 0.1, "hull", "black", [], true)
	b.wall("z", -8.0, 9.0, 6.05, 0, 4.0, 0.1, "black", "hull", [], true)
	b.wall("x", -6.0, 6.0, 9.05, 0, 4.0, 0.1, "black", "hull", [], true)
	b.wall("x", -6.0, 6.0, -8.05, 0, 4.0, 0.1, "hull", "black", [{"at": 0.0, "w": 8.0, "y0": 0.9, "y1": 3.4}], true)
	b.collide(Vector3(-4, 0, -8.2), Vector3(4, 4, -8.0), "glass")
	# Fensterrahmen
	for fx in [-4.0, -1.33, 1.33, 4.0]:
		b.box(Vector3(fx - 0.06, 0.9, -8.12), Vector3(fx + 0.06, 3.4, -7.98), "metal_dark", false)
	# Rippen
	for rz in [-4.0, 0.0, 4.0, 8.0]:
		b.box(Vector3(-6.0, 0, rz - 0.12), Vector3(-5.8, 4.0, rz + 0.12), "metal_dark", false)
		b.box(Vector3(5.8, 0, rz - 0.12), Vector3(6.0, 4.0, rz + 0.12), "metal_dark", false)
		b.box(Vector3(-6.0, 3.8, rz - 0.12), Vector3(6.0, 4.0, rz + 0.12), "metal_dark", false)
	# Tanks
	var names := ["a", "b"]
	var i := 0
	for tx in [-2.6, 2.6]:
		b.cyl(Vector3(tx, 0, -2.5), 0.85, 0.5, 10, "metal_dark", true)
		b.cyl(Vector3(tx, 2.6, -2.5), 0.85, 0.5, 10, "metal_dark", false)
		b.box(Vector3(tx - 0.06, 3.1, -2.56), Vector3(tx + 0.06, 4.0, -2.44), "metal_dark", false)
		b.collide(Vector3(tx - 0.8, 0, -3.3), Vector3(tx + 0.8, 3.1, -1.7), "glass")
		b.plate(Vector3(tx, 0.28, -1.64), "pz", 1.0, 0.25, "u:label_" + names[i])
		i += 1
	# Bildschirme
	b.plate(Vector3(-5.93, 1.9, -5.0), "px", 1.9, 1.3, "u:screen_a")
	b.plate(Vector3(-5.93, 1.9, 2.0), "px", 1.9, 1.3, "u:screen_c")
	b.plate(Vector3(5.93, 1.9, -5.0), "nx", 1.9, 1.3, "u:screen_d")
	b.plate(Vector3(5.93, 1.9, 2.0), "nx", 1.9, 1.3, "u:screen_b")
	# Konsole
	b.box(Vector3(-0.9, 0, 1.2), Vector3(0.9, 0.95, 1.9), {"all": "metal_dark", "py": "hull"}, true)
	b.origin = Vector3.ZERO
	b.commit()
	# Glas + Gehirne (eigene Objekte, damit sie pulsieren koennen)
	i = 0
	for tx in [-2.6, 2.6]:
		var g := Build.object(w, "tank_" + names[i], L)
		g.cyl(o + Vector3(tx, 0.5, -2.5), 0.8, 2.1, 10, "a:tank_glass", false, -1.0, false, Color(0.2, 0.42, 0.4))
		g.commit()
		var br := Props.glow(w, o + Vector3(tx, 1.6, -2.5), 0.62, Color(1.0, 0.8, 0.78))
		(br.material_override as ShaderMaterial).set_shader_parameter("tex", Mats.tex("brain_sprite"))
		br.layers = L
		w.nodes["brain_" + names[i]] = br
		w.lights["tank_" + names[i]] = Props.omni(w, o + Vector3(tx, 1.6, -1.6), Color(0.4, 1.0, 0.85) if i == 1 else Color(1.0, 0.45, 0.35), 0.9, 4.5, L)
		i += 1
	var cs := Build.object(w, "console_screen", L)
	cs.plate(o + Vector3(0, 0.96, 1.55), "py", 1.5, 0.55, "u:screen_b2")
	cs.commit()
	w.nodes["console"] = cs.root
	# Erde vor dem Fenster: eine Kugel, nur noch Wasser und Wolken
	var e := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 26.0
	sph.height = 52.0
	sph.radial_segments = 20
	sph.rings = 10
	e.mesh = sph
	var em := ShaderMaterial.new()
	em.shader = preload("res://shaders/planet.gdshader")
	em.set_shader_parameter("tex", Mats.tex("earth"))
	e.material_override = em
	e.layers = 1 | 2
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(e)
	e.position = o + Vector3(14, -16, -74)
	e.rotation_degrees = Vector3(18, 0, -12)
	w.nodes["earth"] = e
	w.lights["rocket_a"] = Props.omni(w, o + Vector3(0, 3.6, 4.0), Color(0.6, 0.8, 1.0), 0.7, 9.0, L)
	w.lights["rocket_w"] = Props.omni(w, o + Vector3(0, 2.2, -6.8), Color(0.5, 0.7, 1.0), 0.8, 7.0, L)
	w.add_zone("rocket", o + Vector3(-8, -2, -10), o + Vector3(8, 6, 11))
	w.anchors["rocket_start"] = o + Vector3(0, 0, 7.0)
	w.anchors["rocket_father"] = o + Vector3(0, 0, -6.6)
	w.anchors["rocket_console"] = o + Vector3(0, 0, 2.6)

# Spiegel im Schlafzimmer: zweite Kamera schaut in eine Kabine mit dem Spiegelbild.
static func _mirror(w: World) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(150, 210)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.msaa_3d = Viewport.MSAA_DISABLED
	w.add_child(vp)
	var cam := Camera3D.new()
	cam.cull_mask = L_BOOTH
	cam.fov = 40.0
	cam.near = 0.1
	cam.far = 30.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.014, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.33, 0.45)
	env.ambient_light_energy = 0.5
	cam.environment = env
	vp.add_child(cam)
	cam.global_position = BOOTH + Vector3(0, 1.5, 1.5)
	w.nodes["mirror_vp"] = vp
	w.nodes["mirror_cam"] = cam
	w.nodes["mirror_env"] = env
	w.lights["booth"] = Props.omni(w, BOOTH + Vector3(1.6, 1.3, 0.9), Color(1.0, 0.72, 0.45), 1.5, 6.0, L_BOOTH)
	# Rueckwand der Kabine (dunkle Tapete), damit das Spiegelbild nicht im Nichts steht
	var bb := Build.object(w, "booth", L_BOOTH)
	bb.plate(BOOTH + Vector3(0, 1.4, -3.2), "pz", 7.0, 3.0, "wallpaper2", Rect2(0, 0, 4.6, 2), Color(0.16, 0.16, 0.2))
	bb.commit()
	var m := Build.object(w, "mirror", 2)
	var mp: Vector3 = w.anchors["mirror"]
	m.plate(mp, "pz", 1.0, 1.4, "white", Rect2(0, 0, 1, 1))
	m.commit()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/mirror.gdshader")
	sm.set_shader_parameter("view", vp.get_texture())
	for c in m.root.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = sm
	w.nodes["mirror_mat"] = sm
	w.nodes["mirror"] = m.root
