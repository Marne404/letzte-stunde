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
# Realistische Fassung: zweiter Koerper mit denselben Bewegungen, wird beim Umschalten getauscht
const CAST := {"stalker": ["Male_Adult_18", 1.06], "teacher": ["Male_Adult_03", 1.0], "father": ["Male_Adult_03", 1.02], "passer": ["Female_Adult_09", 0.95],
	"jerry": ["Male_Adult_05", 1.0], "ruth": ["Female_Adult_14", 0.98], "john": ["Male_Child_01", 0.98], "s1": ["Female_Adult_12", 0.95], "s2": ["Male_Adult_04", 0.92],
	"s3": ["Female_Adult_08", 0.94], "s4": ["Male_Adult_17", 0.93], "m_thomas": ["Male_Adult_06", 1.0], "m_john": ["Male_Child_01", 1.13]}
var id := ""
var sink := Vector3.ZERO          # unter der Bettdecke (siehe common.gdshaderinc)
var real_off := Vector3.ZERO      # Versatz des neuen Koerpers
var body: Node3D                 # neuer Koerper
var body_ap: AnimationPlayer
var body_sk: Skeleton3D
var body_mats: Array[ShaderMaterial] = []
var psx_ap: AnimationPlayer
var blob: MeshInstance3D
var _spd := 1.0
var _paused := false
var _lids: Array = []            # [Knochen, Ruhelage, Weg nach unten]
var _jaw := -1
var _jaw_rest := Quaternion.IDENTITY
var _blink := 2.0
var _tick := 0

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
	n.psx_ap = n.ap
	n.add_to_group("real_switch")
	n.play(n.anim_idle)
	return n

func on_real(v: bool) -> void:
	if v and body == null and CAST.has(id):
		_make_body()
	if body == null:
		return
	set_sink(sink, real_off)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		if not m.has_meta("real"):
			m.visible = not v
	body.visible = v
	blob.visible = v and sink.z == 0.0
	var at := ap.current_animation_position if ap and ap.current_animation != "" else 0.0
	ap = body_ap if v else psx_ap
	if ap and _cur != "" and ap.has_animation(_cur):
		ap.play(_cur, 0.0, _spd)
		ap.seek(at, true)
		if _paused:
			ap.pause()

func set_sink(s: Vector3, off: Vector3) -> void:
	sink = s
	real_off = off
	if body:
		body.position = off / model.scale.x
		for m in body_mats:
			m.set_shader_parameter("sink", s)
		blob.visible = body.visible and s.z == 0.0

func _make_body() -> void:
	var p := Real.DIR + "people/%s.glb" % CAST[id][0]
	if not ResourceLoader.exists(p):
		return
	body = (load(p) as PackedScene).instantiate()
	model.add_child(body)
	body.scale = Vector3.ONE * float(CAST[id][1]) / model.scale.x
	var l := 1
	for m in model.find_children("*", "MeshInstance3D", true, false):
		if not body.is_ancestor_of(m):
			l = m.layers
			break
	for x in body.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = x
		mi.set_meta("real", true)
		mi.extra_cull_margin = 1.0
		mi.layers = l
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var sm := Real.skin(mi.mesh.surface_get_material(s).resource_name)
			mi.set_surface_override_material(s, sm)
			body_mats.append(sm)
			glitch_mat.append(sm)
	var aps := body.find_children("*", "AnimationPlayer", true, false)
	body_ap = aps[0] if aps.size() > 0 else null
	if body_ap:
		for an in body_ap.get_animation_list():
			if _loops(String(an)):
				body_ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		body_sk = sks[0]
		for i in body_sk.get_bone_count():
			var bn := body_sk.get_bone_name(i)
			if bn.contains("BlinkTop") and id != "stalker":
				var pb := body_sk.get_bone_global_rest(body_sk.get_bone_parent(i)).basis.orthonormalized()
				_lids.append([i, body_sk.get_bone_rest(i).origin, pb.inverse() * Vector3(0, -0.0095, 0.0015)])
			elif bn.ends_with("MJaw") and id != "stalker":
				_jaw = i
				_jaw_rest = body_sk.get_bone_rest(i).basis.get_rotation_quaternion()
	blob = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.15, 0.95)
	blob.mesh = pm
	var bm := ShaderMaterial.new()
	bm.shader = Real.SH("blob")
	blob.material_override = bm
	blob.position.y = 0.012
	blob.set_meta("real", true)
	add_child(blob)

static func _loops(an: String) -> bool:
	return an.ends_with("_Loop") or an in ["Walk", "Walk_Formal", "Idle", "Idle_Talking", "Sprint", "Jog_Fwd", "Sitting_Idle", "Sitting_Talking", "Push", "Crouch_Idle"]

# Licht am Standort, Lidschlag, Kiefer beim Reden
func _process(dt: float) -> void:
	if body == null or not body.visible or not is_visible_in_tree():
		return
	_tick += 1
	if _tick % 4 == 1:
		Real.relight(body_mats, global_position)
	_blink -= dt
	var c := 0.0
	if _blink < 0.0:
		c = clamp(1.0 - abs(_blink + 0.09) / 0.09, 0.0, 1.0)
		if _blink < -0.18:
			_blink = randf_range(1.6, 5.5)
	for q in _lids:
		body_sk.set_bone_pose_position(q[0], q[1] + q[2] * c)
	if _jaw >= 0:
		var a := 0.0
		if _cur.begins_with("Idle_Talking"):
			var t := Time.get_ticks_msec() * 0.001
			a = clamp(sin(t * 13.0) * 0.5 + sin(t * 7.3 + 1.0) * 0.45 + sin(t * 2.1) * 0.35, 0.0, 1.0) * 0.12
		body_sk.set_bone_pose_rotation(_jaw, _jaw_rest * Quaternion(Vector3(0, 0, 1), a))

func set_layers(l: int) -> void:
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = l

func tint(c: Color) -> void:
	for sm in glitch_mat:
		if sm.has_meta("real"):
			# dunkle Toene faerben alles (Schattenriss), sonst nur die Kleidung und nur leicht
			var k := 1.0 if c.get_luminance() < 0.3 else (0.45 if sm.get_meta("real") == "body" else 0.0)
			var t := Color.WHITE.lerp(c, k).srgb_to_linear()
			sm.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
		else:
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
	_spd = spd
	_paused = false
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
	_paused = true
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
