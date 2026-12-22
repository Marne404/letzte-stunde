extends Node
# Die Szenen der Geschichte. Jede Funktion bekommt ein Token (tok); wird die Schleife neu gestartet,
# ist das Token veraltet und die Szene bricht ab.

var d                      # Regie
var w: World
var note_rect: TextureRect
var mirror_on := false
var passer_glitch := 0.0
var pound_on := false
var pound_t := 0.0
var pound_rate := 1.4
var swing_ride := 0.0      # Spieler sitzt auf der Schaukel
var _t := 0.0
var john_keep := false     # John haelt Abstand (Herbst-Erinnerung)
var john_gone := false
var alarm := false

const F := World.FLOOR_H
const DOOR_OUT := Vector3(-104.0, 1.2, 39.1)

func setup() -> void:
	note_rect = TextureRect.new()
	note_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	note_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	note_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	note_rect.anchor_left = 0.25
	note_rect.anchor_right = 0.75
	note_rect.anchor_top = 0.03
	note_rect.anchor_bottom = 0.79
	note_rect.modulate.a = 0.0
	note_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	G.ui.root.add_child(note_rect)
	G.ui.root.move_child(note_rect, 0)

func reset() -> void:
	john_home()
	pound_on = false
	mirror_on = false
	swing_ride = 0.0
	john_keep = false
	john_gone = false
	alarm = false
	passer_glitch = 0.0
	note_rect.modulate.a = 0.0
	for s in w.swings:
		s.amp = 0.0
	w.lights["rocket_a"].light_color = Color(0.6, 0.8, 1.0)
	w.lights["rocket_a"].light_energy = 0.7

func ok(tok: int) -> bool:
	return d.ok(tok)

func say(text: String, who := "") -> void:
	await G.ui.line(text, who)

func show_paper(tex: String, tok: int, wait_key := true) -> void:
	note_rect.texture = Real.art(tex) if Real.on else Mats.tex(tex)
	Sfx.play("paper", -6.0, 1.0, "Self")
	create_tween().tween_property(note_rect, "modulate:a", 1.0, 0.4)
	if wait_key:
		await G.wait(1.2)
		G.ui.hint("[E]  Weglegen")
		await d.wait_use(tok)
		G.ui.hint("")
		hide_paper()

func hide_paper() -> void:
	Sfx.play("paper", -10.0, 1.2, "Self")
	create_tween().tween_property(note_rect, "modulate:a", 0.0, 0.3)

# --- Klassenzimmer ----------------------------------------------------------

func class_intro(tok: int) -> void:
	var beat: int = d.beat
	Sfx.loop_at("clock", "clock", Vector3(0.1, 2.75, 3.5), -14.0, 2.5, 14.0)
	var teacher: NPC = d.npcs["teacher"]
	if beat == 11:
		# niemand mehr da. Nur noch die Stimme.
		G.main.fx("glitch", 0.25)
		Sfx.loop("dread", "drone_dread", -14.0, "Drone", 2.0)
		Sfx.play("radio_static", -14.0, 1.0, "UI")
		await G.wait(2.0)
		if not ok(tok): return
		await say("Thomas. Bleib sitzen.", "VATER")
		if not ok(tok): return
		await say("Da ist nichts, woran du dich erinnern müsstest.", "VATER")
		return
	await G.wait(1.4 if beat > 1 else 2.6)
	if not ok(tok): return
	Sfx.at("chalk", teacher.global_position + Vector3(-0.5, 1.5, 0), -8.0, 1.0, 4.0)
	teacher.play("Interact", 0.2)
	await G.wait(1.6)
	if not ok(tok): return
	teacher.play("Idle_Loop", 0.4)
	await say("… und damit Schluss für heute. Der Rest bleibt sitzen.", "LEHRER")
	if not ok(tok): return
	if beat == 10:
		await say("John. Du kannst gehen.", "LEHRER")
		if not ok(tok): return
		Sfx.play("glitch", -8.0, 1.0, "UI")
		G.main.fx("glitch", 0.5)
		G.main.fx_tween("glitch", 0.0, 0.8)
		await G.wait(1.0)
		if not ok(tok): return
		await say("… Thomas. Du kannst gehen.", "LEHRER")
		if not ok(tok): return
		d.think("Er hat „John“ gesagt.")
		return
	await say("Thomas. Du kannst gehen.", "LEHRER")
	if not ok(tok): return
	match beat:
		1:
			pass
		2:
			d.think("… Das hat er doch eben schon gesagt.")
		3:
			d.tension_goal = 0.45
			G.main.fx("tunnel", 0.5)
			G.main.fx_tween("tunnel", 0.0, 3.0)
			Sfx.play("pulse", -10.0, 1.0, "Self")
			d.think("Mein Bauch zieht sich zusammen. Noch bevor ich weiß, warum.")
		4:
			d.tension_goal = 0.5
			if d.tries == 0:
				d.think("Ich kenne diesen Weg. Ich kenne sein Ende.")
			elif d.tries == 1:
				d.think("Schneller. Diesmal schneller.")
			else:
				d.think("Rennen, sobald ich um die Ecke bin. Nicht umdrehen.")

# --- Ausloeser auf dem Heimweg ----------------------------------------------

func on_hall(tok: int) -> void:
	if not ok(tok): return
	match d.beat:
		2:
			await G.wait(1.5)
			if ok(tok): d.think("Die Lampe. Sie flackert genau wie vorhin.")
		10:
			_locker_note(tok)
		11:
			_exit_to_house(tok)
			await G.wait(1.0)
			if not ok(tok): return
			await say("Du bist das heile Gehirn, Thomas. Das saubere. Bleib sauber.", "VATER")

func on_yard(tok: int) -> void:
	if not ok(tok): return
	match d.beat:
		1:
			await G.wait(2.0)
			if ok(tok): d.think("Schon fast dunkel. Nach Hause.")
		4:
			await G.wait(1.0)
			if ok(tok): d.think("Nicht hier. An der Ecke. Dann rennen.")

func on_street(tok: int) -> void:
	if not ok(tok): return
	var ps: NPC = d.npcs["passer"]
	var beat: int = d.beat
	if ps.visible and not ps.treadmill:
		ps.go([w.anchors["passerby_c1"], w.anchors["passerby_c2"], w.anchors["passerby_end"]], 1.18)
	passer_glitch = 2.9 if beat >= 3 and beat < 10 else 0.0
	if beat >= 3:
		d.record_on = true
		d.record_t = 2.0
	await G.wait(3.5)
	if not ok(tok): return
	match beat:
		1: d.think("Zu still heute. Kein Auto. Kaum ein Mensch.")
		2: d.think("Dieselbe Frau. Derselbe Schritt.")
		3: d.think("Der Hund. Immer dasselbe Bellen. Wie eine Platte, die hängt.")
		10: d.think("Sie läuft auf der Stelle. Sie ist immer auf der Stelle gelaufen.")

func on_deadend(tok: int) -> void:
	if not ok(tok): return
	G.main.fx("glitch", 0.2)
	G.main.fx_tween("glitch", 0.0, 2.5)
	Sfx.play("stutter", -14.0, 1.0, "UI")
	if d.beat <= 2:
		d.think("Hier ging es doch weiter. Oder?")
	else:
		d.think("Die Straße hört einfach auf. Als hätte sich niemand an den Rest erinnert.")

func on_corner(tok: int) -> void:
	if not ok(tok): return
	match d.beat:
		2:
			d.think("Der dunkle Wagen da hinten. Stand der gestern auch schon da? … Gestern?")
		3:
			G.player.show_key(true)
			Sfx.play("keys_out", -8.0, 1.0, "Self")
			await G.wait(1.4)
			if ok(tok): d.think("Der Schlüssel. Ich halte ihn schon in der Hand. Wofür?")
		4:
			G.player.show_key(true)
			Sfx.play("keys_out", -8.0, 1.0, "Self")
		10:
			flash2(tok)

func on_birkenweg(tok: int) -> void:
	if not ok(tok): return
	match d.beat:
		4:
			# Er kommt von hinten. Wer rennt, schafft es.
			var spd: float = max(3.3, 3.9 - 0.3 * d.tries)
			G.player.stamina = max(G.player.stamina, 0.9)      # Adrenalin
			d.stalker_start(Vector3(-41.5, 0.05, 46.5), spd, true)
			Sfx.play("sting", -6.0, 1.0, "UI")
			Sfx.loop("dread", "drone_dread", -12.0, "Drone", 0.6)
			d.tension_goal = 0.8
			d.fear_goal = 0.5
			d.think("LAUF.", 2.0)
			G.ui.hint("[SHIFT]  Rennen")
			await G.wait(4.0)
			G.ui.hint("")
		10:
			john_walk(tok)

