class_name Build
extends RefCounted
# Geometrie-Sammler: Quads/Boxen werden tesselliert (fuer Vertex-Licht + affine Verzerrung),
# pro Material und Raumzelle gebuendelt und am Ende zu Meshes + Kollisionen gemacht.

var root: Node3D
var tess := 2.2
var cell := 14.0
var layers := 1
var origin := Vector3.ZERO
var xf := Transform3D.IDENTITY
var _surf := {}
var _bodies := {}
var shade := Color.WHITE

# Aufzeichnung der Welt fuer die realistische Fassung (tools/real): nur mit --record aktiv.
# Jedes Rechteck traegt die Nummer des Bauteils (desk, window, house, ...), zu dem es gehoert.
static var rec = null            # null oder {"quads": [], "tris": [], "props": [], "lights": [], "marks": []}
static var _mark: Array = []

static func rec_start() -> void:
	rec = {"quads": [], "tris": [], "props": [], "lights": [], "glows": [], "marks": []}

static func mark(kind: String, data := {}, frame := Transform3D.IDENTITY) -> void:
	if rec == null:
		return
	rec.marks.append({"kind": kind, "data": data, "xf": rec_xf(frame), "up": _mark.back() if not _mark.is_empty() else -1})
	_mark.append(rec.marks.size() - 1)

static func unmark() -> void:
	if rec != null:
		_mark.pop_back()

static func rec_tag() -> int:
	return _mark.back() if not _mark.is_empty() else -1

static func rec_v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]

static func rec_c(c: Color) -> Array:
	return [snappedf(c.r, 0.001), snappedf(c.g, 0.001), snappedf(c.b, 0.001)]

static func rec_xf(t: Transform3D) -> Array:
	return [rec_v(t.basis.x), rec_v(t.basis.y), rec_v(t.basis.z), rec_v(t.origin)]

# Schreibt die Aufzeichnung als JSON (tools/real/record.sh).
static func rec_save(path: String) -> void:
	var groups := {}
	for k in ["quads", "tris"]:
		for q in rec[k]:
			var g: Node3D = q.g
			var id := str(g.get_instance_id())
			if not groups.has(id):
				groups[id] = {"name": String(g.name), "parent": String(g.get_parent().name), "xf": rec_xf(g.global_transform)}
			q.g = id
	for q in rec.props:
		q["xf"] = rec_xf(q.node.global_transform)
		q["parent"] = String(q.node.get_parent().name)
		q.erase("node")
	for q in rec.lights:
		q["p"] = rec_v(q.node.global_position)
		q.erase("node")
	rec["groups"] = groups
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(rec))
	f.close()
	rec = null

func _init(parent: Node3D, name := "geo", render_layers := 1) -> void:
	root = Node3D.new()
	root.name = name
	parent.add_child(root)
	layers = render_layers

class Surf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()

func _sf(mat: String, at: Vector3) -> Surf:
	var key := "%s|%d|%d|%d" % [mat, layers, floori(at.x / cell), floori(at.z / cell)]
	if not _surf.has(key):
		_surf[key] = Surf.new()
	return _surf[key]

# Quad: a unten links, b unten rechts, c oben rechts, d oben links (von vorn gesehen).
# uvr = Rect2 fuer feste UVs, sonst Welt-UVs nach Kachelgroesse des Materials.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: String, uvr = null, col := Color.WHITE, col_top = null) -> void:
	a = xf * (a + origin); b = xf * (b + origin); c = xf * (c + origin); d = xf * (d + origin)
	var n := (b - a).cross(d - a).normalized()
	var w := (b - a).length()
	var h := (d - a).length()
	var nu: int = max(1, ceili(w / tess))
	var nv: int = max(1, ceili(h / tess))
	if rec != null:
		rec.quads.append({"p": [rec_v(a), rec_v(b), rec_v(c), rec_v(d)], "m": mat, "uv": null if uvr == null else [uvr.position.x, uvr.position.y, uvr.size.x, uvr.size.y],
			"c": rec_c(col), "l": layers, "g": root, "t": rec_tag()})
	var s := _sf(mat, (a + c) * 0.5)
	var ms := Mats.size(mat)
	var ua := (b - a).normalized()
	var va := (d - a).normalized()
	var ctop: Color = col if col_top == null else col_top
	col *= shade
	ctop *= shade
	for j in nv:
		for i in nu:
			var f0 := Vector2(float(i) / nu, float(j) / nv)
			var f1 := Vector2(float(i + 1) / nu, float(j + 1) / nv)
			var pts: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			var cols: Array[Color] = []
			for f in [Vector2(f0.x, f0.y), Vector2(f0.x, f1.y), Vector2(f1.x, f1.y), Vector2(f1.x, f0.y)]:
				var bot := a.lerp(b, f.x)
				var top := d.lerp(c, f.x)
				var p := bot.lerp(top, f.y)
				pts.append(p)
				if uvr != null:
					var r: Rect2 = uvr
					uvs.append(Vector2(r.position.x + r.size.x * f.x, r.position.y + r.size.y * (1.0 - f.y)))
				else:
					uvs.append(Vector2(p.dot(ua) / ms.x, -p.dot(va) / ms.y))
				cols.append(col.lerp(ctop, f.y))
			# im Uhrzeigersinn (Godot-Vorderseite): p00, p01, p11 / p00, p11, p10
			for idx in [0, 1, 2, 0, 2, 3]:
				s.v.append(pts[idx]); s.n.append(n); s.uv.append(uvs[idx]); s.c.append(cols[idx])

