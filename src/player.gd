class_name Player
extends CharacterBody3D
# Spielfigur mit Bodycam-Rig: Die Kamera haengt am Koerper, nicht am Fadenkreuz.
# Blickziel (Maus) und echtes Bild sind ueber Federn gekoppelt, Schritte schlagen als Impulse durch.

signal footstep(surface: String, sprinting: bool)
signal interacted(what: String)

const WALK := 1.95
const SPRINT := 5.0
const EYE := 1.5
const EYE_SEAT := 1.08

var cam: Camera3D
var rig: Node3D
var hand: Node3D
var listener_ready := false

var yaw := 0.0
var pitch := 0.0
var cam_yaw := 0.0
var cam_pitch := 0.0
var _yaw_v := 0.0
var _pitch_v := 0.0

var can_move := true
var can_look := true
var can_use := true
var allow_sprint := true
var seated := false
var seat_yaw := 0.0
var speed_mult := 1.0
var eye := EYE
var eye_target := EYE

var stamina := 1.0
var sprinting := false
var exertion := 0.0
var fear := 0.0              # Zittern der Kamera
var surface := "lino"
var hspeed := 0.0

var _phase := 0.0
var _step_side := 1.0
var _use_n := 0
var _bob := 0.0
var _bob_v := 0.0
var _kick := Vector3.ZERO     # Rotationsimpuls (Grad) pitch, yaw, roll
var _kick_v := Vector3.ZERO
var _roll := 0.0
var _t := 0.0
var _noise := FastNoiseLite.new()
var _lean := 0.0

# Von der Regie gesteuerte Zusaetze
var extra_rot := Vector3.ZERO   # Grad
var extra_pos := Vector3.ZERO
var shake := 0.0
var assist_target = null        # Vector3 oder null: der Kopf zieht dorthin
var assist_strength := 0.0
var auto_walk = null            # Vector3 Zielpunkt, Figur laeuft selbst
var auto_speed := 1.6

# Interaktion
var focus: Object = null
var _use_prev := false
var hold_t := 0.0
var key_out := false
var _hand_pos := Vector3.ZERO
var _hand_show := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	rig = Node3D.new()
	rig.position.y = EYE
	add_child(rig)
	cam = Camera3D.new()
	cam.fov = 86.0
	cam.near = 0.06
	cam.far = 140.0
	cam.cull_mask = 0xFFFFF
	rig.add_child(cam)
	cam.current = true
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.35
	_noise.seed = 7
	_build_hand()

const PROP_BONES := ["prop_flashlight", "prop_key", "prop_lighter", "prop_flame", "prop_lighter_lid", "prop_note", "prop_phone", "prop_phone_dial1", "prop_phone_dial2", "prop_phone_dial3"]
const PROP_ANIMS := {"prop_key": ["pickup_inspect"], "prop_note": ["read_note"]}
var hands_ap: AnimationPlayer
var hands_sk: Skeleton3D
var hands_anim := ""

func _build_hand() -> void:
	# Arme aus dem Haende-Paket; Requisiten, die wir nicht brauchen, werden ausgeblendet.
	hand = Props.spawn(cam, "hands/hands.glb", Vector3.ZERO, 0.0, 1.0, {"layers": 3, "unique": true, "name_map": {"note": "t:note_john"}})
	hand.visible = false
	var aps := hand.find_children("*", "AnimationPlayer", true, false)
	var sks := hand.find_children("*", "Skeleton3D", true, false)
	if aps.is_empty() or sks.is_empty():
		return
	hands_ap = aps[0]
	hands_sk = sks[0]
	for m in hand.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).extra_cull_margin = 4.0
	for an in hands_ap.get_animation_list():
		var anim := hands_ap.get_animation(an)
		for i in range(anim.get_track_count() - 1, -1, -1):
			var path := String(anim.track_get_path(i))
			for b in PROP_BONES:
				if path.ends_with(":" + b) and not String(an) in PROP_ANIMS.get(b, []):
					anim.remove_track(i)
					break

# Spielt eine Hand-Animation. hold >= 0: bleibt an dieser Stelle (0..1) stehen.
func hands_play(anim: String, hold := -1.0, speed := 1.0, loop := false, blend := 0.2) -> void:
	if hands_ap == null or not hands_ap.has_animation(anim):
		return
	hand.visible = true
	hands_anim = anim
	var a := hands_ap.get_animation(anim)
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	if hold >= 0.0:
		hands_ap.play(anim, 0.0, speed)
		hands_ap.seek(hold * a.length, true)
		hands_ap.pause()
	else:
		hands_ap.play(anim, blend, speed)
	for b in PROP_BONES:
		var idx := hands_sk.find_bone(b)
		if idx >= 0:
			var show: bool = anim in PROP_ANIMS.get(b, [])
			if not show:
				hands_sk.set_bone_pose_scale(idx, Vector3.ONE * 0.0001)
			elif hold < 0.0:
				hands_sk.set_bone_pose_scale(idx, Vector3.ONE)

