extends Node
# Regie: Zeitschleife, Verfolger, Ausloeser. Die grossen Szenen (Haus, Erinnerungen, Rakete, Enden) stehen in acts.gd.
#
# beat = Story-Schritt:
#   1, 2   normale Schleifen (an der Tuer gepackt)
#   3      Reflex: der Schluessel liegt schon in der Hand, trotzdem gepackt
#   4      Sprint: wer rennt, schafft es ins Haus  -> Haus, Spiegel, Erinnerung 1
#   10     Kollaps 1: Zettel, Erinnerung 2, Johns Heimweg
#   11     Kollaps 2: die Welt reisst, der Vater  -> Rakete, Entscheidung

const SEAT := Vector3(7.42, 0, 1.2)
const STEP_MAP := {"asphalt": "concrete", "concrete": "concrete", "wood": "wood", "carpet": "carpet", "grass": "grass",
	"gravel": "gravel", "lino": "lino", "metal": "metal", "tile": "lino", "void": "metal", "glass": "concrete"}

var w: World
var acts: Node
var phase := "title"
var beat := 1
var tries := 0
var seq := 0
var trig: Array = []
var uses := {}
var npcs := {}
var stalker: NPC
var chase := false
var grabbing := false
var busy := false              # eine Szene laeuft, keine Zufallsereignisse
var amb_t := 8.0
var loop_t := 0.0
var record_t := 0.0
var record_on := false
var zone := ""
var tension_goal := 0.0
var fear_goal := 0.0
var tv_on := false
var lamp_flicker := 0.0
var ended := false
var flag_bed := false

func _ready() -> void:
	w = World.new()
	w.name = "City"
	if G.args.has("record"):
		Build.rec_start()
	Real.building = true
	G.world.add_child(w)
	Real.building = false
	Real.world = w
	if G.args.has("record"):
		Build.rec_save(G.args["record"])
		get_tree().quit()
		return
	var as_script: Script = load("res://src/acts.gd")
	acts = as_script.new()
	acts.name = "Acts"
	acts.d = self
	acts.w = w
	add_child(acts)
	_cast()
	acts.setup()
	G.player.footstep.connect(_on_step)
	Sfx.loop("wind", "amb_wind_trees", -60.0, "Amb", 0.1)
	Sfx.loop("city", "amb_cityhum", -60.0, "Amb", 0.1)
	G.main.fx("fade", 1.0)
	G.player.can_move = false
	G.player.can_look = false
	G.player.can_use = false
	if G.args.has("beat"):
		beat = int(G.args["beat"])
		G.loop_no = int(G.args.get("loop", str(beat - 1)))
		tries = int(G.args.get("tries", "0"))
		begin_loop.call_deferred()
	elif G.args.has("scene"):
		_test_scene.call_deferred(G.args["scene"])
	elif G.test:
		G.main.fx("fade", 0.0)
		G.player.can_move = true
		G.player.can_look = true
		G.player.can_use = true
		G.player.teleport(SEAT, 90)
	else:
		title.call_deferred()

func _test_scene(n: String) -> void:
	seq += 1
	phase = n
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	acts.call(n, seq)

# --- Besetzung --------------------------------------------------------------

func _npc(id: String, file: String, skin := "", scale := 1.0, layers := 1) -> NPC:
	var n := NPC.make(w, file, skin, scale, layers)
	n.id = id
	n.visible = false
	n.position = Vector3(0, -40, 0)
	npcs[id] = n
	if Real.on:
		n.on_real(true)
	return n

func _cast() -> void:
	stalker = _npc("stalker", "sd_faceless_man", "chars/faceless_grey", 1.06, 3)
	stalker.step_db = -2.0
	stalker.step_pitch = 0.78
	_npc("teacher", "sy_boss", "", 1.0, 2)
	_npc("father", "sy_boss", "", 1.02, 3)
	_npc("passer", "cy_babushka", "", 0.96, 1)
	_npc("jerry", "surv_mechanic", "", 1.0, 2)
	_npc("ruth", "bw_runner", "", 0.95, 2)
	_npc("john", "th_dealer", "chars/dealer_blue", 0.78, 3)
	_npc("s1", "gh_innkeeper", "", 0.9, 2)
	_npc("s2", "kb_track_walker", "", 0.88, 2)
	_npc("s3", "gh_innkeeper", "", 0.84, 2)
	_npc("s4", "th_dealer", "", 0.9, 2)
	# Spiegelbilder stehen in der Kabine
	var mt := _npc("m_thomas", "kb_track_walker", "chars/walker_yellow", 1.0, WorldSets.L_BOOTH)
	var mj := _npc("m_john", "th_dealer", "chars/dealer_blue", 0.9, WorldSets.L_BOOTH)
	for m in [mt, mj]:
		m.position = WorldSets.BOOTH
		m.face(180)
		m.visible = true
		m.silent = true
	mj.visible = false