func tri(a: Vector3, b: Vector3, c: Vector3, mat: String, col := Color.WHITE) -> void:
	# a, b, c gegen den Uhrzeigersinn von vorn gesehen
	a = xf * (a + origin); b = xf * (b + origin); c = xf * (c + origin)
	var n := (b - a).cross(c - a).normalized()
	if rec != null:
		rec.tris.append({"p": [rec_v(a), rec_v(b), rec_v(c)], "m": mat, "c": rec_c(col), "l": layers, "g": root, "t": rec_tag()})
	var s := _sf(mat, (a + b + c) / 3.0)
	var ms := Mats.size(mat)
	var ua := (b - a).normalized()
	var va := n.cross(ua).normalized()
	for p in [a, c, b]:
		s.v.append(p); s.n.append(n)
		s.uv.append(Vector2(p.dot(ua) / ms.x, -p.dot(va) / ms.y))
		s.c.append(col * shade)

# Box von lo nach hi. mats: String oder Dict mit Schluesseln px nx py ny pz nz + "all".
# skip: String mit Flaechen, die weggelassen werden ("py,ny").
func box(lo: Vector3, hi: Vector3, mats, col := true, skip := "", tint := Color.WHITE, surf := "") -> void:
	var m := {}
	if mats is String:
		for k in ["px", "nx", "py", "ny", "pz", "nz"]:
			m[k] = mats
	else:
		var all: String = mats.get("all", "white")
		for k in ["px", "nx", "py", "ny", "pz", "nz"]:
			m[k] = mats.get(k, all)
	var x0 := lo.x; var y0 := lo.y; var z0 := lo.z
	var x1 := hi.x; var y1 := hi.y; var z1 := hi.z
	var dark := tint * 0.82
	dark.a = 1.0
	var keep_layers := layers
	var fl: Dictionary = {}
	if mats is Dictionary:
		fl = mats.get("L", {})
	if not "px" in skip and m.px != "":
		layers = fl.get("px", keep_layers)
		quad(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), m.px, null, dark, tint)
	if not "nx" in skip and m.nx != "":
		layers = fl.get("nx", keep_layers)
		quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), m.nx, null, dark, tint)
	if not "pz" in skip and m.pz != "":
		layers = fl.get("pz", keep_layers)
		quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), m.pz, null, dark, tint)
	if not "nz" in skip and m.nz != "":
		layers = fl.get("nz", keep_layers)
		quad(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), m.nz, null, dark, tint)
	if not "py" in skip and m.py != "":
		layers = fl.get("py", keep_layers)
		quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), m.py, null, tint)
	if not "ny" in skip and m.ny != "":
		layers = fl.get("ny", keep_layers)
		quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), m.ny, null, dark)
	layers = keep_layers
	if col:
		var sname: String = surf if surf != "" else Mats.surf(m.py)
		collide(lo, hi, sname)

# Raum-Innenseiten (nach innen zeigende Flaechen), ohne Kollision.
func inner(lo: Vector3, hi: Vector3, wall: String, floor_m: String, ceil_m: String, skip := "") -> void:
	var x0 := lo.x; var y0 := lo.y; var z0 := lo.z
	var x1 := hi.x; var y1 := hi.y; var z1 := hi.z
	var low := Color(0.78, 0.78, 0.8)
	if not "px" in skip:
		quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), wall, null, low, Color.WHITE)
	if not "nx" in skip:
		quad(Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), wall, null, low, Color.WHITE)
	if not "pz" in skip:
		quad(Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1), wall, null, low, Color.WHITE)
	if not "nz" in skip:
		quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), wall, null, low, Color.WHITE)
	if not "ny" in skip:
		quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0), floor_m)
	if not "py" in skip:
		quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), ceil_m)

