class_name Props
extends RefCounted
# Laedt Modelle aus assets/models und zieht ihnen das PSX-Material ueber.

static var _scenes := {}
static var _mats := {}

static func scene(path: String):
	if not _scenes.has(path):
		var p := "res://assets/models/" + path
		_scenes[path] = load(p) if ResourceLoader.exists(p) else null
		if _scenes[path] == null:
			push_warning("Modell fehlt: " + path)
	return _scenes[path]

# opts: tex (Texturname ueberschreibt), tint, layers, col (Kollisionsbox), surf, em, unlit, name_map {teil: material}
static func spawn(parent: Node3D, path: String, pos: Vector3, yaw_deg := 0.0, scale := 1.0, opts := {}) -> Node3D:
	var ps = scene(path)
	var n: Node3D
	if ps == null:
		n = Node3D.new()
	elif ps is Mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = ps
		n = mi
	else:
		n = ps.instantiate()
	parent.add_child(n)
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	n.scale = Vector3.ONE * scale
	psxify(n, opts)
	if Real.building:
		Real.psx_props.append(n)
	if Build.rec != null:
		Build.rec.props.append({"path": path, "node": n, "opts": str(opts), "l": opts.get("layers", 1), "t": Build.rec_tag()})
	if opts.get("col", false) and ps != null:
		var bb := local_aabb(n)
		var body := StaticBody3D.new()
		body.set_meta("surface", opts.get("surf", "metal"))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bb.size * opts.get("col_shrink", 0.92)
		cs.shape = sh
		cs.position = bb.get_center()
		body.add_child(cs)
		n.add_child(body)
	return n

static func local_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var inv := n.global_transform.affine_inverse()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		var bb: AABB = (inv * mi.global_transform) * mi.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out

static func psxify(n: Node, opts := {}) -> void:
	var layers: int = opts.get("layers", 1)
	var list: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		list.append(n)
	for m in list:
		var mi: MeshInstance3D = m
		mi.layers = layers
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src: Material = mi.get_active_material(s)
			mi.set_surface_override_material(s, convert_mat(src, opts, String(mi.name)))

static func convert_mat(src: Material, opts: Dictionary, part := "") -> ShaderMaterial:
	var tex: Texture2D = null
	var tint := Color.WHITE
	var cut := false
	var mname := ""
	if src is BaseMaterial3D:
		var bm: BaseMaterial3D = src
		tex = bm.albedo_texture
		tint = bm.albedo_color
		cut = bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
		mname = bm.resource_name
	var nm: Dictionary = opts.get("name_map", {})
	for key in nm:
		if key.to_lower() in mname.to_lower() or key.to_lower() in part.to_lower():
			return Mats.mat(nm[key])
	if opts.has("mat"):
		return Mats.mat(opts.mat)
	if opts.has("tex"):
		tex = Mats.tex(opts.tex)
		tint = Color.WHITE
	if tex == null:
		tex = Mats.tex("white")
	tint.a = 1.0
	if opts.has("tint"):
		tint = tint * (opts.tint as Color)
	var kind := "psx"
	if opts.get("unlit", false):
		kind = "unlit"
	elif cut or opts.get("cut", false):
		kind = "cut"
	var em: float = opts.get("em", 0.0)
	var key := "%d|%s|%s|%.2f" % [tex.get_instance_id(), kind, tint.to_html(), em]
	if not opts.get("unique", false) and _mats.has(key):
		return _mats[key]
	var sm := ShaderMaterial.new()
	sm.shader = Mats.SH[kind]
	sm.set_shader_parameter("tex", tex)
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("emission", em)
	if not opts.get("unique", false):
		_mats[key] = sm
	return sm

# Lichthof (additives Billboard)
static func glow(parent: Node3D, pos: Vector3, size: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/glow.gdshader")
	sm.set_shader_parameter("tex", Mats.tex("glow"))
	sm.set_shader_parameter("tint", col)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | 2
	parent.add_child(mi)
	mi.position = pos
	return mi

static func omni(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float, mask := 1, atten := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = atten
	l.light_cull_mask = mask
	l.shadow_enabled = false
	l.light_specular = 0.0
	parent.add_child(l)
	l.position = pos
	if Build.rec != null:
		Build.rec.lights.append({"node": l, "c": Build.rec_c(col), "e": energy, "r": rng, "l": mask})
	return l
