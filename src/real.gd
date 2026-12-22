class_name Real
extends RefCounted
# Realistische Fassung: dieselbe Welt (Masse, Kollisionen, Ablauf) mit Foto-Texturen, echten Modellen und
# vorberechnetem Licht. Gebaut wird sie mit tools/real (Blender), hier wird nur geladen und umgeschaltet.

const DIR := "res://assets/real/"
const LAYER := 256                 # eigene Renderebene der gebackenen Welt: nur bewegliches Licht trifft sie
static var on := false
static var built := false
static var building := false       # World baut gerade: alles Entstehende gehoert zur festen Kulisse
static var psx_meshes: Array = []  # [MeshInstance3D, Gruppenname]
static var psx_props: Array = []   # Node3D
static var cat := {}
static var zones := {}             # name -> {node, meta, probes}
static var hidden: Array = []      # beim Umschalten versteckte PSX-Teile
static var shown: Array = []       # sichtbare Teile der neuen Welt
static var _tex := {}
static var _mat := {}
static var _swap := {}             # ShaderMaterial -> gesicherte PSX-Werte
static var world: World
static var leaves: Array = []      # [Door, neues Blatt]
static var followers: Array = []   # [Node3D, Materialien]: bekommen laufend das Licht ihres Standorts
static var sprites: Array = []     # alte Leuchtbilder, die ein Modell ersetzt
static var _n := 0
static var tv_mat: ShaderMaterial
static var arms_psx: MeshInstance3D
static var arms_real: MeshInstance3D
static var probes: Array = []      # [{box, o, n, step, data}]

# Lichter, die die Handlung schaltet: sie leuchten auch in der neuen Welt in Echtzeit
const LIVE := {"tv": 1.0, "bed_lamp": 1.0, "hall": 1.0, "hall_door": 1.0, "porch": 1.0, "hall_1": 1.0, "study_slit": 1.0, "study_room": 1.0,
	"tank_a": 1.0, "tank_b": 1.0, "rocket_a": 1.0, "void": 1.0, "booth": 1.0}

static func available() -> bool:
	return FileAccess.file_exists(DIR + "materials.json") or ResourceLoader.exists(DIR + "zones/class.glb")

static func SH(n: String) -> Shader:
	return load("res://shaders/real/%s.gdshader" % n)

static func _json(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}

static func ph(file: String) -> Texture2D:
	if not _tex.has(file):
		var p := DIR + "ph/" + file
		_tex[file] = load(p) if ResourceLoader.exists(p) else null
	return _tex[file]

# Hochaufgeloeste Fassung einer Spieltextur (Tafel, Schilder, Zettel, ...), sonst die alte
static func art(name: String) -> Texture2D:
	var k := "art/" + name
	if not _tex.has(k):
		var p := DIR + "tex/" + name + ".png"
		_tex[k] = load(p) if ResourceLoader.exists(p) else Mats.tex(name)
	return _tex[k]

# --- Materialien ------------------------------------------------------------------