# Wand entlang X (axis "x": von x0..x1 bei z) oder Z, mit Oeffnungen [{at, w, y0, y1}] (at = Mitte entlang Achse).
# mat_a = Seite in +normal (pz bzw. px), mat_b = Gegenseite.
func wall(axis: String, from: float, to: float, at: float, y0: float, y1: float, thick: float, mat_a: String, mat_b: String, openings: Array = [], col := true, layer_a := -1, layer_b := -1) -> void:
	if layer_a < 0:
		layer_a = layers
	if layer_b < 0:
		layer_b = layers
	var cuts: Array = openings.duplicate()
	cuts.sort_custom(func(p, q): return p.at < q.at)
	var cur := from
	var h := thick * 0.5
	var mm := {}
	if axis == "x":
		mm = {"all": mat_a, "pz": mat_a, "nz": mat_b, "py": mat_a, "ny": mat_a, "px": mat_a, "nx": mat_a,
			"L": {"pz": layer_a, "nz": layer_b, "py": layer_a, "ny": layer_a, "px": layer_a, "nx": layer_a}}
	else:
		mm = {"all": mat_a, "px": mat_a, "nx": mat_b, "py": mat_a, "ny": mat_a, "pz": mat_a, "nz": mat_a,
			"L": {"px": layer_a, "nx": layer_b, "py": layer_a, "ny": layer_a, "pz": layer_a, "nz": layer_a}}
	for o in cuts:
		var a: float = o.at - o.w * 0.5
		var b: float = o.at + o.w * 0.5
		if a > cur:
			_wall_piece(axis, cur, a, at, y0, y1, h, mm, col)
		var oy0: float = o.get("y0", y0)
		var oy1: float = o.get("y1", y1)
		if oy0 > y0 + 0.001:
			_wall_piece(axis, a, b, at, y0, oy0, h, mm, col)
		if oy1 < y1 - 0.001:
			_wall_piece(axis, a, b, at, oy1, y1, h, mm, col)
		cur = b
	if cur < to:
		_wall_piece(axis, cur, to, at, y0, y1, h, mm, col)

func _wall_piece(axis: String, a: float, b: float, at: float, y0: float, y1: float, h: float, mm: Dictionary, col: bool) -> void:
	if axis == "x":
		box(Vector3(a, y0, at - h), Vector3(b, y1, at + h), mm, col)
	else:
		box(Vector3(at - h, y0, a), Vector3(at + h, y1, b), mm, col)