func hands_hide() -> void:
	hands_anim = ""
	if hands_ap:
		hands_ap.stop()
	hand.visible = false

func teleport(pos: Vector3, yaw_deg: float, pitch_deg := 0.0) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	yaw = deg_to_rad(yaw_deg)
	pitch = deg_to_rad(pitch_deg)
	cam_yaw = yaw
	cam_pitch = pitch
	_yaw_v = 0.0
	_pitch_v = 0.0
	_bob = 0.0
	_bob_v = 0.0
	_kick = Vector3.ZERO
	_kick_v = Vector3.ZERO
	reset_physics_interpolation()

func sit(pos: Vector3, yaw_deg: float) -> void:
	teleport(pos, yaw_deg)
	seated = true
	seat_yaw = deg_to_rad(yaw_deg)
	eye = EYE_SEAT
	eye_target = EYE_SEAT

func stand() -> void:
	seated = false
	eye_target = EYE
	kick(Vector3(5, 0, 0))

func kick(deg: Vector3) -> void:
	_kick_v += deg * 22.0

func look_dir() -> Vector3:
	return -cam.global_transform.basis.z

func facing_to(target: Vector3) -> float:
	var d := (target - cam.global_position).normalized()
	return look_dir().dot(d)

func set_yaw_deg(d: float) -> void:
	yaw = deg_to_rad(d)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and can_look:
		# ohne gefangene Maus (z. B. iPad-Trackpad): mit gedrueckter rechter Taste umsehen
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (e.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			look_by(e.relative, G.mouse_sens)

func look_by(rel: Vector2, sens: float) -> void:
	if not can_look:
		return
	yaw -= rel.x * sens
	pitch -= rel.y * sens
	_clamp_look()

func _clamp_look() -> void:
	pitch = clamp(pitch, deg_to_rad(-78), deg_to_rad(78))
	if seated:
		var dy := wrapf(yaw - seat_yaw, -PI, PI)
		dy = clamp(dy, deg_to_rad(-115), deg_to_rad(115))
		yaw = seat_yaw + dy
		pitch = clamp(pitch, deg_to_rad(-55), deg_to_rad(50))

func _physics_process(dt: float) -> void:
	_t += dt
	# Gamepad-Blick
	if can_look:
		var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if abs(rx) > 0.15 or abs(ry) > 0.15:
			yaw -= rx * abs(rx) * 2.8 * dt
			pitch -= ry * abs(ry) * 2.0 * dt
			_clamp_look()
	# Blick-Sog (Reflex / Regie)
	if assist_target != null and assist_strength > 0.0:
		var to: Vector3 = (assist_target as Vector3) - cam.global_position
		var ty := atan2(-to.x, -to.z)
		var tp := atan2(to.y, Vector2(to.x, to.z).length())
		var k: float = 1.0 - exp(-dt * assist_strength)
		yaw += wrapf(ty - yaw, -PI, PI) * k
		pitch += (tp - pitch) * k

	var wish := Vector3.ZERO
	var want_sprint := false
	if auto_walk != null:
		var tgt: Vector3 = auto_walk
		var d := tgt - global_position
		d.y = 0.0
		if d.length() < 0.15:
			auto_walk = null
		else:
			wish = d.normalized() * (auto_speed / WALK)
	elif can_move and not seated:
		var iv := Input.get_vector("left", "right", "fwd", "back")
		if iv.length() > 0.05:
			var basis := Basis(Vector3.UP, yaw)
			wish = basis * Vector3(iv.x, 0, iv.y)
			if wish.length() > 1.0:
				wish = wish.normalized()
			want_sprint = allow_sprint and Input.is_action_pressed("sprint") and iv.y < -0.3 and stamina > 0.02

	if want_sprint and not sprinting and stamina < 0.2:
		want_sprint = false
	sprinting = want_sprint
	var top: float = (SPRINT if sprinting else WALK) * speed_mult
	var target_v := wish * top
	var hv := Vector3(velocity.x, 0, velocity.z)
	var acc: float = 9.5 if target_v.length() > hv.length() else 12.0
	hv = hv.move_toward(target_v, acc * dt)
	velocity.x = hv.x
	velocity.z = hv.z
	if not is_on_floor():
		velocity.y -= 14.0 * dt
	else:
		velocity.y = -0.5
	if not seated:
		move_and_slide()
		_try_step(wish)
	hspeed = Vector3(velocity.x, 0, velocity.z).length()

	# Ausdauer + Anstrengung
	if sprinting:
		stamina = max(0.0, stamina - dt / 16.0)
		exertion = min(1.0, exertion + dt / 7.0)
	else:
		stamina = min(1.0, stamina + dt / 9.0)
		exertion = max(0.0, exertion - dt / 8.0)

	# Schrittzyklus
	var run_f: float = clamp((hspeed - WALK) / (SPRINT - WALK), 0.0, 1.0)
	var stride: float = lerp(0.74, 1.22, run_f)
	if hspeed > 0.25 and is_on_floor():
		_phase += hspeed * dt / stride
		if _phase >= 1.0:
			_phase -= 1.0
			_step_side = -_step_side
			_do_step(run_f)
	else:
		_phase = min(_phase, 0.5)
	_probe_surface()

	# Federn: Hoehe und Rotationsimpulse
	# (in Teilschritten, damit die Federn auch bei grossem dt stabil bleiben)
	var om := 26.0
	var zeta := 0.78
	var n_sub: int = max(1, int(ceil(dt / 0.017)))
	var h := dt / n_sub
	for _i in n_sub:
		_bob_v += (-_bob * 210.0 - _bob_v * 17.0) * h
		_bob += _bob_v * h
		_kick_v += (-_kick * 180.0 - _kick_v * 15.0) * h
		_kick += _kick_v * h
		# Kamera folgt dem Blickziel traege
		var ey := wrapf(yaw - cam_yaw, -PI, PI)
		_yaw_v += (ey * om * om - _yaw_v * 2.0 * zeta * om) * h
		cam_yaw += _yaw_v * h
		var ep := pitch - cam_pitch
		_pitch_v += (ep * om * om - _pitch_v * 2.0 * zeta * om) * h
		cam_pitch += _pitch_v * h

	eye = lerp(eye, eye_target, 1.0 - exp(-dt * 3.2))
	_lean = lerp(_lean, clamp(-_yaw_v * 0.022, -0.06, 0.06), 1.0 - exp(-dt * 8.0))
	var strafe := 0.0
	if hspeed > 0.1:
		strafe = (Basis(Vector3.UP, cam_yaw).x).dot(Vector3(velocity.x, 0, velocity.z)) / SPRINT

	var move_f: float = clamp(hspeed / WALK, 0.0, 1.0)
	# Sprint-Wackeln haengt nur am Tempo und klingt sofort ab; Erschoepfung und Angst
	# zeigen sich fast nur noch im Atem, nicht mehr als Dauerzittern der Kamera.
	# Angst zaehlt quadratisch: volle Wirkung in den Schreckmomenten, kaum Grundzittern unterwegs.
	var f2: float = fear * fear
	var amp: float = 0.22 + move_f * 0.35 + run_f * 1.0 + f2 * 0.9 + exertion * 0.08 + shake * 3.0
	var nx := _noise.get_noise_2d(_t * (1.0 + f2 * 2.0 + shake * 6.0), 0.0)
	var ny := _noise.get_noise_2d(0.0, _t * (1.0 + f2 * 2.0 + shake * 6.0) + 40.0)
	var nz := _noise.get_noise_2d(_t * 0.7 + 90.0, _t * 0.4)
	var breath_rate: float = lerp(1.5, 5.2, max(exertion, fear * 0.8))
	var br := sin(_t * breath_rate)
	var sway := sin(_phase * PI) * _step_side

	rotation.y = 0.0
	rig.position = Vector3(0, eye, 0) + extra_pos
	rig.position.y += _bob + br * 0.005 * (1.0 + exertion * 1.5)
	rig.rotation = Vector3.ZERO
	var ry := cam_yaw + deg_to_rad(ny * amp * 0.8 + _kick.y + extra_rot.y)
	var rp := cam_pitch + deg_to_rad(nx * amp * 0.7 + _kick.x + extra_rot.x + br * 0.25 * (1.0 + exertion * 1.2))
	var rr := _lean - strafe * 0.05 + deg_to_rad(nz * amp * 0.6 + _kick.z + extra_rot.z + sway * (0.5 + run_f * 1.4) * move_f)
	cam.transform = Transform3D(Basis.from_euler(Vector3(rp, ry, rr), EULER_ORDER_YXZ), Vector3(sway * 0.022 * move_f * (1.0 + run_f), 0, 0).rotated(Vector3.UP, cam_yaw))

	_update_hand(dt)
	_update_focus(dt)

# Kleine Kanten (Stufen, Bordsteine) hochsteigen statt haengenbleiben.
func _try_step(wish: Vector3) -> void:
	if wish.length() < 0.1 or not is_on_floor() or not is_on_wall():
		return
	var up := Vector3.UP * 0.26
	var fwd := wish.normalized() * 0.34
	var t := global_transform
	if test_move(t, up):
		return
	t.origin += up
	if test_move(t, fwd):
		return
	t.origin += fwd
	var col := KinematicCollision3D.new()
	if not test_move(t, -up * 1.5, col):
		return
	var land_y := t.origin.y + col.get_travel().y
	var rise := land_y - global_position.y
	if rise < 0.02 or rise > 0.25:
		return
	global_position += Vector3(0, rise + 0.01, 0) + wish.normalized() * 0.06
	_kick_v.x += 6.0

func _do_step(run_f: float) -> void:
	_bob_v -= lerp(0.55, 1.5, run_f)
	_kick_v += Vector3(lerp(9.0, 26.0, run_f), G.rng.randf_range(-4, 4), _step_side * lerp(8.0, 20.0, run_f))
	footstep.emit(surface, run_f > 0.5)

func _probe_surface() -> void:
	var sp := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.4, 0), global_position + Vector3(0, -0.6, 0), 1)
	var hit := sp.intersect_ray(q)
	if hit and hit.collider.has_meta("surface"):
		surface = hit.collider.get_meta("surface")