func place(id: String, pos: Vector3, yaw: float, anim := "Idle_Loop", layers := -1) -> NPC:
	var n: NPC = npcs[id]
	n.halt()
	n.freeze = false
	n.visible = true
	n.position = pos
	n.face(yaw)
	n.glitch(0.0)
	n.tint(Color.WHITE)
	n.model.rotation_degrees = Vector3(0, 180, 0)
	n.model.position = Vector3.ZERO
	n.anim_walk = "Walk_Loop"
	n.anim_idle = "Idle_Loop"
	n.walk_ref = 1.45
	n.step_len = 0.72
	n._cur = ""
	n.play(anim, 0.0)
	if layers >= 0:
		n.set_layers(layers)
	return n

func hide_npc(id: String) -> void:
	var n: NPC = npcs[id]
	n.halt()
	n.visible = false
	n.position = Vector3(0, -40, 0)

# --- Helfer -----------------------------------------------------------------

func ok(tok: int) -> bool:
	return tok == seq

func think(text: String, dur := -1.0) -> float:
	return G.ui.say(text, "", dur)

func when_in(lo: Vector3, hi: Vector3, fn: Callable) -> void:
	trig.append({"box": AABB(lo, hi - lo), "fn": fn})

func when_near(pos: Vector3, r: float, fn: Callable) -> void:
	trig.append({"pos": pos, "r": r, "fn": fn})

func usable(id: String, pos: Vector3, size: Vector3, use: Dictionary) -> StaticBody3D:
	if uses.has(id) and is_instance_valid(uses[id]):
		uses[id].queue_free()
	var b := StaticBody3D.new()
	b.collision_layer = 4
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	w.add_child(b)
	b.global_position = pos
	use["id"] = id
	b.set_meta("use", use)
	uses[id] = b
	return b

func unuse(id: String) -> void:
	if uses.has(id) and is_instance_valid(uses[id]):
		uses[id].queue_free()
	uses.erase(id)

func wait_use(tok: int, action := "use") -> void:
	await wait_any(tok, [action])

# Wartet auf einen frischen Tastendruck (erst loslassen, dann druecken) und liefert die Aktion.
func wait_any(tok: int, actions: Array) -> String:
	var was := {}
	var seen := {}
	for a in actions:
		was[a] = true
		seen[a] = G.tap_n(a)
	while ok(tok):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		for a in actions:
			var now := Input.is_action_pressed(a)
			if (now and not was[a]) or G.tap_n(a) != seen[a]:
				return a
			was[a] = now
	return ""

func freeze(look := false) -> void:
	G.player.can_move = false
	G.player.can_look = look
	G.player.can_use = false
	G.player.auto_walk = null

func release() -> void:
	G.player.can_move = true
	G.player.can_look = true
	G.player.can_use = true

# Die Figur geht selbst zu einem Punkt (Regie fuehrt).
func walk_to(tok: int, pos: Vector3, speed := 1.2, timeout := 5.0) -> void:
	var p = G.player
	p.auto_speed = speed
	p.auto_walk = Vector3(pos.x, p.global_position.y, pos.z)
	var t := 0.0
	while ok(tok) and p.auto_walk != null and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
	p.auto_walk = null

func look_at_point(p: Vector3, strength := 4.0, time := 1.2) -> void:
	G.player.assist_target = p
	G.player.assist_strength = strength
	await G.wait(time)
	G.player.assist_strength = 0.0
	G.player.assist_target = null

func board(n: String) -> void:
	Mats.set_board(n)

func save() -> void:
	if G.test:
		return
	var cf := ConfigFile.new()
	cf.load(G.SAVE)
	cf.set_value("game", "beat", beat)
	cf.set_value("game", "loop", G.loop_no)
	cf.set_value("game", "tries", tries)
	cf.save(G.SAVE)

