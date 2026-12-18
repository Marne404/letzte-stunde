extends Node3D
# Modell-Vorschau: rendert GLB/FBX-Dateien als Kacheln und listet Animationen/Masse.
# godot --path . res://tools/preview.tscn -- --out=shots/prev.png --files=a.glb,b.glb [--anim=walk] [--t=0.3]

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var s: String = a.trim_prefix("--")
		args[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	var files: PackedStringArray = args.get("files", "").split(",", false)
	var out: String = args.get("out", "shots/prev.png")
	var want_anim: String = args.get("anim", "")
	var t: float = float(args.get("t", "0.3"))
	var cell := 256
	var cols: int = min(files.size(), int(args.get("cols", "6")))
	var rows: int = ceili(float(files.size()) / cols)
	var sheet := Image.create(cols * cell, rows * cell, false, Image.FORMAT_RGBA8)
	var vp := SubViewport.new()
	vp.size = Vector2i(cell, cell)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.27, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	var i := 0
	for f in files:
		var doc: GLTFDocument = FBXDocument.new() if f.to_lower().ends_with(".fbx") else GLTFDocument.new()
		var st: GLTFState = FBXState.new() if f.to_lower().ends_with(".fbx") else GLTFState.new()
		var err := doc.append_from_file(f, st)
		if err != OK:
			print("FEHLER ", f, " ", err)
			i += 1
			continue
		var node: Node = doc.generate_scene(st)
		vp.add_child(node)
		var anims := []
		var ap: AnimationPlayer = _find_ap(node)
		if ap:
			anims = Array(ap.get_animation_list())
			var pick := ""
			for an in anims:
				if want_anim != "" and want_anim.to_lower() in String(an).to_lower():
					pick = an
					break
			if pick != "":
				ap.play(pick)
				ap.seek(t, true)
		await get_tree().process_frame
		var bb := _aabb(node)
		var tris := _tris(node)
		var c := bb.get_center()
		var r: float = max(bb.size.length() * 0.5, 0.01)
		var yaw := deg_to_rad(float(args.get("yaw", "30")))
		var dir := Vector3(sin(yaw), 0.35, cos(yaw)).normalized()
		cam.position = c + dir * r * 2.4
		cam.look_at(c)
		cam.near = r * 0.02
		cam.far = r * 20.0
		cam.fov = 50
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % cols) * cell, (i / cols) * cell))
		print("%d %s | size=%.2f,%.2f,%.2f min=%.2f,%.2f,%.2f | tris=%d | anims=%s" % [i, f.get_file(), bb.size.x, bb.size.y, bb.size.z, bb.position.x, bb.position.y, bb.position.z, tris, str(anims).left(3000)])
		node.queue_free()
		await get_tree().process_frame
		i += 1
	sheet.save_png(out)
	get_tree().quit()

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r:
			return r
	return null

func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out

func _tris(n: Node) -> int:
	var t := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				if arr[Mesh.ARRAY_INDEX] != null:
					t += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				else:
					t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t