static func _fill(m: ShaderMaterial, name: String) -> void:
	# name wie im Katalog, "t:/u:/c:/a:" + Datei oder "ph:<Modell>:<Material>"
	var kind := "real"
	if name.begins_with("ph:"):
		var e: Dictionary = cat.props.get(name, {})
		kind = "real_cut" if e.get("cut", false) else "real"
		m.shader = SH(kind)
		m.set_shader_parameter("tex", ph(e.d) if e.has("d") else Mats.tex("white"))
		if e.has("n"): m.set_shader_parameter("nrm", ph(e.n))
		if e.has("a"): m.set_shader_parameter("arm", ph(e.a))
		m.set_shader_parameter("metal", 1.0 if e.has("a") else 0.0)
		var ti: Array = e.get("tint", [1, 1, 1])
		m.set_shader_parameter("tint", Vector3(ti[0], ti[1], ti[2]))
		return
	if name.length() > 2 and name[1] == ":":
		var tn := name.substr(2)
		match name[0]:
			"u": kind = "real_unlit"
			"c": kind = "real_cut"
		m.shader = SH(kind)
		m.set_shader_parameter("tex", art(tn))
		m.set_shader_parameter("rough", 0.62)
		m.set_shader_parameter("tint", Vector3.ONE * (0.8 if kind != "real_unlit" else 1.0))
		if name[0] == "w":            # Fensterscheibe: spiegelt, dahinter der Raum
			m.set_shader_parameter("rough", 0.07)
			m.set_shader_parameter("spec", 0.9)
			m.set_shader_parameter("emission", 2.6 if tn.contains("lit") else (1.5 if tn == "win_tv" else 0.1))
		return
	var d: Dictionary = cat.mats.get(name, {})
	if name == "board_dyn":
		m.shader = SH("real")
		m.set_shader_parameter("rough", 0.55)
		m.set_shader_parameter("macro", 0.35)
		m.set_shader_parameter("tint", Vector3.ONE * 0.62)
		m.set_shader_parameter("tex", art(Mats.board if Mats.board != "" else "board_a"))
		return
	if d.is_empty():
		var pd: Dictionary = Mats.DEF.get(name, {})
		m.shader = SH("real_unlit" if pd.get("sh", "psx") == "unlit" else ("real_cut" if pd.get("sh", "psx") == "cut" else "real"))
		m.set_shader_parameter("tex", art(pd.get("tex", "white")))
		var c: Color = (pd.get("tint", Color.WHITE) as Color).srgb_to_linear()
		m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		return
	m.shader = SH("real_unlit" if d.has("em") else "real")
	var tx: String = d.tex
	if tx != "":
		m.set_shader_parameter("tex", ph(tx + "_d.jpg"))
		m.set_shader_parameter("nrm", ph(tx + "_n.jpg"))
		m.set_shader_parameter("arm", ph(tx + "_a.jpg"))
		m.set_shader_parameter("macro", 0.55)
	else:
		m.set_shader_parameter("tex", Mats.tex("white"))
	var t: Array = d.em if d.has("em") else d.tint
	m.set_shader_parameter("tint", Vector3(t[0], t[1], t[2]) * (float(t[3]) if d.has("em") else 1.0))
	m.set_shader_parameter("sat", d.get("sat", 1.0))
	m.set_shader_parameter("rough", d.get("rough", 1.0))
	m.set_shader_parameter("nor", d.get("nor", 1.0))
	m.set_shader_parameter("metal", d.get("metal", 0.0))
	m.set_shader_parameter("wet", d.get("wet", 0.0))
	m.set_shader_parameter("grime", d.get("grime", 0.0))
	m.set_shader_parameter("spec", d.get("spec", 0.45))
	if d.has("patchy"):
		m.set_shader_parameter("patchy", Vector3(d.patchy[0], d.patchy[1], d.patchy[2]))

static func mat(name: String, lit: int, zone := "") -> ShaderMaterial:
	var k := "%s|%d|%s" % [name, lit, zone]
	if _mat.has(k):
		return _mat[k]
	var m := ShaderMaterial.new()
	if name.begins_with("glass") or name == "tank_glass":
		m.shader = SH("real_glass")
		m.set_shader_parameter("dirt", Mats.tex("clouds"))
		if name == "tank_glass":
			m.set_shader_parameter("tint", Vector3(0.05, 0.13, 0.115))
			m.set_shader_parameter("alpha", 0.2)
	else:
		_fill(m, name)
	m.set_shader_parameter("lit", lit)
	if lit == 1:
		m.set_shader_parameter("lm", load(DIR + "zones/lm_%s.png" % zone))
		m.set_shader_parameter("lm_range", zones[zone].meta.get("range", 4.0))
		if zones[zone].meta.has("live"):
			m.set_shader_parameter("lx", load(DIR + "zones/lx_%s.png" % zone))
	elif lit == 2:
		m.set_shader_parameter("lm_range", zones[zone].meta.get("range", 4.0))
	_mat[k] = m
	if zones.has(zone):
		zones[zone].mats.append(m)
		var li: Array = zones[zone].meta.get("live", [])
		for i in li.size():
			if {"lampshade": "bed_lamp", "lamp_globe": "hall"}.get(name, "") == li[i][0]:
				m.set_meta("glow", i)
	return m