func can_continue() -> bool:
	var cf := ConfigFile.new()
	if cf.load(G.SAVE) != OK:
		return false
	return int(cf.get_value("game", "beat", 1)) > 1

func clear_save() -> void:
	if G.test:
		return
	var cf := ConfigFile.new()
	cf.load(G.SAVE)
	if cf.has_section("game"):
		cf.erase_section("game")
	cf.save(G.SAVE)

# --- Titel ------------------------------------------------------------------

func title() -> void:
	seq += 1
	var tok := seq
	phase = "title"
	ended = false
	reset_world()
	G.main.zone_lock = "dusk"
	G.main.set_env("dusk", 0.0)
	G.main.osd_mode = "off"
	G.main.fx("fade", 1.0)
	Sfx.stop_all(1.0, ["wind", "city"])
	Sfx.muffle(20500.0)
	Sfx.lofi(0.0)
	Sfx.tension = 0.0
	tension_goal = 0.0
	fear_goal = 0.0
	freeze()
	# Kamera steht vor Haus Nr. 17, die Tuer im Blick
	G.player.teleport(Vector3(-104.0, 0.1, 46.5), 0.0, 4.0)
	G.player.hands_hide()
	Sfx.loop("title", "drone_low", -16.0, "Drone", 3.0)
	Sfx.vol("wind", -14.0, 2.0)
	G.ui.show_title(can_continue())
	G.main.fx_tween("fade", 0.35, 4.0)
	G.main.fx("desat", 0.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pick := ""
	while ok(tok) and pick == "":
		var a := await wait_any(tok, ["use", "reflex"])
		if a == "use":
			pick = "new"
		elif a == "reflex" and can_continue():
			pick = "cont"
	if not ok(tok):
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	G.ui.hide_title()
	Sfx.play("switch", -8.0, 0.8, "UI")
	await G.main.fx_tween("fade", 1.0, 1.6).finished
	Sfx.stop("title", 2.0)
	G.main.fx("desat", 0.0)
	if pick == "cont":
		var cf := ConfigFile.new()
		cf.load(G.SAVE)
		beat = int(cf.get_value("game", "beat", 1))
		G.loop_no = int(cf.get_value("game", "loop", 1)) - 1
		tries = int(cf.get_value("game", "tries", 0))
	else:
		clear_save()
		beat = 1
		tries = 0
		G.loop_no = 0
		await G.wait(1.0)
		await G.ui.card("Freitag, 18. Dezember", 2.2, 1.4, 44)
	begin_loop()

# --- Schleife ---------------------------------------------------------------

func reset_world() -> void:
	trig.clear()
	flag_bed = false
	acts.reset()
	for id in uses.keys():
		unuse(id)
	chase = false
	grabbing = false
	busy = false
	record_on = false
	tv_on = false
	loop_t = 0.0
	amb_t = 7.0
	for id in npcs:
		if not String(id).begins_with("m_"):
			hide_npc(id)
	for id in ["class", "exit_l", "exit_r", "front", "bedroom", "john", "kitchen", "study"]:
		(w.doors[id] as Door).set_closed_now()
	var fd: Door = w.doors["front"]
	fd.locked = true
	fd.on_use = Callable()
	(w.doors["exit_r"] as Door).on_use = Callable()
	(w.doors["exit_l"] as Door).on_use = Callable()
	(w.doors["john"] as Door).locked = true
	(w.doors["kitchen"] as Door).locked = true
	(w.doors["study"] as Door).locked = true
	(w.doors["bedroom"] as Door).locked = false
	(w.doors["bedroom"] as Door).on_use = Callable()
	w.lights["bed_lamp"].light_energy = 0.0
	w.nodes["bed_glow"].visible = false
	w.lights["hall"].light_energy = 0.0
	w.lights["tv"].light_energy = 0.0
	w.lights["porch"].light_energy = 1.1
	w.nodes["porch_glow"].visible = true
	w.nodes["mem_poster"].visible = false
	w.nodes["mem_summer"].visible = true
	w.nodes["mem_winter"].visible = false
	(w.nodes["mirror_vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	(w.nodes["mirror_mat"] as ShaderMaterial).set_shader_parameter("flicker", 0.0)
	w.set_cracks(0)
	var p = G.player
	p.hands_hide()
	p.key_out = false
	p.speed_mult = 1.0
	p.allow_sprint = true
	p.extra_rot = Vector3.ZERO
	p.extra_pos = Vector3.ZERO
	p.shake = 0.0
	p.fear = 0.0
	p.assist_target = null
	p.assist_strength = 0.0
	p.auto_walk = null
	p.stamina = 1.0
	p.exertion = 0.0
	p.eye_target = Player.EYE
	for k in ["glitch", "blocks", "cloth_amt", "white", "tunnel", "roll_bar", "noise", "desat", "distort", "trail", "world_glitch"]:
		G.main.fx(k, 0.0)
	G.main.fx("fade_color", Color.BLACK)
	G.main.exp_lock = -1.0
	G.main.zone_lock = ""
	G.main.osd_mode = "cam"
	G.main.osd_time = 16.0 * 3600 + 10 * 60 + 2
	G.ui.hint("")
	G.ui.sys_clear()
	Sfx.muffle(20500.0, true)
	Sfx.world_lowpass(20500.0)
	Sfx.lofi(0.0)
	Sfx.panic = 0.0
	tension_goal = 0.0
	fear_goal = 0.0
	stalker.silent = false
	stalker.speed = 2.3

func begin_loop() -> void:
	seq += 1
	var tok := seq
	phase = "class"
	reset_world()
	Sfx.stop_all(0.3, ["wind", "city"])
	Sfx.silence_oneshots()
	G.loop_no += 1
	save()
	G.main.fx("fade", 1.0)
	freeze()
	G.player.sit(SEAT, 90.0)
	_set_scene()
	zone = ""
	G.main.zone = ""
	await G.wait(0.9 if beat < 10 else 0.4)
	if not ok(tok):
		return
	# Die Glocke. Immer dieselbe.
	var bell_pitch := 1.0
	if beat == 11:
		bell_pitch = 0.72
		Sfx.lofi(0.35)
	elif beat == 10:
		bell_pitch = 0.97
	Sfx.play("bell", -2.0, bell_pitch, "World")
	await G.wait(0.35)
	G.main.fx_tween("fade", 0.0, 0.5 if beat > 1 else 1.6)
	G.player.can_look = true
	if beat > 1:
		G.player.kick(Vector3(-6, 0, 0))
		Sfx.play("gasp", -12.0 if beat < 4 else -7.0, 1.0, "Self")
	await acts.class_intro(tok)
	if not ok(tok):
		return
	# Aufstehen
	G.ui.hint("[E]  Aufstehen")
	await wait_use(tok)
	if not ok(tok):
		return
	G.ui.hint("")
	Sfx.at("chair", SEAT, -6.0, 1.0, 3.0)
	G.player.stand()
	await G.wait(0.5)
	if not ok(tok):
		return
	release()
	phase = "walk"
	_walk_triggers(tok)

# Stellt Klassenzimmer und Strasse fuer den aktuellen Schritt
func _set_scene() -> void:
	var t := place("teacher", Vector3(0.8, 0, 2.7), 90.0, "Idle_Loop", 2)
	t.silent = true
	t.tint(Color(0.78, 0.62, 0.46))
	var seats := [Vector3(3.52, 0, 4.2), Vector3(4.82, 0, 1.2), Vector3(6.12, 0, 5.7), Vector3(4.82, 0, 4.2)]
	var i := 0
	for id in ["s1", "s2", "s3", "s4"]:
		var s := place(id, seats[i] + Vector3(-0.08, -0.1, 0), 90.0, "Sitting_Idle_Loop", 2)
		s.ap.seek(i * 1.3, true)
		s.silent = true
		i += 1
	board("board_a")
	match beat:
		1, 2:
			pass
		3, 4:
			board("board_b")
		10:
			board("board_c")
			# sie haben sich umgedreht
			for id in ["s1", "s2", "s3", "s4"]:
				(npcs[id] as NPC).face(-90.0)
			w.set_cracks(1)
		11:
			board("board_d")
			hide_npc("teacher")
			for id in ["s1", "s2", "s3", "s4"]:
				hide_npc(id)
			w.set_cracks(2)
	# Strasse: die Passantin, immer im selben Takt
	var ps := place("passer", w.anchors["passerby_start"], -90.0, "Idle_Loop", 1)
	ps.treadmill = false
	ps.step_db = -4.0
	ps.step_pitch = 1.1
	if beat >= 10:
		# Kollaps: sie laeuft auf der Stelle
		ps.position = w.anchors["passerby_spot"]
		ps.face(0.0)
		ps.treadmill = true
		ps.go([w.anchors["passerby_end"]], 1.18)
	ps.visible = beat < 11
	if beat >= 4 and beat < 10:
		w.lights["bed_lamp"].light_energy = 0.9
		w.nodes["bed_glow"].visible = true
	acts.bed(beat >= 4 and beat < 10)

func _walk_triggers(tok: int) -> void:
	# Flur
	when_in(Vector3(-14, -1, 7.2), Vector3(16, 4, 10.2), func(): acts.on_hall(tok))
	# Schulhof
	when_in(Vector3(-36, -1, -6), Vector3(-14.3, 4, 24), func(): acts.on_yard(tok))
	# Schulstrasse
	when_in(Vector3(-47, -1, -40), Vector3(-36, 4, 43), func(): acts.on_street(tok))
	# Ecke
	when_near(Vector3(-40, 0, 44), 7.0, func(): acts.on_corner(tok))
	# Sackgasse
	when_in(Vector3(-48, -1, 70), Vector3(-30, 4, 101), func(): acts.on_deadend(tok))
	# Birkenweg
	when_in(Vector3(-140, -1, 40), Vector3(-52, 4, 55), func(): acts.on_birkenweg(tok))
	when_in(Vector3(-140, -1, 39.2), Vector3(-88, 4, 55), func(): acts.on_near_house(tok))
	acts.setup_door(tok)

# --- Verfolger --------------------------------------------------------------

func stalker_start(pos: Vector3, speed: float, run := false) -> void:
	var s := place("stalker", pos, 0.0, "Idle_Loop", 3)
	s.face_point(G.player.global_position, true)
	s.speed = speed
	if run:
		s.anim_walk = "Sprint_Loop"
		s.walk_ref = 5.2
		s.step_len = 1.15
	else:
		s.anim_walk = "Walk_Formal_Loop"
		s.walk_ref = 1.5
		s.step_len = 0.78
	s.step_sound = "step_concrete"
	chase = true

func _chase(_dt: float) -> void:
	if not chase or grabbing:
		return
	var pp: Vector3 = G.player.global_position
	var sp := stalker.global_position
	var d := Vector2(pp.x - sp.x, pp.z - sp.z).length()
	stalker.path.assign([Vector3(pp.x, sp.y, pp.z)])
	stalker.moving = true
	stalker.global_position.y = lerp(sp.y, pp.y, 0.1)
	tension_goal = max(tension_goal, clamp(1.0 - d / 30.0, 0.2, 1.0))
	if d < 1.25:
		grab(seq)

# Gepackt: Tuch, Ruck, Schwarz. Danach klingelt es wieder.
func grab(tok: int, silent_restart := false) -> void:
	if grabbing or not ok(tok):
		return
	grabbing = true
	chase = false
	busy = true
	phase = "grab"
	freeze()
	var p = G.player
	stalker.halt()
	stalker.visible = false
	Sfx.play("cloth", 0.0, 1.0, "Self")
	Sfx.play("hit_dull", -8.0, 0.8, "Self")
	Sfx.play("muffled", -3.0, 1.0, "Self")
	Sfx.muffle(700.0)
	Sfx.tension = 1.0
	tension_goal = 1.0
	p.hands_play("grabbed_struggle", -1.0, 1.3, true, 0.05)
	p.kick(Vector3(30, G.rng.randf_range(-12, 12), 9))
	p.shake = 0.7
	p.fear = 1.0
	G.main.fx_tween("cloth_amt", 1.0, 0.22)
	G.main.fx_tween("tunnel", 0.8, 0.3)
	var tw := create_tween()
	tw.tween_property(p, "extra_rot", Vector3(26, 0, -10), 0.25)
	tw.parallel().tween_property(p, "extra_pos", Vector3(0, -0.12, 0), 0.3)
	await G.wait(0.5)
	if not ok(tok):
		return
	Sfx.play("muffled", -6.0, 1.1, "Self")
	Sfx.play("cloth", -4.0, 0.9, "Self")
	p.kick(Vector3(-14, 18, -12))
	await G.wait(0.7)
	if not ok(tok):
		return
	Sfx.play("cloth", -6.0, 1.1, "Self")
	p.kick(Vector3(10, -14, 14))
	create_tween().tween_property(p, "extra_pos", Vector3(0, -0.5, 0.15), 1.2)
	G.main.fx_tween("fade", 1.0, 1.1)
	Sfx.muffle(220.0)
	await G.wait(1.2)
	if not ok(tok):
		return
	# Schnitt: nichts mehr
	Sfx.stop_all(0.0, ["wind", "city"])
	Sfx.vol("wind", -60.0, 0.0)
	Sfx.vol("city", -60.0, 0.0)
	Sfx.silence_oneshots()
	Sfx.tension = 0.0
	tension_goal = 0.0
	p.hands_hide()
	G.main.fx("cloth_amt", 0.0)
	G.main.fx("tunnel", 0.0)
	await G.wait(2.6 if not silent_restart else 0.6)
	if not ok(tok):
		return
	_advance_after_grab()
	begin_loop()

func _advance_after_grab() -> void:
	match beat:
		1: beat = 2
		2: beat = 3
		3: beat = 4
		4: tries += 1
		10: beat = 11

# --- laufender Betrieb ------------------------------------------------------

func zone_at(p: Vector3) -> String:
	return w.zone_at(p)

func on_zone(z: String) -> void:
	zone = z
	var env_name := z
	if z == "deadend":
		env_name = "dusk"
	if not G.main.ENVS.has(env_name):
		env_name = "dusk"
	G.main.set_env(env_name, 1.2)
	acts.env_tweaks(z)
	var inside := z in ["class", "hall", "house", "memory_night", "rocket"]
	match z:
		"class":
			Sfx.room("class")
			Sfx.loop("room", "amb_class", -12.0, "Amb", 1.0)
		"hall":
			Sfx.room("hall")
			Sfx.loop("room", "amb_hall", -9.0, "Amb", 1.0)
		"house":
			Sfx.room("house")
			Sfx.loop("room", "amb_house", -8.0, "Amb", 1.0)
		"memory", "memory_night":
			Sfx.room("memory")
			Sfx.stop("room", 1.0)
		"void":
			Sfx.room("void")
			Sfx.stop("room", 1.0)
		"rocket":
			Sfx.room("rocket")
			Sfx.stop("room", 1.0)
		_:
			Sfx.room("out")
			Sfx.stop("room", 1.5)
	var city: bool = z in ["dusk", "deadend", "class", "hall", "house"]
	Sfx.amb_lowpass(900.0 if inside else 20000.0)
	Sfx.vol("wind", (-20.0 if inside else -9.0) if city else -60.0, 1.5)
	Sfx.vol("city", (-26.0 if inside else -15.0) if city else -60.0, 1.5)
	if beat == 11 and city:
		Sfx.vol("city", -60.0, 1.0)

func _on_step(surface: String, sprinting: bool) -> void:
	var s: String = STEP_MAP.get(surface, "concrete")
	Sfx.play("step_" + s, (-9.0 if sprinting else -13.0) + G.rng.randf_range(-1.5, 1.0), G.rng.randf_range(0.94, 1.06), "Steps")

func _process(dt: float) -> void:
	if get_tree().paused:
		return
	loop_t += dt
	var p = G.player
	# Ausloeser
	if not trig.is_empty() and phase in ["walk", "house", "free"]:
		var pp: Vector3 = p.global_position
		for t in trig.duplicate():
			var hit := false
			if t.has("box"):
				hit = (t.box as AABB).has_point(pp)
			else:
				hit = pp.distance_to(t.pos) < t.r
			if hit:
				trig.erase(t)
				(t.fn as Callable).call()
	_chase(dt)
	# Koerper: Herz, Atem, Zittern
	Sfx.tension = lerp(Sfx.tension, tension_goal, 1.0 - exp(-dt * 1.2))
	if phase == "walk" and not chase:
		tension_goal = max(0.0, tension_goal - dt * 0.04)
	Sfx.breath = lerp(Sfx.breath, clamp(p.exertion * 1.1, 0.0, 1.0), 1.0 - exp(-dt * 2.0))
	Sfx.panic = lerp(Sfx.panic, fear_goal, 1.0 - exp(-dt * 1.5))
	if not grabbing:
		p.fear = lerp(float(p.fear), max(fear_goal, Sfx.tension * 0.6), 1.0 - exp(-dt * 2.0))
	_ambience(dt)
	_lights(dt)

# Seltene Einzelgeraeusche aus der Ferne; ab Schleife 3 haengt eines davon wie eine kaputte Platte.
func _ambience(dt: float) -> void:
	if phase != "walk" and phase != "house":
		return
	var outside: bool = zone in ["dusk", "deadend"]
	if record_on and outside:
		record_t -= dt
		if record_t <= 0.0:
			record_t = 1.42
			Sfx.at("dog_1", Vector3(-70, 1, 26), -3.0, 1.0, 14.0, "World", 120.0)
	if busy or chase:
		return
	amb_t -= dt
	if amb_t > 0.0:
		return
	amb_t = G.rng.randf_range(7.0, 16.0)
	var pp: Vector3 = G.player.global_position
	var ang := G.rng.randf() * TAU
	var pos := pp + Vector3(cos(ang), 0.1, sin(ang)) * G.rng.randf_range(22.0, 40.0)
	if outside:
		var pick: String = ["crow", "dog_far", "crow", "car_pass", "church_bell", "creak"][G.rng.randi() % 6]
		if beat >= 10 and G.rng.randf() < 0.4:
			pick = ["whisper", "event", "radio_static"][G.rng.randi() % 3]
		Sfx.at(pick, pos + Vector3(0, 4, 0), -8.0, G.rng.randf_range(0.92, 1.05), 14.0, "World", 120.0)
	elif zone == "hall":
		var pick2: String = ["locker_slam", "creak", "vent", "knock"][G.rng.randi() % 4]
		Sfx.at(pick2, Vector3(G.rng.randf_range(4.0, 15.0), 1.5, 8.7), -12.0, G.rng.randf_range(0.9, 1.05), 8.0, "World", 80.0)
	elif zone == "house":
		Sfx.at("creak", pp + Vector3(G.rng.randf_range(-3, 3), 2.3, G.rng.randf_range(-3, 3)), -10.0, G.rng.randf_range(0.85, 1.0), 4.0)

func _lights(dt: float) -> void:
	# Flurlampe flackert, Laterne vor Nr. 17 ist tot, Fernseher flimmert
	lamp_flicker -= dt
	if lamp_flicker <= 0.0:
		lamp_flicker = G.rng.randf_range(0.04, 0.5)
		var l: OmniLight3D = w.lights["hall_1"]
		var on := G.rng.randf() < 0.62
		l.light_energy = 0.85 if on else 0.08
		if not on and zone == "hall" and G.rng.randf() < 0.5:
			Sfx.at("fluoro", l.global_position, -16.0, G.rng.randf_range(0.9, 1.1), 3.0)
		var d17: Dictionary = w.nodes["lamp17"]
		var spark := G.rng.randf() < 0.06
		(d17.light as OmniLight3D).light_energy = 1.4 if spark else 0.0
		(d17.glow as Node3D).visible = spark
	if tv_on:
		w.lights["tv"].light_energy = 0.35 + G.rng.randf() * 0.5

# --- Testhilfen -------------------------------------------------------------

func hands(anim: String, t: String = "0.5") -> void:
	G.player.hands_play(anim, float(t))

func jump(to: String) -> void:
	beat = int(to)
	begin_loop()

func scene(n: String) -> void:
	_test_scene(n)

func photo(id: String, name: String, dist: String = "1.2", yaw: String = "180", h: String = "1.5") -> void:
	acts.photo(id, name, float(dist), float(yaw), float(h))

func dbg(id: String) -> void:
	var n: NPC = npcs[id]
	print("DBG ", id, " ", n.ap.get_animation_list())

func mirror_test(who: String = "thomas") -> void:
	phase = "free"
	acts._mirror_show(who)
	w.lights["bed_lamp"].light_energy = 0.9
	await get_tree().create_timer(0.5).timeout
	var vp: SubViewport = w.nodes["mirror_vp"]
	vp.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/mirror_vp.png"))
	var n: NPC = npcs["m_thomas"]
	var cam: Camera3D = w.nodes["mirror_cam"]
	print("MIRROR npc=", n.global_position, " vis=", n.is_visible_in_tree(), " cam=", cam.global_position, " fwd=", -cam.global_transform.basis.z, " fov=", cam.fov, " cur=", cam.current, " mask=", cam.cull_mask)
	for m in n.model.find_children("*", "MeshInstance3D", true, false):
		print("MIRROR mesh layers=", m.layers, " vis=", m.is_visible_in_tree())

func bedtest() -> void:
	acts.bed(true)
	w.lights["bed_lamp"].light_energy = 0.9
	w.nodes["bed_glow"].visible = true