func show_key(on: bool) -> void:
	if on == key_out:
		return
	key_out = on
	if on:
		hands_play("pickup_inspect", KEY_HOLD)
		_hand_show = 0.0
	elif hands_anim == "pickup_inspect":
		hands_hide()

const KEY_HOLD := 0.32

func _update_hand(dt: float) -> void:
	if not hand.visible:
		return
	_hand_show = move_toward(_hand_show, 1.0, dt * 2.2)
	var e := 1.0 - pow(1.0 - _hand_show, 3.0)
	var drop := 0.0
	if hands_anim == "pickup_inspect":
		drop = (1.0 - e) * 0.4
	var lag := Vector3(-_yaw_v * 0.01, _pitch_v * 0.01 + _bob * 0.5 - drop, 0)
	if hands_anim == "pickup_inspect":
		lag += Vector3(0.07, -0.11, 0.02)
	var trem := Vector3(_noise.get_noise_2d(_t * 9.0, 5.0), _noise.get_noise_2d(5.0, _t * 9.0), 0) * (0.003 + fear * 0.01)
	_hand_pos = _hand_pos.lerp(lag + trem, 1.0 - exp(-dt * 14.0))
	hand.position = _hand_pos
	hand.rotation_degrees = Vector3(_bob * 60.0, -_yaw_v * 0.8, sin(_phase * PI) * _step_side * 2.0)