func on_near_house(tok: int) -> void:
	if not ok(tok): return
	if d.beat <= 3:
		# Er steigt hinter dem Wagen hervor. Schritte im Ruecken.
		Sfx.at("van_shut", w.anchors["van"], -4.0, 1.0, 8.0)
		await G.wait(0.9)
		if not ok(tok) or d.grabbing: return
		d.stalker_start(w.anchors["van"] + Vector3(2.9, 0, 0.6), 1.55 if d.beat < 3 else 1.9)
		d.tension_goal = 0.35

func setup_door(tok: int) -> void:
	var fd: Door = w.doors["front"]
	var use := {}
	match d.beat:
		1, 2:
			use = {"label": "[E] halten   Schlüssel suchen", "hold": 3.4,
				"start": func():
					Sfx.play("keys_fumble", -6.0, 1.0, "Self")
					d.tension_goal = 0.55,
				"fn": func(): _door_early(tok)}
		3:
			use = {"label": "[E] halten   Aufschließen", "hold": 1.1,
				"start": func(): Sfx.at("unlock", DOOR_OUT, -4.0, 1.0, 3.0),
				"fn": func(): _door_reflex(tok)}
		4:
			use = {"label": "[E] halten   Aufschließen", "hold": 0.75,
				"start": func(): Sfx.at("unlock", DOOR_OUT, -4.0, 1.15, 3.0),
				"fn": func(): _door_run(tok)}
		_:
			use = {"label": ""}
	use["id"] = "front"
	fd.body.set_meta("use", use)

func _door_early(tok: int) -> void:
	if not ok(tok) or d.grabbing: return
	Sfx.play("keys_jingle", -6.0, 1.0, "Self")
	G.player.show_key(true)
	d.think("Da.", 1.0)
	await G.wait(0.55)
	d.grab(tok)

func _door_reflex(tok: int) -> void:
	if not ok(tok) or d.grabbing: return
	var fd: Door = w.doors["front"]
	fd.open(0.5, 16.0, false)
	Sfx.at("door_creak", DOOR_OUT, -4.0, 1.0, 3.0)
	await G.wait(0.6)
	d.grab(tok)

func _door_run(tok: int) -> void:
	if not ok(tok) or d.grabbing: return
	var fd: Door = w.doors["front"]
	fd.locked = false
	fd.open(0.3, -1000.0, false)
	Sfx.at("door_k_open", DOOR_OUT, -2.0, 1.1, 4.0)
	G.player.show_key(false)
	G.player.hands_play("door_push", -1.0, 1.6, false, 0.05)
	fd.body.set_meta("use", {"label": "", "id": "front"})
	d.when_in(Vector3(-105.0, -1, 30), Vector3(-103.0, 4, 38.2), func(): house(tok))

# Passantin, Fernseher, Klopfen
func _process(dt: float) -> void:
	_t += dt
	if get_tree().paused:
		return
	if passer_glitch > 0.0:
		var ps: NPC = d.npcs["passer"]
		# erst auf dem geraden Stueck nach Norden: ein Haenger wie bei einer springenden Platte
		if ps.visible and ps.moving and ps.path.size() == 1:
			passer_glitch -= dt
			if passer_glitch <= 0.0:
				passer_glitch = 2.9
				ps.global_position.z += 0.72      # genau ein Schritt zurueck, derselbe Schritt noch einmal
				ps.glitch(0.5)
				create_tween().tween_method(ps.glitch, 0.5, 0.0, 0.3)
				Sfx.at("stutter", ps.global_position + Vector3(0, 1.2, 0), -14.0, 1.0, 5.0)
	if pound_on:
		pound_t -= dt
		if pound_t <= 0.0:
			pound_t = pound_rate * G.rng.randf_range(0.75, 1.2)
			_pound()
	if Real.on:
		_mirror_real()
	elif mirror_on:
		_mirror_cam()
	if swing_ride > 0.0:
		var a := sin(_t * 2.2) * 0.3 * swing_ride
		G.player.extra_rot = Vector3(rad_to_deg(-a) * 0.6, 0, 0)
		G.player.extra_pos = Vector3(0, (1.0 - cos(a)) * 1.9 * 0.6, sin(a) * 1.9 * 0.5)
	if john_keep and not john_gone:
		var j: NPC = d.npcs["john"]
		var pp: Vector3 = G.player.global_position
		var dist := pp.distance_to(j.global_position)
		if dist < 7.0 and not j.moving:
			var away := (j.global_position - pp)
			away.y = 0.0
			var tgt := WorldSets.MEM + Vector3(0, 0, -15.5)
			j.go([tgt], 2.1)
	if alarm:
		var on := fmod(_t, 1.0) < 0.5
		w.lights["rocket_a"].light_color = Color(1.0, 0.2, 0.15) if on else Color(0.3, 0.05, 0.05)
		w.lights["rocket_a"].light_energy = 1.2 if on else 0.4

func _pound() -> void:
	var fd: Door = w.doors["front"]
	Sfx.at("pound", Vector3(-104.0, 1.2, 38.95), 2.0, G.rng.randf_range(0.9, 1.05), 7.0, "World", 80.0)
	fd.shake(G.rng.randf_range(1.5, 3.5))
	var pp: Vector3 = G.player.global_position
	var near: float = clamp(1.0 - pp.distance_to(Vector3(-104, F, 39)) / 9.0, 0.15, 1.0)
	G.player.kick(Vector3(G.rng.randf_range(-3, 3), G.rng.randf_range(-3, 3), G.rng.randf_range(-2, 2)) * near)
	w.lights["hall_door"].light_energy = 0.1
	create_tween().tween_property(w.lights["hall_door"], "light_energy", 0.35, 0.3)

# --- Das Haus ---------------------------------------------------------------

func bed(on: bool) -> void:
	if not on:
		d.hide_npc("jerry")
		d.hide_npc("ruth")
		return
	var lie := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	var i := 0
	for id in ["jerry", "ruth"]:
		var n: NPC = d.place(id, Vector3.ZERO, 0.0, "Idle_Loop", 2)
		n.freeze = true
		n.silent = true
		n.pose("Idle_Loop", 0.3)
		var z := 31.5 if i == 0 else 32.4
		var len: float = 1.72 if i == 0 else 1.6
		n.transform = Transform3D(lie, Vector3(-98.6 - len, F + 0.6, z))
		n.set_sink(Vector3(-99.02, F + 0.46, 1.0), Vector3(0, 0, 0.03))
		i += 1

func house(tok: int) -> void:
	if not ok(tok): return
	d.phase = "house"
	d.chase = false
	d.busy = true
	d.stalker.halt()
	d.stalker.visible = false
	var fd: Door = w.doors["front"]
	var p = G.player
	p.hands_hide()
	# Tuer zu. Riegel vor.
	fd.close(0.18, true, true)
	fd.locked = true
	fd.body.set_meta("use", {"label": "", "id": "front"})
	Sfx.at("latch", Vector3(-104, 1.1, 38.9), -3.0, 1.0, 3.0)
	p.kick(Vector3(-6, 0, 3))
	Sfx.stop("dread", 0.5)
	Sfx.loop("house_drone", "drone_low", -15.0, "Drone", 2.0)
	d.tension_goal = 0.75
	d.fear_goal = 0.7
	d.tv_on = true
	Sfx.loop_at("tv", "tv_static", Vector3(-105.9, F + 0.9, 34.7), -13.0, 2.0, 12.0)
	Sfx.loop_at("fridge", "fridge", Vector3(-98.8, F + 0.8, 34.0), -20.0, 1.5, 8.0)
	Sfx.loop_at("sleep", "sleep_breath", w.anchors["bed_heads"], -9.0, 1.6, 7.0)
	await G.wait(1.3)
	if not ok(tok): return
	# Er ist an der Tuer.
	pound_rate = 1.5
	pound_t = 0.0
	pound_on = true
	await G.wait(1.6)
	if not ok(tok): return
	Sfx.play("muffled", -9.0, 1.15, "Self")
	await say("MAMA! PAPA! Da ist jemand an der Tür!")
	if not ok(tok): return
	d.think("Sie schlafen. Hinten. Ich muss sie wecken.")
	# Schlafzimmer
	d.when_in(Vector3(-102.7, -1, 30.2), Vector3(-98.2, 4, 33.3), func(): _bedroom(tok))
	await G.wait(14.0)
	if ok(tok) and d.phase == "house" and not d.flag_bed:
		d.think("Das Schlafzimmer. Hinten rechts.")