# Ein PSX-Material an Ort und Stelle umruesten (bewegliche Teile behalten ihr Materialobjekt)
static func swap(m: ShaderMaterial, name: String) -> void:
	if m == null or _swap.has(m):
		return
	var keep := {"shader": m.shader}
	for p in ["tex", "tint", "emission", "uv_scale"]:
		keep[p] = m.get_shader_parameter(p)
	_swap[m] = keep
	_fill(m, name)
	m.set_shader_parameter("vcol", 1.0)
	if Mats.DEF.has(name) and cat.mats.has(name):
		var a := Mats.size(name)
		var s = cat.mats[name].size
		m.set_shader_parameter("uv_scale", Vector2(a.x / float(s), a.y / float(s)))
	if name == "board_dyn" and Mats.board != "":
		m.set_shader_parameter("tex", art(Mats.board))

static func unswap() -> void:
	for m in _swap:
		var k: Dictionary = _swap[m]
		m.shader = k.shader
		for p in ["tex", "tint", "emission", "uv_scale"]:
			m.set_shader_parameter(p, k[p])
	_swap.clear()

static func board_changed(psx: Texture2D) -> void:
	var bm: ShaderMaterial = Mats.mat("board_dyn")
	if _swap.has(bm):
		_swap[bm].tex = psx
	for k in _mat:
		if (k as String).begins_with("board_dyn|"):
			_mat[k].set_shader_parameter("tex", art(Mats.board))

# --- Welt -------------------------------------------------------------------------

static func build(w: World) -> void:
	built = true
	world = w
	cat = _json(DIR + "materials.json")
	var da := DirAccess.open(DIR + "zones")
	if da == null:
		return
	for f in ResourceLoader.list_directory(DIR + "zones"):
		if f.ends_with(".glb") and not f in ["doors.glb", "bits.glb"]:
			_zone(f.get_basename())
	_doors()
	_bits()
	_hands()

# Haende des Spielers: glattes Netz am alten Skelett
static func _hands() -> void:
	var pl = G.player
	if pl == null or pl.hands_sk == null or not ResourceLoader.exists(DIR + "people/hands.glb"):
		return
	var lib: Node3D = (load(DIR + "people/hands.glb") as PackedScene).instantiate()
	for m in pl.hand.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).contains("Arms"):
			arms_psx = m
	var x: MeshInstance3D = lib.find_children("*", "MeshInstance3D", true, false)[0]
	var mi := MeshInstance3D.new()
	mi.mesh = x.mesh
	mi.skin = x.skin
	mi.layers = 1 | 2
	mi.extra_cull_margin = 4.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("real", true)
	var mats: Array = []
	for s in x.mesh.get_surface_count():
		var n := String(x.mesh.surface_get_material(s).resource_name)
		var m := ShaderMaterial.new()
		m.shader = SH("real")
		var p := DIR + ("people/handskin" if n != "hand_sleeve" else "ph/rough_linen")
		m.set_shader_parameter("tex", load(p + "_d.jpg"))
		m.set_shader_parameter("nrm", load(p + "_n.jpg"))
		m.set_shader_parameter("arm", load(p + "_a.jpg"))
		m.set_shader_parameter("vcol", 1.0)
		match n:
			"hand_sleeve":          # derselbe gelbe Pullover wie im Spiegel
				m.set_shader_parameter("sat", 0.1)
				m.set_shader_parameter("tint", Vector3(1.0, 0.6, 0.17))
				m.set_shader_parameter("nor", 1.4)
			"hand_nail":
				m.set_shader_parameter("tint", Vector3(1.1, 1.0, 0.98))
				m.set_shader_parameter("rough", 0.5)
			_:
				m.set_shader_parameter("nor", 0.8)
		mi.set_surface_override_material(s, m)
		mats.append(m)
	pl.hands_sk.add_child(mi)
	mi.skeleton = NodePath("..")
	arms_real = mi
	followers.append([mi, mats])
	lib.free()

# Teile, die sich bewegen: Schaukelsitze, Gehirne, Tankglas
static func _bits() -> void:
	if not ResourceLoader.exists(DIR + "zones/bits.glb"):
		return
	var lib: Node3D = (load(DIR + "zones/bits.glb") as PackedScene).instantiate()
	for s in world.swings:
		var far: bool = (s.root as Node3D).global_position.x > 580.0
		_hang(lib, "seat_void" if far else "seat", s.pivot, 1)
	for k in ["a", "b"]:
		var br: MeshInstance3D = world.nodes["brain_" + k]
		var m := _hang(lib, "brain", br, 2)
		m.rotation_degrees.y = 150.0 if k == "a" else 205.0
		sprites.append(br)
		var gl := _hang(lib, "tank", world, 2)
		gl.global_position = WorldSets.ROCKET + Vector3(-2.6 if k == "a" else 2.6, 0.5, -2.5)
	lib.free()
	# Bildroehre im Wohnzimmer
	var tv := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.375, 0.3)
	tv.mesh = qm
	tv_mat = ShaderMaterial.new()
	tv_mat.shader = SH("tv")
	tv.material_override = tv_mat
	tv.set_meta("real", true)
	world.add_child(tv)
	tv.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-60.0)), Vector3(-105.75, 0.65, 34.6)) * Transform3D(Basis.IDENTITY, Vector3(-0.073, 0.245, 0.207))
	shown.append(tv)