func _update_focus(dt: float) -> void:
	var use_now := Input.is_action_pressed("use")
	var just := (use_now and not _use_prev) or G.tap_n("use") != _use_n
	_use_prev = use_now
	_use_n = G.tap_n("use")
	var nf: Object = null
	if can_use and not seated:
		var sp := get_world_3d().direct_space_state
		var from := cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from + look_dir() * 2.3, 1 | 4)
		q.collide_with_areas = true
		q.exclude = [get_rid()]
		var hit := sp.intersect_ray(q)
		if hit and hit.collider.has_meta("use"):
			var u: Dictionary = hit.collider.get_meta("use")
			if u.get("on", true):
				nf = hit.collider
	if nf != focus:
		focus = nf
		hold_t = 0.0
	if focus == null:
		return
	var u: Dictionary = focus.get_meta("use")
	var need: float = u.get("hold", 0.0)
	if need <= 0.0:
		if just:
			_fire(u)
	else:
		if Input.is_action_pressed("use"):
			if hold_t == 0.0 and u.has("start"):
				(u.start as Callable).call()
			hold_t += dt
			if hold_t >= need:
				hold_t = 0.0
				_fire(u)
		else:
			if hold_t > 0.0 and u.has("cancel"):
				(u.cancel as Callable).call()
			hold_t = 0.0

func _fire(u: Dictionary) -> void:
	if u.has("fn"):
		(u.fn as Callable).call()
	interacted.emit(u.get("id", ""))

func hold_progress() -> float:
	if focus == null:
		return 0.0
	var u: Dictionary = focus.get_meta("use")
	var need: float = u.get("hold", 0.0)
	return 0.0 if need <= 0.0 else hold_t / need

func focus_label() -> String:
	if focus == null:
		return ""
	var u: Dictionary = focus.get_meta("use")
	var l = u.get("label", "")
	if l is Callable:
		return l.call()
	return l