func _bedroom(tok: int) -> void:
	if not ok(tok): return
	d.flag_bed = true
	var p = G.player
	pound_rate = 1.0
	p.speed_mult = 0.6
	p.allow_sprint = false
	await say("Papa? Wach auf! Bitte!")
	if not ok(tok): return
	# ans Bett, neben das Kopfende
	d.freeze()
	p.assist_target = w.anchors["bed_heads"] + Vector3(0, -0.1, -0.3)
	p.assist_strength = 2.2
	await d.walk_to(tok, Vector3(-101.1, 0, 30.8), 1.1, 4.0)
	if not ok(tok): return
	await d.walk_to(tok, Vector3(-99.5, 0, 30.7), 0.9, 5.0)
	if not ok(tok): return
	p.assist_strength = 4.0
	await G.wait(1.3)
	if not ok(tok): return
	Sfx.play("sting", -9.0, 0.7, "UI")
	Sfx.play("mirror_tone", -16.0, 1.0, "Drone")
	G.main.fx("tunnel", 0.5)
	await say("Das … das ist nicht Papa.")
	if not ok(tok): return
	await say("Onkel Jerry? Tante Ruth?")
	if not ok(tok): return
	await say("Warum liegt ihr in unserem Bett?")
	if not ok(tok): return
	pound_rate = 0.7
	Sfx.at("wood_hit", Vector3(-104, 1.2, 38.9), 0.0, 0.9, 7.0)
	d.think("Das ist nicht unser Bett. Das ist nicht mein Zuhause.")
	await G.wait(2.6)
	if not ok(tok): return
	# Der Spiegel, direkt neben mir
	_mirror_show("thomas")
	var mp: Vector3 = w.anchors["mirror"]
	p.assist_target = mp
	p.assist_strength = 2.6
	G.main.fx_tween("tunnel", 0.2, 2.0)
	await d.walk_to(tok, Vector3(mp.x + 0.1, 0, 30.74), 0.7, 4.0)
	if not ok(tok): return
	Sfx.loop("mirror", "mirror_tone", -10.0, "Drone", 1.5)
	await G.wait(1.6)
	if not ok(tok): return
	await say("Mein Gesicht —")
	if not ok(tok): return
	await _mirror_morph(tok)
	if not ok(tok): return
	await say("… John?")
	if not ok(tok): return
	# Die Tuer bricht.
	pound_on = false
	Sfx.at("door_break", Vector3(-104, 1.2, 38.9), 4.0, 1.0, 9.0, "World", 80.0)
	fd_burst()
	p.kick(Vector3(-10, 14, 5))
	p.assist_strength = 0.0
	p.assist_target = null
	Sfx.stop("mirror", 0.2)
	d.fear_goal = 1.0
	d.tension_goal = 1.0
	var s: NPC = d.place("stalker", Vector3(-104.0, F, 38.2), 0.0, "Idle_Loop", 3)
	s.anim_walk = "Sprint_Loop"
	s.walk_ref = 5.2
	s.step_len = 1.0
	s.step_sound = "step_wood"
	s.step_db = 2.0
	s.go([Vector3(-104.0, F, 32.0), Vector3(-102.4, F, 32.0)], 5.0)
	await G.wait(0.5)
	if not ok(tok): return
	p.assist_target = Vector3(-102.9, F + 1.6, 32.0)
	p.assist_strength = 7.0
	await G.wait(1.15)
	if not ok(tok): return
	# Schlag.
	s.halt()
	s.face_point(p.global_position, true)
	s.global_position = p.global_position + (Vector3(-102.9, F, 32.0) - p.global_position).normalized() * 0.95
	s.global_position.y = F
	s.play("Punch_Cross", 0.05, 1.5)
	await G.wait(0.28)
	if not ok(tok): return
	Sfx.play("punch", 2.0, 0.8, "Self")
	Sfx.play("hit_dull", 3.0, 0.7, "Self")
	G.main.fx("white", 1.0)
	p.kick(Vector3(40, 30, 25))
	p.hands_play("death_fall", -1.0, 1.4, false, 0.0)
	p.assist_strength = 0.0
	p.assist_target = null
	create_tween().tween_property(p, "extra_pos", Vector3(0, -1.1, 0), 0.5).set_ease(Tween.EASE_IN)
	create_tween().tween_property(p, "extra_rot", Vector3(-30, 0, 55), 0.5)
	await G.wait(0.09)
	G.main.fx("white", 0.0)
	G.main.fx("fade", 1.0)
	Sfx.stop_all(0.0, ["wind", "city"])
	Sfx.vol("wind", -60.0, 0.0)
	Sfx.vol("city", -60.0, 0.0)
	Sfx.silence_oneshots()
	Sfx.play("body_fall", -2.0, 1.0, "Self")
	Sfx.loop("tinnitus", "tinnitus", -14.0, "Self", 0.05)
	Sfx.tension = 0.0
	d.tension_goal = 0.0
	d.fear_goal = 0.0
	mirror_on = false
	await G.wait(3.5)
	if not ok(tok): return
	flash1(tok)

func fd_burst() -> void:
	var fd: Door = w.doors["front"]
	fd.locked = false
	fd.open(0.15, 118.0, false)