# Balken von a nach b (beliebig schraeg), quadratischer Querschnitt 2t
func beam(a: Vector3, b: Vector3, t: float, mat: String) -> void:
	var keep := xf
	var keep_o := origin
	var dir := b - a
	var length := dir.length()
	var y := dir / length
	var x := y.cross(Vector3.FORWARD if abs(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	xf = keep * Transform3D(Basis(x, y, z), a + origin)
	origin = Vector3.ZERO
	box(Vector3(-t, 0, -t), Vector3(t, length, t), mat, false)
	xf = keep
	origin = keep_o

# Prisma / Zylinder mit n Seiten
func cyl(base: Vector3, r: float, h: float, n: int, mat: String, col := false, r_top := -1.0, caps := true, tint := Color.WHITE) -> void:
	if r_top < 0.0:
		r_top = r
	var prev_b := Vector3.ZERO
	var prev_t := Vector3.ZERO
	var keep := origin
	for i in n + 1:
		var ang := TAU * float(i) / n
		var dir := Vector3(cos(ang), 0, sin(ang))
		var pb := base + dir * r
		var pt := base + Vector3(0, h, 0) + dir * r_top
		if i > 0:
			# aussen sichtbar: von aussen gesehen laeuft der Winkel nach links
			quad(pb, prev_b, prev_t, pt, mat, null, tint * 0.8, tint)
			if caps:
				tri(base + Vector3(0, h, 0), pt, prev_t, mat, tint)
		prev_b = pb
		prev_t = pt
	origin = keep
	if col:
		collide(base - Vector3(r, 0, r), base + Vector3(r, h, r), Mats.surf(mat))

# Satteldach ueber Rechteck lo..hi (y = Traufe), First entlang "x" oder "z"
func gable(lo: Vector3, hi: Vector3, rise: float, ridge_axis: String, roof_mat: String, wall_mat: String, over := 0.4) -> void:
	var y := lo.y
	if ridge_axis == "x":
		var zc := (lo.z + hi.z) * 0.5
		var a0 := Vector3(lo.x - over, y - over * 0.4, hi.z + over); var a1 := Vector3(hi.x + over, y - over * 0.4, hi.z + over)
		var r0 := Vector3(lo.x - over, y + rise, zc); var r1 := Vector3(hi.x + over, y + rise, zc)
		var b0 := Vector3(lo.x - over, y - over * 0.4, lo.z - over); var b1 := Vector3(hi.x + over, y - over * 0.4, lo.z - over)
		quad(a0, a1, r1, r0, roof_mat)
		quad(b1, b0, r0, r1, roof_mat)
		quad(a1, a0, r0, r1, roof_mat, null, Color(0.4, 0.4, 0.4))
		quad(b0, b1, r1, r0, roof_mat, null, Color(0.4, 0.4, 0.4))
		tri(Vector3(hi.x, y, hi.z), Vector3(hi.x, y, lo.z), Vector3(hi.x, y + rise, zc), wall_mat)
		tri(Vector3(lo.x, y, lo.z), Vector3(lo.x, y, hi.z), Vector3(lo.x, y + rise, zc), wall_mat)
	else:
		var xc := (lo.x + hi.x) * 0.5
		var a0 := Vector3(hi.x + over, y - over * 0.4, hi.z + over); var a1 := Vector3(hi.x + over, y - over * 0.4, lo.z - over)
		var r0 := Vector3(xc, y + rise, hi.z + over); var r1 := Vector3(xc, y + rise, lo.z - over)
		var b0 := Vector3(lo.x - over, y - over * 0.4, hi.z + over); var b1 := Vector3(lo.x - over, y - over * 0.4, lo.z - over)
		quad(a0, a1, r1, r0, roof_mat)
		quad(b1, b0, r0, r1, roof_mat)
		quad(a1, a0, r0, r1, roof_mat, null, Color(0.4, 0.4, 0.4))
		quad(b0, b1, r1, r0, roof_mat, null, Color(0.4, 0.4, 0.4))
		tri(Vector3(lo.x, y, hi.z), Vector3(hi.x, y, hi.z), Vector3(xc, y + rise, hi.z), wall_mat)
		tri(Vector3(hi.x, y, lo.z), Vector3(lo.x, y, lo.z), Vector3(xc, y + rise, lo.z), wall_mat)

# Flaches Schild an einer Wand: pos = Mitte, face = Blickrichtung der Flaeche (px nx pz nz py)
func plate(pos: Vector3, face: String, w: float, h: float, mat: String, uvr = null, col := Color.WHITE) -> void:
	var r := Vector3.RIGHT
	var u := Vector3.UP
	match face:
		"px": r = Vector3(0, 0, -1)
		"nx": r = Vector3(0, 0, 1)
		"pz": r = Vector3(1, 0, 0)
		"nz": r = Vector3(-1, 0, 0)
		"py":
			r = Vector3(1, 0, 0)
			u = Vector3(0, 0, -1)
		"ny":
			r = Vector3(1, 0, 0)
			u = Vector3(0, 0, 1)
	if uvr == null:
		uvr = Rect2(0, 0, 1, 1)
	var a := pos - r * w * 0.5 - u * h * 0.5
	var b := pos + r * w * 0.5 - u * h * 0.5
	var c := pos + r * w * 0.5 + u * h * 0.5
	var d := pos - r * w * 0.5 + u * h * 0.5
	var keep := tess
	tess = 100.0 if max(w, h) < 3.0 else keep
	quad(a, b, c, d, mat, uvr, col)
	tess = keep

func collide(lo: Vector3, hi: Vector3, surf := "concrete") -> void:
	if not _bodies.has(surf):
		var b := StaticBody3D.new()
		b.name = "col_" + surf
		b.set_meta("surface", surf)
		root.add_child(b)
		_bodies[surf] = b
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = (hi - lo).abs()
	cs.shape = sh
	cs.transform = Transform3D(xf.basis, xf * ((lo + hi) * 0.5 + origin))
	_bodies[surf].add_child(cs)

func commit() -> void:
	for key in _surf:
		var s: Surf = _surf[key]
		if s.v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_TEX_UV] = s.uv
		arr[Mesh.ARRAY_COLOR] = s.c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var parts: PackedStringArray = key.split("|")
		var mname: String = parts[0]
		mesh.surface_set_material(0, Mats.mat(mname))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.layers = int(parts[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = key.replace("|", "_").replace(":", "_")
		root.add_child(mi)
		if Real.building:
			Real.psx_meshes.append([mi, String(root.name), mname])
	_surf.clear()

# Einzelnes bewegliches Objekt: eigener Build auf eigenem Node
static func object(parent: Node3D, name: String, render_layers := 1) -> Build:
	var b := Build.new(parent, name, render_layers)
	b.cell = 100000.0
	return b