static func _hang(lib: Node, key: String, parent: Node3D, layers: int) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var mats: Array = []
	for x in lib.find_children(key + "*", "MeshInstance3D", true, false):
		if String(x.name).get_slice("__", 0) != key:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = x.mesh
		mi.set_meta("real", true)
		mi.layers = layers
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in x.mesh.get_surface_count():
			var sm := mat(_unmangle(x.mesh.surface_get_material(s).resource_name), 3).duplicate() as ShaderMaterial
			mi.set_surface_override_material(s, sm)
			if sm.shader.resource_path.get_file() != "real_glass.gdshader":
				mats.append(sm)
		root.add_child(mi)
		shown.append(mi)
	followers.append([root, mats])
	return root

# Echte Tuerblaetter an die beweglichen Tueren haengen
static func _doors() -> void:
	if not ResourceLoader.exists(DIR + "zones/doors.glb"):
		return
	var lib: Node3D = (load(DIR + "zones/doors.glb") as PackedScene).instantiate()
	for k in world.doors:
		var d: Door = world.doors[k]
		var key: String = {"class": "class", "exit_l": "exit_l", "exit_r": "exit_r", "front": "front", "house": "front", "study": "dark"}.get(k, "int")
		var src := lib.get_node_or_null("door_" + key) as MeshInstance3D
		if src == null:
			print("Tuer fehlt: ", k)
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = src.mesh
		mi.set_meta("real", true)
		mi.layers = 3
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mats: Array[ShaderMaterial] = []
		for s in src.mesh.get_surface_count():
			var sm := mat(_unmangle(src.mesh.surface_get_material(s).resource_name), 3).duplicate() as ShaderMaterial
			mi.set_surface_override_material(s, sm)
			mats.append(sm)
		d.leaf.add_child(mi)
		shown.append(mi)
		leaves.append([d, mi])
		# je Blickrichtung das Licht der Seite nehmen, zu der sie zeigt
		var n := d.global_transform.basis.z.normalized()
		var c := d.global_transform * Vector3(d.width * 0.5, 0.0, 0.0)
		var a := light_at(c + n * 0.8)
		var b := light_at(c - n * 0.8)
		if a.is_empty() or b.is_empty():
			a = a if not a.is_empty() else b
			b = a
		if a.is_empty():
			continue
		var ax := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
		var cube := PackedVector3Array()
		for i in 6:
			var t := clampf(ax[i].dot(n) * 0.5 + 0.5, 0.0, 1.0)
			cube.append((b[i] as Vector3).lerp(a[i], t))
		for sm in mats:
			sm.set_shader_parameter("cube", cube)
	lib.free()

# Material eines Figurenteils (m004_body, m004_head, m004_opacity)
static func skin(name: String) -> ShaderMaterial:
	name = _unmangle(name)
	var m := ShaderMaterial.new()
	var part := name.get_slice("_", 1)
	var p := DIR + "people/" + name
	if part == "opacity":
		m.shader = SH("real_cut")
		m.set_shader_parameter("tex", load(p + "_d.png"))
		m.set_shader_parameter("cut", 0.35)
		m.set_shader_parameter("rough", 0.55)
	else:
		m.shader = SH("real")
		m.set_shader_parameter("tex", load(p + "_d.jpg"))
		m.set_shader_parameter("nrm", load(p + "_n.jpg"))
		m.set_shader_parameter("arm", load(p + "_a.jpg"))
	m.set_shader_parameter("tint", Vector3.ONE)
	m.set_meta("real", part)
	return m

