class_name NPC
extends Node3D
# Figur mit Animationen. Bewegt sich ueber Wegpunkte, Schritte sind 3D-hoerbar.

signal arrived

var model: Node3D
var ap: AnimationPlayer
var speed := 1.3
var anim_walk := "Walk_Loop"
var anim_idle := "Idle_Loop"
var walk_ref := 1.45            # Tempo, bei dem die Geh-Animation nicht rutscht
var path: Array[Vector3] = []
var moving := false
var step_sound := "step_concrete"
var step_db := -6.0
var step_pitch := 0.9
var step_len := 0.72
var silent := false
var _dist := 0.0
var _cur := ""
var target_yaw := 0.0
var turn_rate := 6.0
var glitch_mat: Array[ShaderMaterial] = []
var freeze := false
var treadmill := false       # laeuft, ohne voranzukommen

static func make(parent: Node3D, file: String, skin := "", scale := 1.0, layers := 1) -> NPC:
	var n := NPC.new()
	parent.add_child(n)
	var opts := {"layers": layers, "unique": true}
	if skin != "":
		opts["tex"] = skin
	n.model = Props.spawn(n, "chars/" + file + ".glb", Vector3.ZERO, 180.0, scale, opts)
	for m in n.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		mi.extra_cull_margin = 2.0
		for s in mi.get_surface_override_material_count():
			var sm := mi.get_surface_override_material(s) as ShaderMaterial
			if sm:
				n.glitch_mat.append(sm)
	var aps := n.model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		n.ap = aps[0]
		for an in n.ap.get_animation_list():
			if String(an).ends_with("_Loop") or String(an) in ["Walk", "Walk_Formal", "Idle", "Idle_Talking", "Sprint", "Jog_Fwd", "Sitting_Idle", "Sitting_Talking", "Push", "Crouch_Idle"]:
				n.ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	n.play(n.anim_idle)
	return n

func set_layers(l: int) -> void:
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = l

func tint(c: Color) -> void:
	for sm in glitch_mat:
		sm.set_shader_parameter("tint", c)

func glitch(v: float) -> void:
	for sm in glitch_mat:
		sm.set_shader_parameter("glitch_local", v)

# Der Importer schneidet "_Loop" vom Namen ab (und setzt dafuer die Schleife).
func _an(a: String) -> String:
	if ap != null and not ap.has_animation(a) and a.ends_with("_Loop") and ap.has_animation(a.trim_suffix("_Loop")):
		return a.trim_suffix("_Loop")
	return a

func play(a: String, blend := 0.25, spd := 1.0) -> void:
	a = _an(a)
	if ap == null or not ap.has_animation(a):
		return
	if _cur == a and ap.is_playing():
		ap.speed_scale = spd
		return
	_cur = a
	ap.play(a, blend, spd)

func pose(a: String, at := 0.0) -> void:
	a = _an(a)
	if ap == null or not ap.has_animation(a):
		return
	_cur = a
	ap.play(a, 0.0)
	ap.seek(at, true)
	ap.pause()

func face(yaw_deg: float, instant := true) -> void:
	target_yaw = deg_to_rad(yaw_deg)
	if instant:
		rotation.y = target_yaw

func face_point(p: Vector3, instant := false) -> void:
	var d := p - global_position
	target_yaw = atan2(-d.x, -d.z)
	if instant:
		rotation.y = target_yaw

func go(points: Array, spd := -1.0) -> void:
	path.clear()
	for p in points:
		path.append(p)
	if spd > 0.0:
		speed = spd
	moving = true

func halt() -> void:
	path.clear()
	moving = false
	play(anim_idle)

func _physics_process(dt: float) -> void:
	if freeze:
		return
	if moving and path.size() > 0:
		var tgt := path[0]
		var d := tgt - global_position
		d.y = 0.0
		var dist := d.length()
		var step := speed * dt
		if dist <= step:
			global_position = Vector3(tgt.x, global_position.y, tgt.z)
			path.remove_at(0)
			if path.is_empty():
				moving = false
				play(anim_idle)
				arrived.emit()
		else:
			var dir := d / dist
			if not treadmill:
				global_position += dir * step
			target_yaw = atan2(-dir.x, -dir.z)
			play(anim_walk, 0.2, clamp(speed / walk_ref, 0.5, 2.2))
			_dist += step
			if _dist >= step_len:
				_dist -= step_len
				if not silent:
					Sfx.at(step_sound, global_position + Vector3(0, 0.1, 0), step_db, step_pitch * G.rng.randf_range(0.95, 1.05), 5.0, "Steps", 55.0)
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-dt * turn_rate))