func _mirror_show(who: String) -> void:
	(d.npcs["m_thomas"] as NPC).visible = who == "thomas"
	(d.npcs["m_john"] as NPC).visible = who == "john"
	(w.nodes["mirror_vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mirror_on = true

func _mirror_cam() -> void:
	var mp: Vector3 = w.anchors["mirror"]
	var eye: Vector3 = G.player.cam.global_position
	var l := eye - mp
	l.z = max(0.35, l.z)
	var cam: Camera3D = w.nodes["mirror_cam"]
	var b := WorldSets.BOOTH
	cam.global_position = b + Vector3(l.x, eye.y - F, l.z)
	# etwas herangezoomt und auf Kopfhoehe gezielt, damit das Gesicht lesbar bleibt
	cam.look_at(b + Vector3(l.x * 0.5, 1.5, -l.z * 0.5), Vector3.UP)
	var dist: float = Vector2(l.x, l.z).length()
	cam.fov = clamp(rad_to_deg(2.0 * atan(0.7 / max(0.3, dist))) / 1.9, 12.0, 70.0)
	for id in ["m_thomas", "m_john"]:
		var n: NPC = d.npcs[id]
		n.position = b + Vector3(l.x, 0.17 if id == "m_john" else 0.0, -l.z)
		n.face_point(n.position + Vector3(-l.x, 0, l.z) + Vector3(0, 0, 0.001), true)
	var bl: OmniLight3D = w.lights["booth"]
	bl.position = b + Vector3(l.x + 0.9, 1.7, -l.z + 1.1)
	bl.light_energy = 2.6
	bl.omni_range = 4.0

# Realistische Fassung: echter Spiegel. Die zweite Kamera steht gespiegelt hinter der Wand, ihre Bildebene ist die
# Spiegelflaeche; Thomas (oder John) steht unsichtbar fuer die Hauptkamera genau dort, wo der Spieler steht.
var _mir := false

func mirror_gfx(v: bool) -> void:
	var vp: SubViewport = w.nodes["mirror_vp"]
	var cam: Camera3D = w.nodes["mirror_cam"]
	var mat: ShaderMaterial = w.nodes["mirror_mat"]
	vp.size = Vector2i(400, 560) if v else Vector2i(150, 210)
	vp.msaa_3d = Viewport.MSAA_2X if v else Viewport.MSAA_DISABLED
	cam.projection = Camera3D.PROJECTION_FRUSTUM if v else Camera3D.PROJECTION_PERSPECTIVE
	cam.cull_mask = (1 | 2 | WorldSets.L_BOOTH | Real.LAYER) if v else WorldSets.L_BOOTH
	mat.shader = load("res://shaders/real/mirror.gdshader") if v else preload("res://shaders/mirror.gdshader")
	mat.set_shader_parameter("view", vp.get_texture())
	G.player.cam.cull_mask = 0xFFFFF & ~WorldSets.L_BOOTH if v else 0xFFFFF
	_mir = false
	if not v:
		cam.near = 0.1
		cam.far = 30.0
	if not mirror_on:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _mirror_real() -> void:
	var mp: Vector3 = w.anchors["mirror"]
	var eye: Vector3 = G.player.cam.global_position
	var near_m: bool = eye.x > -103.4 and eye.x < -98.0 and eye.z > mp.z + 0.05 and eye.z < 33.4 and absf(eye.y - mp.y) < 3.0
	var vp: SubViewport = w.nodes["mirror_vp"]
	if near_m != _mir:
		_mir = near_m
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if near_m else SubViewport.UPDATE_DISABLED
	if not near_m:
		return
	var cam: Camera3D = w.nodes["mirror_cam"]
	if cam.projection != Camera3D.PROJECTION_FRUSTUM:
		mirror_gfx(true)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_mir = true
	var dz: float = max(0.12, eye.z - mp.z)
	cam.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(eye.x, eye.y, mp.z - dz))
	cam.set_frustum(1.4, Vector2(eye.x - mp.x, mp.y - eye.y), dz + 0.012, 14.0)
	var bl: OmniLight3D = w.lights["booth"]
	bl.light_energy = 0.0
	if mirror_on:
		for id in ["m_thomas", "m_john"]:
			var n: NPC = d.npcs[id]
			n.global_position = Vector3(eye.x, F, eye.z)
			n.face_point(Vector3(mp.x, F, mp.z), true)
		bl.global_position = Vector3(eye.x + 0.75, F + 1.75, eye.z - min(1.1, dz * 0.8))
		bl.light_energy = 1.3
		bl.omni_range = 3.5

func _mirror_morph(tok: int) -> void:
	var mat: ShaderMaterial = w.nodes["mirror_mat"]
	var mt: NPC = d.npcs["m_thomas"]
	var mj: NPC = d.npcs["m_john"]
	Sfx.play("riser", -10.0, 1.0, "UI")
	var steps := 34
	for i in steps:
		if not ok(tok): return
		var k := float(i) / steps
		mat.set_shader_parameter("flicker", 0.25 + k * 0.75)
		var john := G.rng.randf() < k * k * 1.15
		mt.visible = not john
		mj.visible = john
		mt.glitch(k * 0.5)
		mj.glitch((1.0 - k) * 0.5)
		G.main.fx("glitch", k * 0.35)
		if i % 5 == 0:
			Sfx.play("glitch", -14.0 + k * 6.0, G.rng.randf_range(0.8, 1.3), "UI")
		await G.wait(lerp(0.2, 0.05, k))
	mt.visible = false
	mj.visible = true
	mj.glitch(0.0)
	mat.set_shader_parameter("flicker", 0.12)
	G.main.fx("glitch", 0.0)
	await G.wait(0.9)

# --- Erinnerung 1: der Spielplatz -------------------------------------------

func _to_memory(pos: Vector3, yaw: float, zone: String) -> void:
	var p = G.player
	d.reset_world()
	d.phase = "free"
	d.busy = true
	G.main.fx("fade", 1.0)
	G.main.osd_mode = "off"
	p.seated = false
	p.teleport(pos, yaw)
	p.eye = 1.3
	p.eye_target = 1.3
	p.speed_mult = 0.8
	p.allow_sprint = false
	G.main.zone_lock = zone
	G.main.zone = ""

func flash1(tok: int) -> void:
	if not ok(tok): return
	var p = G.player
	_to_memory(w.anchors["mem_start"], 0.0, "memory")
	Sfx.stop("tinnitus", 3.0)
	Sfx.loop("mem", "drone_memory", -14.0, "Drone", 3.0)
	Sfx.loop("mbox", "musicbox", -13.0, "Drone", 4.0)
	Sfx.loop("birds", "amb_birds", -10.0, "Amb", 3.0)
	Sfx.loop("kids", "amb_kids_far", -14.0, "Amb", 3.0)
	Sfx.loop("cic", "amb_cicadas", -20.0, "Amb", 3.0)
	# John auf der Schaukel
	var sw: Array = w.nodes["mem_swings"]
	sw[0].amp = 0.38
	sw[1].amp = 0.05
	var j: NPC = _john_on_swing(sw[0])
	G.main.exp_lock = 2.6
	G.main.fx("white", 1.0)
	G.main.fx("fade", 0.0)
	G.main.fx_tween("white", 0.0, 3.5)
	create_tween().tween_property(G.main, "exp_lock", 1.25, 4.0)
	await G.wait(1.5)
	if not ok(tok): return
	d.release()
	await say("Sommer. Vier Jahre früher.")
	if not ok(tok): return
	G.main.exp_lock = -1.0
	Sfx.at("laugh_child", j.global_position, -6.0, 1.0, 6.0)
	await say("Thomas! Komm, die zweite ist frei!", "JOHN")
	if not ok(tok): return
	var seat: Node3D = sw[1].pivot
	var done := [false]
	d.usable("swing", seat.global_position + Vector3(0, -1.6, 0), Vector3(0.9, 1.6, 0.9), {"label": "[E]  Schaukeln", "fn": func(): done[0] = true})
	while ok(tok) and not done[0]:
		await get_tree().process_frame
	if not ok(tok): return
	d.unuse("swing")
	d.freeze(true)
	p.teleport(seat.global_position + Vector3(0, -2.35, 0.1), 0.0)
	p.seated = true
	p.seat_yaw = 0.0
	p.eye_target = 1.25
	Sfx.loop_at("swing", "swing", seat.global_position, -8.0, 3.0, 20.0)
	create_tween().tween_property(self, "swing_ride", 1.0, 3.0)
	await G.wait(2.5)
	if not ok(tok): return
	Sfx.at("giggle", j.global_position, -6.0, 1.0, 6.0)
	await say("Wer höher kommt, gewinnt!", "JOHN")
	if not ok(tok): return
	await say("Papa sagt, er und dein Vater bauen was, das die ganze Welt rettet.", "JOHN")
	if not ok(tok): return
	await say("Wenn die Welt gerettet ist, bauen wir das Baumhaus. Versprochen?", "JOHN")
	if not ok(tok): return
	await say("Versprochen.")
	if not ok(tok): return
	await G.wait(1.2)
	if not ok(tok): return
	# Schnitt. Derselbe Ort, alles Farbe weg.
	Sfx.play("stutter", -6.0, 1.0, "UI")
	G.main.fx("glitch", 0.9)
	G.main.fx("blocks", 0.5)
	await G.wait(0.45)
	if not ok(tok): return
	Sfx.stop("birds", 0.0)
	Sfx.stop("kids", 0.0)
	Sfx.stop("cic", 0.0)
	Sfx.stop("mbox", 0.0)
	Sfx.stop("swing", 0.0)
	swing_ride = 0.0
	p.extra_rot = Vector3.ZERO
	p.extra_pos = Vector3.ZERO
	p.seated = false
	p.teleport(w.anchors["mem_start"], 0.0)
	p.eye = 1.3
	p.eye_target = 1.3
	w.nodes["mem_summer"].visible = false
	w.nodes["mem_winter"].visible = true
	sw[0].amp = 0.03
	sw[1].amp = 0.02
	j.rotation = Vector3.ZERO
	_autumn(true)
	Sfx.loop("wind2", "wind", -10.0, "Amb", 0.5)
	Sfx.loop("mbox", "musicbox_slow", -17.0, "Drone", 2.0)
	G.main.fx("glitch", 0.0)
	G.main.fx("blocks", 0.0)
	j.play("Sitting_Idle_Loop", 0.0, 0.25)
	await G.wait(1.2)
	if not ok(tok): return
	d.release()
	await say("Herbst. Derselbe Spielplatz.")
	if not ok(tok): return
	await say("John! Wo warst du die ganze Woche?")
	if not ok(tok): return
	# Er steht auf, sobald man naeher kommt, und geht. Dreht sich nie um.
	_john_off_swing(j)
	john_keep = true
	john_gone = false
	var asked := false
	var t0 := 0.0
	while ok(tok) and not john_gone:
		await get_tree().process_frame
		t0 += get_process_delta_time()
		if j.moving and not asked:
			asked = true
			_ask_john(tok)
		if (j.moving and j.global_position.z < WorldSets.MEM.z - 14.5) or t0 > 40.0:
			john_gone = true
	if not ok(tok): return
	john_keep = false
	j.glitch(1.0)
	Sfx.at("glitch", j.global_position, -6.0, 0.8, 8.0)
	await G.wait(0.35)
	d.hide_npc("john")
	await G.wait(1.5)
	if not ok(tok): return
	await say("Er hat nie wieder ein Wort mit mir gesprochen.")
	if not ok(tok): return
	# Der Zettel an der Laterne
	w.nodes["mem_poster"].visible = true
	Sfx.play("sting", -12.0, 0.6, "UI")
	var read := [false]
	var pp: Vector3 = w.anchors["mem_poster"]
	d.usable("poster", pp, Vector3(0.9, 1.4, 0.7), {"label": "[E]  Ansehen", "fn": func(): read[0] = true})
	p.assist_target = pp
	p.assist_strength = 1.5
	await G.wait(1.6)
	p.assist_strength = 0.0
	p.assist_target = null
	d.think("An der Laterne. Ein Zettel.")
	while ok(tok) and not read[0]:
		await get_tree().process_frame
	if not ok(tok): return
	d.unuse("poster")
	d.freeze(true)
	show_paper("missing_big", tok, false)
	await G.wait(1.5)
	if not ok(tok): return
	await say("Drei Wochen später hing sein Gesicht an jeder Laterne.")
	if not ok(tok): return
	await say("Niemand hat mir je gesagt, warum.")
	if not ok(tok): return
	await say("Und irgendwann habe ich aufgehört zu fragen.")
	if not ok(tok): return
	await say("Ich hatte ihn vergessen. Ich hatte John vergessen.")
	if not ok(tok): return
	hide_paper()
	await G.main.fx_tween("fade", 1.0, 2.0).finished
	Sfx.stop_all(2.0, ["wind", "city"])
	_autumn(false)
	await G.wait(2.0)
	if not ok(tok): return
	await G.ui.sys_type("> SUBSTRAT B: AFFEKTSPITZE ERKANNT\n> TRAUER-INDEX 0.00 -> 0.31\n> STABILITAET 99.6 %\n> NEUSTART", 30.0, 2.2)
	if not ok(tok): return
	await G.wait(0.8)
	d.beat = 10
	d.begin_loop()

func _autumn(on: bool) -> void:
	if on:
		G.main.env_override("desat", 0.85)
		G.main.env_override("amb", Color(0.5, 0.52, 0.58))
		G.main.env_override("amb_e", 0.55)
		G.main.env_override("sun_e", 0.12)
		G.main.env_override("fill_e", 0.3)
		G.main.env_override("fog", Color(0.5, 0.52, 0.56))
		G.main.env_override("fog_b", 26.0)
		G.main.env_override("top", Color(0.4, 0.42, 0.46))
		G.main.env_override("mid", Color(0.5, 0.52, 0.55))
		G.main.env_override("hor", Color(0.58, 0.58, 0.6))
		G.main.env_override("grade", Color(0.94, 0.97, 1.04))
		G.main.env_override("key", 0.3)
		G.main.env_override("r_sky", "kloofendal_overcast_puresky")
		G.main.env_override("r_mul", Color(0.9, 0.9, 0.9))
		G.main.env_override("r_grade", Color(0.985, 0.99, 1.0))
		G.main.env_override("r_desat", 0.42)
		G.main.env_override("r_key", 0.33)
		G.main.env_override("r_fog", Color(0.42, 0.44, 0.47))
		G.main.env_override("r_fog_b", 110.0)
		G.main._env_rate = 30.0

func _ask_john(tok: int) -> void:
	await say("John? Hab ich was falsch gemacht?")
	if not ok(tok): return
	await G.wait(1.5)
	if not ok(tok) or john_gone: return
	await say("JOHN!")

func _john_on_swing(sw: Dictionary) -> NPC:
	var j: NPC = d.place("john", Vector3.ZERO, 0.0, "Sitting_Idle_Loop", 1)
	j.freeze = true
	j.silent = true
	j.get_parent().remove_child(j)
	(sw.pivot as Node3D).add_child(j)
	j.position = Vector3(0, -1.9 - 0.36, 0.1)
	j.rotation = Vector3(0, PI, 0)
	return j

func _john_off_swing(j: NPC) -> void:
	var gp := j.global_position
	j.get_parent().remove_child(j)
	w.add_child(j)
	j.global_position = Vector3(gp.x, 0.0, gp.z - 0.5)
	j.rotation = Vector3.ZERO
	j.freeze = false
	j.silent = false
	j.step_sound = "step_gravel"
	j.step_db = -8.0
	j.play("Idle_Loop", 0.4)
	j.face(0.0)

func john_home() -> void:
	# falls John noch an einer Schaukel haengt: zurueck in die Welt
	var j: NPC = d.npcs["john"]
	if j.get_parent() != w:
		j.get_parent().remove_child(j)
		w.add_child(j)
		j.rotation = Vector3.ZERO

# --- Kollaps 1: Zettel, Flur-Erinnerung, Johns Heimweg -----------------------

func _locker_note(tok: int) -> void:
	# Spind Nr. 14: ein Zettel, den Thomas nie bekommen hat
	var pos := Vector3(-3.0, 1.2, 9.75)
	var gl: Node3D = Props.glow(w, pos + Vector3(0, 0.2, -0.1), 0.5, Color(1.0, 0.85, 0.5))
	var read := [false]
	d.usable("locker", pos, Vector3(0.6, 1.6, 0.5), {"label": "[E]  Zettel im Spind", "fn": func(): read[0] = true})
	while ok(tok) and not read[0]:
		await get_tree().process_frame
	gl.queue_free()
	if not ok(tok): return
	d.unuse("locker")
	d.freeze(true)
	Sfx.at("locker_slam", pos, -10.0, 1.2, 3.0)
	G.player.hands_play("read_note", 0.55)
	await show_paper("note_john", tok)
	G.player.hands_hide()
	if not ok(tok): return
	d.release()
	await say("Den habe ich nie bekommen.")
	if not ok(tok): return
	await say("„Dein Vater ist gefährlich.“ … Meiner?")

func flash2(tok: int) -> void:
	if not ok(tok): return
	var p = G.player
	var back: Vector3 = p.global_position
	var back_yaw: float = rad_to_deg(p.yaw)
	d.busy = true
	d.freeze()
	Sfx.play("stutter", -6.0, 1.0, "UI")
	Sfx.play("whoosh_rev", -6.0, 1.0, "UI")
	G.main.fx("glitch", 0.8)
	await G.main.fx_tween("white", 1.0, 0.5).finished
	if not ok(tok): return
	var saved_trig: Array = d.trig.duplicate()
	var saved_rec: bool = d.record_on
	d.record_on = false
	d.hide_npc("passer")
	G.main.fx("glitch", 0.0)
	p.teleport(w.anchors["hallm_start"], 0.0)
	p.eye = 1.25
	p.eye_target = 1.25
	p.speed_mult = 0.5
	p.allow_sprint = false
	p.hands_hide()
	G.main.osd_mode = "off"
	G.main.zone_lock = "memory_night"
	Sfx.vol("wind", -60.0, 0.5)
	Sfx.vol("city", -60.0, 0.5)
	Sfx.loop("mem", "drone_memory", -15.0, "Drone", 2.0)
	Sfx.loop("clock2", "clock", -22.0, "Amb", 1.0)
	var door: Door = w.doors["study"]
	door.set_closed_now()
	w.lights["study_room"].light_energy = 0.0
	G.main.fx_tween("white", 0.0, 1.5)
	await G.wait(1.0)
	if not ok(tok): return
	d.release()
	d.phase = "free"
	await say("Nachts. Ich war dreizehn. Papas Arbeitszimmer.")
	if not ok(tok): return
	var dp: Vector3 = w.anchors["hallm_door"] + Vector3(0, 1.2, -1.0)
	var lines := [
		["Das Gremium streicht uns die Mittel, Arthur. Es ist vorbei.", "JERRY"],
		["Es ist nicht vorbei. Wir brauchen kein Geld. Wir brauchen zwei Gehirne.", "VATER"],
		["Eins, das gelitten hat. Das trägt die Welt.", "VATER"],
		["Und eins, das heil ist. Das hält sie zusammen.", "VATER"],
		["Du redest von Menschen.", "JERRY"],
		["Ich rede vom Überleben. Wenn der Einschlag kommt, fragt niemand mehr nach zwei Kindern.", "VATER"],
		["… Kindern?", "JERRY"],
		["Ich bin raus. Und halt dich von meinem Jungen fern.", "JERRY"],
	]
	for l in lines:
		Sfx.at("muffled", dp, -8.0, 0.8 if l[1] == "VATER" else 1.0, 3.0)
		await say(l[0], l[1])
		if not ok(tok): return
	# Die Tuer geht auf.
	Sfx.at("door_k_open", dp, 0.0, 1.2, 4.0)
	door.locked = false
	door.open(0.25, -1000.0, false)
	w.lights["study_room"].light_energy = 2.4
	var f: NPC = d.place("father", w.anchors["hallm_father"], 180.0, "Idle_Loop", 2)
	f.tint(Color(0.05, 0.05, 0.06))
	f.silent = true
	p.kick(Vector3(-8, 0, 0))
	Sfx.play("sting", -4.0, 0.8, "UI")
	d.freeze()
	p.assist_target = f.global_position + Vector3(0, 1.75, 0)
	p.assist_strength = 5.0
	d.tension_goal = 0.9
	await G.wait(1.4)
	if not ok(tok): return
	await say("Thomas. Wie lange stehst du schon da?", "VATER")
	if not ok(tok): return
	await say("Du hast nichts gehört. Hörst du? Nichts.", "VATER")
	if not ok(tok): return
	p.assist_strength = 0.0
	p.assist_target = null
	# zurueck auf die Strasse
	Sfx.play("stutter", -6.0, 1.0, "UI")
	G.main.fx("glitch", 0.9)
	await G.main.fx_tween("white", 1.0, 0.3).finished
	if not ok(tok): return
	d.hide_npc("father")
	door.set_closed_now()
	door.locked = true
	Sfx.stop("mem", 0.5)
	Sfx.stop("clock2", 0.2)
	p.teleport(back, back_yaw)
	p.eye_target = Player.EYE
	p.speed_mult = 1.0
	p.allow_sprint = true
	G.main.osd_mode = "cam"
	G.main.zone_lock = ""
	G.main.zone = ""
	d.trig = saved_trig
	d.record_on = saved_rec
	d.phase = "walk"
	d.busy = false
	d.tension_goal = 0.4
	G.main.fx_tween("white", 0.0, 0.8)
	G.main.fx_tween("glitch", 0.08, 1.5)
	await G.wait(0.8)
	if not ok(tok): return
	d.release()
	await say("Ich habe es gehört. Ich habe es die ganze Zeit gewusst.")

# Johns letzter Heimweg, vor den eigenen Augen
func john_walk(tok: int) -> void:
	if not ok(tok): return
	john_home()
	var j: NPC = d.place("john", Vector3(-72.0, 0.08, 44.0), 90.0, "Idle_Loop", 1)
	j.step_db = -5.0
	j.step_pitch = 1.2
	j.go([Vector3(-104.0, 0.08, 44.0), Vector3(-104.0, 0.2, 40.4)], 1.85)
	Sfx.loop("mbox", "musicbox_broken", -16.0, "Drone", 3.0)
	d.busy = true
	await G.wait(2.0)
	if not ok(tok): return
	d.think("Da vorne. %s. Das ist —" % ("Blauer Pullover" if Real.on else "Blaue Weste"))
	await j.arrived
	if not ok(tok): return
	# warten, bis man nah genug ist, um es zu sehen
	var tw := 0.0
	while ok(tok) and G.player.global_position.distance_to(DOOR_OUT) > 21.0 and tw < 9.0:
		await get_tree().process_frame
		tw += get_process_delta_time()
	if not ok(tok): return
	# Er sucht den Schluessel. Genau wie ich.
	Sfx.at("keys_fumble", DOOR_OUT, 0.0, 1.1, 5.0)
	var s: NPC = d.place("stalker", w.anchors["van"] + Vector3(2.9, 0, 0.6), 0.0, "Idle_Loop", 3)
	s.anim_walk = "Walk_Formal_Loop"
	s.step_db = 0.0
	s.go([Vector3(-103.6, 0.1, 43.0), Vector3(-103.9, 0.2, 41.2)], 2.3)
	d.freeze(true)
	G.player.assist_target = DOOR_OUT
	G.player.assist_strength = 2.5
	d.tension_goal = 0.8
	await s.arrived
	if not ok(tok): return
	Sfx.at("cloth", DOOR_OUT, 6.0, 1.0, 8.0)
	Sfx.at("muffled", DOOR_OUT, 6.0, 1.25, 8.0)
	s.play("Push_Loop", 0.1)
	j.play("Hit_Chest", 0.05)
	j.glitch(0.5)
	G.main.fx("glitch", 0.3)
	await G.wait(1.3)
	if not ok(tok): return
	j.glitch(1.0)
	await G.wait(0.25)
	d.hide_npc("john")
	G.main.fx_tween("glitch", 0.1, 1.0)
	Sfx.stop("mbox", 0.2)
	await say("Das bin nicht ich.")
	if not ok(tok): return
	await say("Das ist Johns Heimweg. Sein letzter.")
	if not ok(tok): return
	await say("Ich laufe seit — wie oft schon? — in seiner Erinnerung.")
	if not ok(tok): return
	# Jetzt sieht er her.
	G.player.assist_strength = 0.0
	G.player.assist_target = null
	s.halt()
	s.face_point(G.player.global_position, false)
	Sfx.play("sting", -3.0, 1.0, "UI")
	await G.wait(1.2)
	if not ok(tok): return
	s.anim_walk = "Sprint_Loop"
	s.walk_ref = 5.2
	s.step_len = 1.15
	d.chase = true
	s.speed = 7.5
	d.grabbing = true        # kein normales Packen: das System greift ein
	var t := 0.0
	while ok(tok) and s.global_position.distance_to(G.player.global_position) > 2.2 and t < 6.0:
		s.path.assign([G.player.global_position])
		s.moving = true
		await get_tree().process_frame
		t += get_process_delta_time()
	if not ok(tok): return
	d.chase = false
	s.freeze = true
	Sfx.stop_all(0.0, ["wind", "city"])
	Sfx.vol("wind", -60.0, 0.0)
	Sfx.vol("city", -60.0, 0.0)
	Sfx.silence_oneshots()
	Sfx.play("glitch", 0.0, 0.6, "UI")
	G.main.fx("glitch", 1.0)
	G.main.fx("blocks", 0.8)
	await G.wait(0.5)
	G.main.fx("fade", 1.0)
	G.main.fx("glitch", 0.0)
	G.main.fx("blocks", 0.0)
	d.tension_goal = 0.0
	Sfx.tension = 0.0
	await G.wait(1.0)
	if not ok(tok): return
	await G.ui.sys_type("> STABILISATOR-SUBSTRAT KONTAMINIERT\n> TRAUER-INDEX 0.94\n> ERINNERUNG WIRD BEREINIGT ...\n> BEREINIGUNG FEHLGESCHLAGEN\n> NEUSTART", 30.0, 2.4)
	if not ok(tok): return
	d.beat = 11
	d.begin_loop()

# --- Kollaps 2: der Vater ----------------------------------------------------

func _exit_to_house(tok: int) -> void:
	# Die Schultuer fuehrt nicht mehr auf den Hof.
	var go := func(): father_meet(tok)
	(w.doors["exit_l"] as Door).on_use = go
	(w.doors["exit_r"] as Door).on_use = go

func father_meet(tok: int) -> void:
	if not ok(tok) or d.phase == "father": return
	d.phase = "father"
	d.busy = true
	var p = G.player
	d.freeze()
	Sfx.at("door_heavy", Vector3(-14.1, 1.2, 8.7), 0.0, 0.8, 5.0)
	Sfx.play("whoosh_rev", -4.0, 0.8, "UI")
	await G.main.fx_tween("white", 1.0, 0.45).finished
	if not ok(tok): return
	p.teleport(Vector3(-104.0, 0.1, 50.5), 0.0)
	d.hide_npc("passer")
	w.lights["porch"].light_energy = 1.6
	var s: NPC = d.place("stalker", Vector3(-104.0, F, 40.3), 180.0, "Idle_Loop", 3)
	s.silent = true
	var f: NPC = d.place("father", Vector3(-104.0, F, 40.3), 180.0, "Idle_Loop", 3)
	f.silent = true
	f.visible = false
	Sfx.stop("room", 0.2)
	Sfx.loop("dread", "drone_void", -12.0, "Drone", 2.0)
	G.main.fx_tween("white", 0.0, 1.2)
	await G.wait(1.0)
	if not ok(tok): return
	d.release()
	d.phase = "free"
	p.allow_sprint = false
	p.speed_mult = 0.8
	d.think("Er wartet. Er hat die ganze Zeit an dieser Tür gewartet.")
	while ok(tok) and p.global_position.distance_to(s.global_position) > 5.5:
		await get_tree().process_frame
	if not ok(tok): return
	d.freeze(true)
	p.assist_target = s.global_position + Vector3(0, 1.7, 0)
	p.assist_strength = 2.5
	# Das Gesicht, das keines war, bekommt eines.
	Sfx.play("riser", -8.0, 1.0, "UI")
	for i in 22:
		if not ok(tok): return
		var k := i / 22.0
		var show_f := G.rng.randf() < k
		s.visible = not show_f
		f.visible = show_f
		s.glitch(0.3 + k * 0.4)
		f.glitch((1.0 - k) * 0.5)
		if i % 4 == 0:
			Sfx.play("glitch", -12.0, G.rng.randf_range(0.7, 1.2), "UI")
		await G.wait(0.09)
	s.visible = false
	f.visible = true
	f.glitch(0.0)
	d.hide_npc("stalker")
	f.play("Idle_Talking_Loop", 0.3)
	await say("Papa?")
	if not ok(tok): return
	await say("Du solltest das nie sehen. Dein Gehirn war das heile. Das saubere.", "VATER")
	if not ok(tok): return
	await say("John trägt die Welt. Seine Angst. Sein letzter Heimweg. Du solltest sie nur ruhig halten.", "VATER")
	if not ok(tok): return
	await say("Du hast ihn geholt. Du warst der Mann an der Tür.")
	if not ok(tok): return
	await say("Ich habe die Menschheit gerettet. Sieh selbst.", "VATER")
	if not ok(tok): return
	p.assist_strength = 0.0
	p.assist_target = null
	Sfx.play("riser_psx", -4.0, 1.0, "UI")
	G.main.fx_tween("glitch", 1.0, 1.4)
	G.main.fx_tween("world_glitch", 1.0, 1.4)
	await G.main.fx_tween("white", 1.0, 1.5).finished
	if not ok(tok): return
	rocket(tok)

# --- Die Rakete ---------------------------------------------------------------

func rocket(tok: int) -> void:
	if not ok(tok): return
	var p = G.player
	d.reset_world()
	d.phase = "free"
	d.busy = true
	G.main.fx("white", 1.0)
	G.main.fx("fade", 0.0)
	Sfx.stop_all(0.5, [])
	Sfx.vol("wind", -60.0, 0.2)
	Sfx.vol("city", -60.0, 0.2)
	p.seated = false
	p.teleport(w.anchors["rocket_start"], 0.0)
	p.allow_sprint = false
	p.speed_mult = 0.75
	G.main.zone_lock = "rocket"
	G.main.zone = ""
	G.main.osd_mode = "ARCHE-7  //  SUBSTRAT B  //  OPTIK 2"
	Sfx.loop("hum", "rocket_hum", -9.0, "Amb", 2.0)
	Sfx.loop("space", "amb_space", -14.0, "Amb", 2.0)
	Sfx.loop_at("tankA", "amb_underwater", WorldSets.ROCKET + Vector3(-2.6, 1.5, -2.5), -8.0, 2.0, 10.0)
	Sfx.loop_at("tankB", "amb_underwater", WorldSets.ROCKET + Vector3(2.6, 1.5, -2.5), -8.0, 2.0, 10.0)
	var f: NPC = d.place("father", w.anchors["rocket_father"], 0.0, "Idle_Loop", 2)
	f.silent = true
	await G.wait(1.5)
	if not ok(tok): return
	G.main.fx_tween("white", 0.0, 3.0)
	await G.wait(2.0)
	if not ok(tok): return
	d.release()
	p.can_use = true
	await G.ui.sys_type("> OPTIK 2 AKTIV\n> SUBSTRAT B: WACHZUSTAND (NICHT VORGESEHEN)", 30.0, 2.0)
	if not ok(tok): return
	var o := WorldSets.ROCKET
	d.usable("tank_a", o + Vector3(-2.6, 1.3, -2.5), Vector3(1.9, 2.6, 1.9), {"label": "[E]  Ansehen", "fn": func(): d.think("„J. Mercer. 13 Jahre. Trauma-Kern.“ … Er war die ganze Zeit hier. Einen Meter neben mir.")})
	d.usable("tank_b", o + Vector3(2.6, 1.3, -2.5), Vector3(1.9, 2.6, 1.9), {"label": "[E]  Ansehen", "fn": func(): d.think("„T. Hale. 17 Jahre. Stabilisator.“ Das bin ich. Das ist alles, was von mir übrig ist.")})
	d.usable("scr_c", o + Vector3(-5.8, 1.9, 2.0), Vector3(0.5, 1.4, 2.0), {"label": "[E]  Lesen", "fn": func(): d.think("Land: 0,0 %. Überlebende, biologisch: 1.")})
	d.usable("scr_d", o + Vector3(5.8, 1.9, -5.0), Vector3(0.5, 1.4, 2.0), {"label": "[E]  Lesen", "fn": func(): d.think("Durchlauf 48 219. So oft bin ich diesen Weg gegangen.")})
	while ok(tok) and p.global_position.distance_to(f.global_position) > 4.6:
		await get_tree().process_frame
	if not ok(tok): return
	f.play("Idle_Talking_Loop", 0.4)
	await say("Da unten ist nichts mehr, Thomas. Wasser. Seit vier Jahren nur Wasser.", "VATER")
	if not ok(tok): return
	await say("Jerry bekam Skrupel. Also habe ich mir seinen Sohn geholt.", "VATER")
	if not ok(tok): return
	await say("Ein Gehirn, das gelitten hat. Ich musste nur dafür sorgen, dass es leidet.", "VATER")
	if not ok(tok): return
	await say("Und dich. Weil du heil warst. Weil du vergessen konntest.", "VATER")
	if not ok(tok): return
	await say("Du hast ihn einfach vergessen. Das war deine Begabung.", "VATER")
	if not ok(tok): return
	await say("Jerry habe ich verloren. Dich verliere ich nicht.", "VATER")
	if not ok(tok): return
	f.face(180.0, false)
	await say("Geh an die Konsole. Bereinige die Erinnerung. Ein letzter Durchlauf, dann bist du fertig.", "VATER")
	if not ok(tok): return
	await say("Der fertige Mensch. Und ich bin hier oben nicht mehr allein.", "VATER")
	if not ok(tok): return
	f.play("Idle_Loop", 0.4)
	Sfx.at("beep", o + Vector3(0, 1.0, 1.5), -6.0, 1.0, 4.0)
	var at := [false]
	d.usable("console", o + Vector3(0, 0.9, 1.75), Vector3(1.9, 1.4, 1.3), {"label": "[E]  Konsole", "fn": func(): at[0] = true})
	while ok(tok) and not at[0]:
		await get_tree().process_frame
	if not ok(tok): return
	d.unuse("console")
	d.freeze(true)
	Sfx.play("beep_ok", -8.0, 1.0, "UI")
	await G.ui.sys_type("> ERINNERUNG \"JOHN MERCER\" IN SUBSTRAT B GEFUNDEN\n>\n>   [E]  VERGESSEN        [F]  ERINNERN", 34.0, 0.2, true)
	var a: String = await d.wait_any(tok, ["use", "reflex"])
	var pick := "forget" if a == "use" else "remember"
	if not ok(tok): return
	G.ui.sys_clear()
	if pick == "forget":
		end_forget(tok)
	else:
		end_remember(tok)

# Ende A: der fertige Mensch
func end_forget(tok: int) -> void:
	var p = G.player
	Sfx.play("beep_ok", -6.0, 0.8, "UI")
	await say("Gut. So ist es gut, mein Junge.", "VATER")
	if not ok(tok): return
	await G.ui.sys_type("> ERINNERUNG \"JOHN MERCER\": GELOESCHT\n> TRAUER-INDEX 0.00\n> STABILITAET 100.0 %\n> NEUSTART", 30.0, 1.8)
	if not ok(tok): return
	await G.main.fx_tween("fade", 1.0, 1.5).finished
	Sfx.stop_all(1.0, [])
	d.reset_world()
	d.phase = "free"
	d.busy = true
	G.osd_base = 0
	G.loop_no = 1
	d.board("board_e")
	w.nodes["john_desk"].visible = false
	p.sit(d.SEAT, 90.0)
	d.freeze(true)
	var t: NPC = d.place("father", Vector3(1.9, 0, 3.4), -90.0, "Idle_Loop", 2)
	t.silent = true
	G.main.zone_lock = "class"
	G.main.zone = ""
	await G.wait(1.5)
	if not ok(tok): return
	Sfx.play("bell", -4.0, 1.0, "World")
	await G.wait(0.4)
	G.main.env_override("amb_e", 0.75)
	G.main.env_override("desat", 0.0)
	G.main.env_override("noise", 0.01)
	G.main.fx_tween("fade", 0.0, 2.0)
	await G.wait(3.0)
	if not ok(tok): return
	t.play("Idle_Talking_Loop", 0.3)
	await say("Sehr gut, Thomas. Keine Abweichung.", "LEHRER")
	if not ok(tok): return
	await say("Du kannst gehen.", "LEHRER")
	if not ok(tok): return
	p.assist_target = Vector3(6.8, 0.8, 2.7)
	p.assist_strength = 1.2
	await G.wait(2.2)
	if not ok(tok): return
	await say("Neben mir war nie ein Platz.")
	if not ok(tok): return
	p.assist_strength = 0.0
	await G.main.fx_tween("white", 1.0, 3.0).finished
	if not ok(tok): return
	w.nodes["john_desk"].visible = true
	G.osd_base = 48211
	credits(tok, "DER FERTIGE MENSCH", "Durchlauf 000 001.  Keine Abweichung.")

# Ende B: die Schaukel
func end_remember(tok: int) -> void:
	var p = G.player
	var f: NPC = d.npcs["father"]
	Sfx.play("beep_err", -4.0, 1.0, "UI")
	alarm = true
	Sfx.loop("alarm", "beep_err", -12.0, "UI", 0.2)
	p.shake = 0.25
	f.face_point(p.global_position, false)
	await say("Nein. Nein! Thomas, lass los!", "VATER")
	if not ok(tok): return
	G.main.fx("glitch", 0.4)
	Sfx.at("hull_groan", WorldSets.ROCKET + Vector3(0, 3, 0), 0.0, 1.0, 10.0)
	await G.ui.sys_type("> KOPPLUNG A/B: 100 %\n> STABILISATOR VERWEIGERT BEREINIGUNG\n> SIMULATION WIRD ANGEHALTEN", 30.0, 1.6)
	if not ok(tok): return
	await say("Ich erinnere mich. An alles.")
	if not ok(tok): return
	Sfx.play("boom", -4.0, 1.0, "UI")
	G.main.fx("fade", 1.0)
	alarm = false
	Sfx.stop_all(0.0, [])
	Sfx.silence_oneshots()
	p.shake = 0.0
	await G.wait(3.0)
	if not ok(tok): return
	# Die Leere. Eine Schaukel.
	d.reset_world()
	d.phase = "free"
	d.busy = true
	G.main.osd_mode = "off"
	G.main.zone_lock = "void"
	G.main.zone = ""
	p.seated = false
	p.teleport(w.anchors["void_start"], 0.0)
	p.allow_sprint = false
	p.speed_mult = 0.8
	var sw: Array = w.nodes["void_swings"]
	sw[0].amp = 0.16
	sw[1].amp = 0.03
	john_home()
	var j: NPC = _john_on_swing(sw[0])
	Sfx.loop("void", "drone_void", -14.0, "Drone", 4.0)
	Sfx.loop("mbox", "musicbox", -12.0, "Drone", 6.0)
	Sfx.loop_at("swing", "swing", (sw[0].pivot as Node3D).global_position, -10.0, 3.0, 24.0)
	G.main.fx_tween("fade", 0.0, 4.0)
	await G.wait(2.0)
	if not ok(tok): return
	d.release()
	while ok(tok) and p.global_position.distance_to(w.anchors["void_swing"]) > 4.2:
		await get_tree().process_frame
	if not ok(tok): return
	await say("Du hast lange gebraucht.", "JOHN")
	if not ok(tok): return
	await say("Ich hatte dich vergessen. Es tut mir leid.")
	if not ok(tok): return
	await say("Ich weiß. Ich hab an der Tür auf dich gewartet. Jeden Durchlauf.", "JOHN")
	if not ok(tok): return
	await say("Solange du dich erinnerst, kann er uns nicht neu starten.", "JOHN")
	if not ok(tok): return
	await say("Bleibst du?", "JOHN")
	if not ok(tok): return
	var seat: Node3D = sw[1].pivot
	var done := [false]
	d.usable("swing", seat.global_position + Vector3(0, -1.6, 0), Vector3(0.9, 1.6, 0.9), {"label": "[E]  Hinsetzen", "fn": func(): done[0] = true})
	while ok(tok) and not done[0]:
		await get_tree().process_frame
	if not ok(tok): return
	d.unuse("swing")
	d.freeze(true)
	p.teleport(seat.global_position + Vector3(0, -2.35, 0.1), 0.0)
	p.seated = true
	p.seat_yaw = 0.0
	p.eye_target = 1.25
	sw[0].amp = 0.3
	create_tween().tween_property(self, "swing_ride", 1.0, 4.0)
	await G.wait(3.0)
	if not ok(tok): return
	G.main.env_override("stars", 1.0)
	G.main.env_override("tear", 0.0)
	Sfx.play("radio_static", -14.0, 1.0, "UI")
	await say("Thomas. Antworte. Thomas!", "VATER")
	if not ok(tok): return
	await say("Lass mich nicht allein hier oben.", "VATER")
	if not ok(tok): return
	await G.wait(1.5)
	if not ok(tok): return
	await say("Wer höher kommt, gewinnt.", "JOHN")
	if not ok(tok): return
	await G.wait(2.5)
	if not ok(tok): return
	await G.main.fx_tween("fade", 1.0, 5.0).finished
	if not ok(tok): return
	swing_ride = 0.0
	john_home()
	d.hide_npc("john")
	credits(tok, "LETZTE STUNDE", "Die Simulation steht still.  Zwei bleiben.")

func credits(tok: int, head: String, sub: String) -> void:
	G.main.fx("fade", 1.0)
	G.main.fx("fade_color", Color.BLACK)
	G.main.fx("white", 0.0)
	G.main.osd_mode = "off"
	swing_ride = 0.0
	G.player.extra_rot = Vector3.ZERO
	G.player.extra_pos = Vector3.ZERO
	Sfx.stop_all(4.0, ["mbox"])
	await G.wait(2.0)
	if not ok(tok): return
	await G.ui.card(head, 3.5, 2.0, 84)
	if not ok(tok): return
	await G.ui.card(sub, 3.5, 1.5, 34)
	if not ok(tok): return
	await G.ui.card("Thomas Hale  ·  John Mercer", 2.5, 1.2, 30)
	if not ok(tok): return
	Sfx.stop("mbox", 3.0)
	await G.wait(2.5)
	if not ok(tok): return
	d.clear_save()
	d.ended = true
	if G.test:
		print("ENDE ", head)
		return
	d.title()

# --- Umgebung --------------------------------------------------------------

func env_tweaks(z: String) -> void:
	var beat: int = d.beat
	if z in ["dusk", "deadend", "class", "hall", "house"]:
		if beat == 10:
			G.main.env_override("tear", 0.25)
			G.main.fx("world_glitch", 0.03)
			G.main.env_override("desat", 0.3)
		elif beat == 11:
			G.main.env_override("tear", 0.85)
			G.main.env_override("stars", 0.5)
			G.main.env_override("desat", 0.55)
			G.main.env_override("sun_e", 0.25)
			G.main.env_override("hor", Color(0.45, 0.16, 0.2))
			G.main.fx("world_glitch", 0.12)
			G.main.fx("glitch", 0.07)
	if z == "deadend":
		G.main.env_override("fog_b", 30.0)
		G.main.env_override("fog", Color(0.1, 0.08, 0.1))

# --- Fotos fuer Texturen (nur Entwicklung) -----------------------------------

func photo(ids: String, name: String, dist: float, yaw: float, h: float) -> void:
	var vp: SubViewport = w.nodes["mirror_vp"]
	var cam: Camera3D = w.nodes["mirror_cam"]
	var b := WorldSets.BOOTH
	for id in ["m_thomas", "m_john"]:
		(d.npcs[id] as NPC).visible = false
	var list := ids.split(",")
	var shown := []
	var i := 0
	for id in list:
		var parts := id.split(":")
		var n: NPC = d.place(parts[0], b + Vector3((i - (list.size() - 1) * 0.5) * 0.55, float(parts[1]) if parts.size() > 1 else 0.0, -0.1 * abs(i - 1)), yaw, "Idle_Loop", WorldSets.L_BOOTH)
		n.freeze = true
		n.pose("Idle_Loop", 0.5)
		shown.append(n)
		i += 1
	vp.size = Vector2i(128, 160)
	cam.global_position = b + Vector3(0, h, dist)
	cam.look_at(b + Vector3(0, h, 0), Vector3.UP)
	cam.fov = 30.0
	(w.nodes["mirror_env"] as Environment).ambient_light_energy = 1.0
	(w.nodes["mirror_env"] as Environment).background_color = Color(0.42, 0.45, 0.5)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://dl/photo_%s.png" % name))
	for n in shown:
		(n as NPC).visible = false
	print("FOTO ", name)