# Bewegliches ans Licht der Messpunkte haengen; ohne Messpunkte gilt das Umgebungslicht
static func relight(mats: Array, p: Vector3) -> void:
	var c := light_at(p)
	if not c.is_empty():
		var v := PackedVector3Array(c)
		for m in mats:
			m.set_shader_parameter("cube", v)
	for m in mats:
		m.set_shader_parameter("lit", 0 if c.is_empty() else 3)

static func _zone(name: String) -> void:
	var meta := _json(DIR + "zones/%s.json" % name)
	var ps: PackedScene = load(DIR + "zones/%s.glb" % name)
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	n.name = "real_" + name
	world.add_child(n)
	zones[name] = {"node": n, "meta": meta, "mats": [], "last": []}
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = x
		var nn := String(mi.name).get_slice("__", 0)
		var arch: bool = nn == name
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			var mn := src.resource_name if src else "white"
			mi.set_surface_override_material(s, mat(_unmangle(mn), 1 if arch else 2, name))
		mi.layers = LAYER
		mi.set_meta("real", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nn.begins_with("node_"):
			# gehoert zu einem Teil, das die Handlung ein- und ausblendet
			var key := nn.trim_prefix("node_")
			var holder: Node3D = world.nodes.get(key)
			if holder:
				mi.reparent(holder, true)
		shown.append(mi)
	var off := Vector3.ZERO
	if meta.has("offset"):
		off = Vector3(meta.offset[0], meta.offset[1], meta.offset[2])
		n.position = off
	if meta.has("probes"):
		var pr: Dictionary = meta.probes
		for i in 3:
			pr.o[i] += off[i]
		pr["node"] = n
		probes.append(pr)
	if meta.has("node"):
		n.reparent(world.nodes[meta.node], true)

static func _unmangle(n: String) -> String:
	# Blender haengt bei Namensgleichheit .001 an
	var p := n.rfind(".")
	return n.substr(0, p) if p > 0 and n.substr(p + 1).is_valid_int() and n.length() - p == 4 else n

# Gebackenes Licht an einem Punkt als Wuerfel (+x -x +y -y +z -z), fuer Figuren und Bewegliches
static func _probed(p: Vector3) -> bool:
	for g in probes:
		var q := Vector3(p.x - g.o[0], 0, p.z - g.o[2]) / float(g.step)
		if q.x > -0.6 and q.z > -0.6 and q.x < g.n[0] - 0.4 and q.z < g.n[1] - 0.4 and absf(p.y - g.o[1]) < 6.0:
			return true
	return false

static func light_at(p: Vector3) -> Array:
	for g in probes:
		if not (g.node as Node3D).is_visible_in_tree():
			continue
		var lo := Vector3(g.o[0], g.o[1], g.o[2])
		var st: float = g.step
		var nx := int(g.n[0])
		var nz := int(g.n[1])
		var q := (p - lo) / st
		if q.x < -0.6 or q.z < -0.6 or q.x > nx - 0.4 or q.z > nz - 0.4 or p.y < lo.y - 3.0 or p.y > lo.y + 5.0:
			continue
		var fx: float = clamp(q.x, 0.0, nx - 1.001)
		var fz: float = clamp(q.z, 0.0, nz - 1.001)
		var ix := int(fx)
		var iz := int(fz)
		var tx := fx - ix
		var tz := fz - iz
		var out := []
		var d: Array = g.data
		for k in 6:
			var c := Vector3.ZERO
			var ws := 0.0
			for e in [[ix, iz, (1 - tx) * (1 - tz)], [ix + 1, iz, tx * (1 - tz)], [ix, iz + 1, (1 - tx) * tz], [ix + 1, iz + 1, tx * tz]]:
				var i: int = (min(e[1], nz - 1) * nx + min(e[0], nx - 1)) * 18 + k * 3
				var v := Vector3(d[i], d[i + 1], d[i + 2])
				if v.x < 0.0:            # Messpunkt steckt in einer Wand
					continue
				c += v * float(e[2])
				ws += float(e[2])
			out.append(c / ws if ws > 0.001 else Vector3.ONE * 0.1)
		return out
	return []

# Schaltbare Lampen an die gebackenen Lichtkanaele weitergeben (jedes Bild, nur bei Aenderung)
static func tick() -> void:
	_n += 1
	if _n % 12 == 0:
		for f in followers:
			if is_instance_valid(f[0]) and f[0].is_visible_in_tree():
				relight(f[1], f[0].global_position)
	if tv_mat and world.lights.has("tv"):
		tv_mat.set_shader_parameter("power", world.lights.tv.light_energy)
	for z in zones:
		var e: Dictionary = zones[z]
		if not e.meta.has("live"):
			continue
		var cur := []
		for q in e.meta.live:
			var l: OmniLight3D = world.lights.get(q[0])
			var c := l.light_color.srgb_to_linear() if l else Color.BLACK
			cur.append(Vector3(c.r, c.g, c.b) * (l.light_energy * float(q[1]) if l else 0.0))
		if cur == e.last:
			continue
		e.last = cur
		for m in e.mats:
			for i in cur.size():
				m.set_shader_parameter(["live_a", "live_b", "live_c"][i], cur[i])
			if m.has_meta("glow"):          # Lampenschirm leuchtet mit seiner Lampe
				var gi: int = m.get_meta("glow")
				m.set_shader_parameter("emission", cur[gi].length() * 1.6 if gi < cur.size() else 0.0)

static func set_on(v: bool) -> void:
	if v == on or world == null:
		return
	if v and not built:
		build(world)
	on = v
	if v:
		var gone := {}
		var boxes: Array = []
		for z in zones:
			for g in zones[z].meta.get("replaces", []):
				gone[g] = true
			if zones[z].meta.has("box"):
				var b: Array = zones[z].meta.box
				boxes.append(AABB(Vector3(b[0], b[1], b[2]), Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2])))
		for e in psx_meshes:
			var mi: MeshInstance3D = e[0]
			if not is_instance_valid(mi):
				continue
			if gone.has(e[1]):
				mi.visible = false
				hidden.append(mi)
			else:
				swap(mi.mesh.surface_get_material(0) as ShaderMaterial, e[2])
		for n in psx_props:
			if not is_instance_valid(n):
				continue
			for b in boxes:
				if (b as AABB).has_point(n.global_position):
					# nur die Teile verstecken, nicht den Knoten: daran haengen spaeter die neuen Teile
					for m in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
						if m.visible and not m.has_meta("real"):
							m.visible = false
							hidden.append(m)
					break
		for q in leaves:
			for m in q[0].leaf.find_children("*", "MeshInstance3D", true, false):
				if m.visible and not m.has_meta("real"):
					m.visible = false
					hidden.append(m)
		for s in world.swings:
			for m in s.pivot.find_children("*", "MeshInstance3D", true, false):
				if m.visible and not m.has_meta("real"):
					m.visible = false
					hidden.append(m)
		for m in sprites:
			m.set_meta("layers", m.layers)
			m.layers = 0
		for m in Mats.live():
			swap(Mats.live()[m], m)
	else:
		for m in sprites:
			if m.has_meta("layers"):
				m.layers = m.get_meta("layers")
		for n in hidden:
			if is_instance_valid(n):
				n.visible = true
		hidden.clear()
		unswap()
	for mi in shown:
		mi.visible = v
	var er: MeshInstance3D = world.nodes["earth"]
	var em: ShaderMaterial = er.material_override
	em.shader = SH("planet") if v else load("res://shaders/planet.gdshader")
	em.set_shader_parameter("tex", art("earth") if v else Mats.tex("earth"))
	(er.mesh as SphereMesh).radial_segments = 128 if v else 20
	(er.mesh as SphereMesh).rings = 64 if v else 10
	if arms_real:
		arms_real.visible = v
		arms_psx.visible = not v
	var baked := {}
	for z in zones:
		for q in zones[z].meta.get("live", []):
			baked[q[0]] = true
	for k in world.lights:
		var l: OmniLight3D = world.lights[k]
		if not l.has_meta("mask"):
			l.set_meta("mask", l.light_cull_mask)
			l.set_meta("att", l.omni_attenuation)
		var m: int = l.get_meta("mask")
		l.light_cull_mask = (m | (LAYER if LIVE.has(k) and not baked.has(k) else 0)) if v else m
		# feste Lampen stecken schon im gebackenen Licht der Messpunkte
		if v and not LIVE.has(k) and _probed(l.global_position):
			l.light_cull_mask = 0
		l.omni_attenuation = 1.6 if v and LIVE.has(k) else l.get_meta("att")
		l.light_specular = 0.6 if v else 0.0
	G.get_tree().call_group("real_switch", "on_real", v)
