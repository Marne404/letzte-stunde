extends CanvasLayer
# Untertitel, Hinweise, Titel, Pause. Bewusst sparsam: kein dauerhaftes HUD.

var f_main: FontFile
var f_sys: FontFile
var f_title: FontFile
var root: Control
var sub: RichTextLabel
var prompt: Label
var bar_bg: ColorRect
var bar: ColorRect
var dot: ColorRect
var big: Label
var small: Label
var title_box: Control
var pause_box: Control
var pause_lbl: Label
var choice_box: Control
var _sub_id := 0
var _sub_tw: Tween
var _hint := ""
var title_open := false
var _pause_sel := 0
var _prev_cap := false
var touch_box: Control
var _tbtn := {}
var _tclaim := {}
var _look_i := -1
var _look_p := Vector2.ZERO
var _look_t0 := 0
var _look_move := 0.0
var _pause_pos: Array[int] = []
var _title_cont := false
var _wipe_armed := false
var _pause_peek := 0.0
var _sprint_on := false
var joy_base: Panel
var joy_knob: Panel
var _joy_i := -1
var _joy_c := Vector2.ZERO
var _joy_held := {}

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	f_main = load("res://assets/fonts/VT323-Regular.ttf")
	f_sys = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	f_title = load("res://assets/fonts/OldStandard-Regular.ttf")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	sub = RichTextLabel.new()
	sub.bbcode_enabled = true
	sub.fit_content = true
	sub.scroll_active = false
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_override("normal_font", f_main)
	sub.add_theme_font_override("italics_font", f_main)
	sub.add_theme_font_override("mono_font", f_sys)
	sub.add_theme_font_size_override("normal_font_size", 34)
	sub.add_theme_font_size_override("italics_font_size", 34)
	sub.add_theme_font_size_override("mono_font_size", 24)
	sub.add_theme_color_override("default_color", Color(0.93, 0.92, 0.88))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	sub.add_theme_constant_override("shadow_offset_x", 2)
	sub.add_theme_constant_override("shadow_offset_y", 2)
	sub.add_theme_constant_override("shadow_outline_size", 6)
	sub.anchor_left = 0.14
	sub.anchor_right = 0.86
	sub.anchor_top = 0.8
	sub.anchor_bottom = 0.8
	sub.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sub.offset_bottom = 60
	root.add_child(sub)

	prompt = _label(f_main, 30, Color(0.95, 0.95, 0.9, 0.9))
	prompt.anchor_left = 0.0
	prompt.anchor_right = 1.0
	prompt.anchor_top = 0.62
	prompt.anchor_bottom = 0.62
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(prompt)
	bar_bg = ColorRect.new()
	bar_bg.color = Color(0, 0, 0, 0.6)
	bar_bg.anchor_left = 0.5
	bar_bg.anchor_right = 0.5
	bar_bg.anchor_top = 0.62
	bar_bg.anchor_bottom = 0.62
	bar_bg.offset_left = -80
	bar_bg.offset_right = 80
	bar_bg.offset_top = 40
	bar_bg.offset_bottom = 46
	bar_bg.visible = false
	root.add_child(bar_bg)
	bar = ColorRect.new()
	bar.color = Color(0.95, 0.95, 0.9, 0.9)
	bar.size = Vector2(0, 6)
	bar_bg.add_child(bar)
	dot = ColorRect.new()
	dot.color = Color(1, 1, 1, 0.55)
	dot.anchor_left = 0.5
	dot.anchor_right = 0.5
	dot.anchor_top = 0.5
	dot.anchor_bottom = 0.5
	dot.offset_left = -2
	dot.offset_right = 2
	dot.offset_top = -2
	dot.offset_bottom = 2
	dot.visible = false
	root.add_child(dot)

	big = _label(f_title, 64, Color(0.92, 0.9, 0.86))
	big.set_anchors_preset(Control.PRESET_FULL_RECT)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	big.modulate.a = 0.0
	root.add_child(big)
	small = _label(f_sys, 22, Color(0.5, 1.0, 0.7))
	small.anchor_left = 0.08
	small.anchor_right = 0.92
	small.anchor_top = 0.1
	small.anchor_bottom = 0.9
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small.modulate.a = 0.0
	root.add_child(small)
	_build_title()
	_build_pause()
	_build_touch()

func _label(f: Font, size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build_title() -> void:
	title_box = Control.new()
	title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.visible = false
	root.add_child(title_box)
	var t := _label(f_title, 96, Color(0.93, 0.9, 0.84))
	t.text = "LETZTE STUNDE"
	t.anchor_left = 0.0
	t.anchor_right = 1.0
	t.anchor_top = 0.3
	t.anchor_bottom = 0.3
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(t)
	var s := _label(f_main, 30, Color(0.85, 0.83, 0.78, 0.85))
	s.name = "menu"
	s.anchor_left = 0.0
	s.anchor_right = 1.0
	s.anchor_top = 0.62
	s.anchor_bottom = 0.62
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(s)
	var h := _label(f_main, 22, Color(0.7, 0.7, 0.66, 0.6))
	h.text = "Kopfhörer aufsetzen.  Licht aus."
	h.anchor_left = 0.0
	h.anchor_right = 1.0
	h.anchor_top = 0.9
	h.anchor_bottom = 0.9
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(h)

func show_title(can_continue: bool) -> void:
	title_open = true
	title_box.visible = true
	title_box.modulate.a = 0.0
	create_tween().tween_property(title_box, "modulate:a", 1.0, 2.0)
	_title_cont = can_continue
	_title_text()

func _title_text() -> void:
	var m: Label = title_box.get_node("menu")
	var t := "[E]  Beginnen" + ("\n[F]  Weiterspielen" if _title_cont else "") + "\n[ESC]  Einstellungen"
	if G.ctrl == "touch":
		t = "Tippen  ·  Beginnen" + ("\n[F]  Weiterspielen" if _title_cont else "") + "\n[II]  Einstellungen"
	elif G.ctrl == "hybrid":
		t = "[E] oder Tippen  ·  Beginnen" + ("\n[F]  Weiterspielen" if _title_cont else "") + "\n[ESC] oder [II]  Einstellungen"
	m.text = t

func hide_title() -> void:
	title_open = false
	var tw := create_tween()
	tw.tween_property(title_box, "modulate:a", 0.0, 1.2)
	tw.tween_callback(func(): title_box.visible = false)

func _build_pause() -> void:
	pause_box = ColorRect.new()
	(pause_box as ColorRect).color = Color(0, 0, 0, 0.72)
	pause_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_box.visible = false
	root.add_child(pause_box)
	pause_lbl = _label(f_main, 34, Color(0.92, 0.9, 0.85))
	pause_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pause_box.add_child(pause_lbl)

func _pause_rows() -> Array:
	var r := ["resume", "gfx", "ctrl", "sens", "vol", "full"]
	if G.can_simple_audio:
		r.append("audio")
	r.append("wipe")
	r.append("quit")
	return r

func _pause_text() -> void:
	var names := {
		"resume": "Weiter",
		"gfx": "Grafik   < %s >%s" % [G.GFX_NAMES[G.gfx], G.main.gfx_note()],
		"ctrl": "Steuerung   < %s >" % G.CTRL_NAMES[G.ctrl],
		"sens": "Maus-/Wisch-Empfindlichkeit   < %d >" % int(round(G.mouse_sens / 0.0022 * 10.0)),
		"vol": "Lautstärke   < %d >" % int(round(G.volume * 10.0)),
		"full": "Vollbild umschalten",
		"audio": "Ton   < %s >" % ("einfach (ohne Hall)" if G.simple_audio else "voll"),
		"wipe": "Wirklich alles löschen?  Nochmal bestätigen" if _wipe_armed else "Daten löschen (Spielstand + Einstellungen)",
		"quit": "Zum Titel" if G.web else "Beenden",
	}
	var rows := _pause_rows()
	var s := "PAUSE\n\n"
	_pause_pos.clear()
	for i in rows.size():
		_pause_pos.append(s.length() + 2)
		s += ("> " if i == _pause_sel else "  ") + names[rows[i]] + "\n"
	if G.touch:
		s += "\nZeile antippen · bei < > links oder rechts tippen"
	else:
		s += "\n[W/S] wählen   [A/D] ändern   [E] bestätigen"
	if G.can_simple_audio:
		s += "\nKnackt der Ton? Dann \"Ton\" auf einfach stellen."
	match G.ctrl:
		"touch":
			s += "\n\nlinks: Laufen · rechts wischen: Umsehen · Tippen oder E: Benutzen · »: Rennen"
		"hybrid":
			s += "\n\nWASD laufen · Shift rennen · E benutzen · Wischen: Umsehen · Tippen: Benutzen"
		_:
			s += "\n\nWASD laufen · Maus umsehen · Shift rennen · E oder Klick benutzen"
	pause_lbl.text = s

func toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	pause_box.visible = p
	_pause_sel = 0
	_wipe_armed = false
	if p:
		_release_touch()
		_pause_text()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		G.save_opts()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_apply_ctrl()

func _pause_adjust(d: float) -> void:
	match _pause_rows()[_pause_sel]:
		"gfx":
			G.main.choose_gfx("psx" if G.gfx == "real" else "real")
		"ctrl":
			var i := G.CTRL_MODES.find(G.ctrl)
			G.set_ctrl(G.CTRL_MODES[(i + (1 if d > 0.0 else G.CTRL_MODES.size() - 1)) % G.CTRL_MODES.size()])
		"sens":
			G.mouse_sens = clamp(G.mouse_sens + d * 0.00022, 0.00022, 0.0066)
		"vol":
			G.volume = clamp(G.volume + d * 0.1, 0.0, 1.5)
			Sfx.set_volume(G.volume)
		"audio":
			_pause_confirm()

func _pause_confirm() -> void:
	var row: String = _pause_rows()[_pause_sel]
	if row != "wipe":
		_wipe_armed = false
	match row:
		"resume":
			toggle_pause()
		"ctrl", "gfx":
			_pause_adjust(1.0)
		"full":
			var w := get_window()
			w.mode = Window.MODE_WINDOWED if w.mode != Window.MODE_WINDOWED else Window.MODE_EXCLUSIVE_FULLSCREEN
		"audio":
			# wirkt erst nach dem Neuladen (der Spielstand der Schleife bleibt)
			G.simple_audio = not G.simple_audio
			G.save_opts()
			JavaScriptBridge.eval("setTimeout(function(){location.reload()}, 300)")
		"wipe":
			if not _wipe_armed:
				_wipe_armed = true
			else:
				_wipe_armed = false
				_wipe()
		"quit":
			G.save_opts()
			if G.web:
				JavaScriptBridge.eval("location.reload()")
			else:
				get_tree().quit()

# Alles Gespeicherte loeschen und zum Titel zurueck
func _wipe() -> void:
	G.wipe_data()
	Sfx.set_volume(G.volume)
	if G.web:
		pause_lbl.text = "Daten gelöscht."
		JavaScriptBridge.eval("setTimeout(function(){location.reload()}, 1500)")
		return
	get_tree().paused = false
	pause_box.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	G.loop_no = 0
	G.director.title()

# Pausemenue per Finger: Zeile antippen; bei Reglern links/rechts
func _pause_touch(pos: Vector2) -> void:
	var rows := _pause_rows()
	var row := -1
	var best := 1e9
	for i in min(rows.size(), _pause_pos.size()):
		# Lage der Zeile direkt aus dem gesetzten Text lesen; die naechste Zeile gewinnt
		var r: Rect2 = pause_lbl.get_character_bounds(_pause_pos[i])
		var dy: float = abs(pos.y - (pause_lbl.global_position.y + r.position.y + r.size.y * 0.5))
		if dy < best and dy <= r.size.y * 0.75:
			best = dy
			row = i
	if row < 0:
		return
	if row != _pause_sel:
		_wipe_armed = false
	_pause_sel = row
	if rows[row] in ["sens", "vol", "ctrl", "gfx"]:
		_pause_adjust(-1.0 if pos.x < pause_lbl.global_position.x + pause_lbl.size.x * 0.5 else 1.0)
	else:
		_pause_confirm()
	if get_tree().paused and pause_lbl.text != "Daten gelöscht.":
		_pause_text()

# --- Touch -------------------------------------------------------------------
# "touch":  links Steuerknueppel, rechts wischen = umsehen, tippen = benutzen, Tasten E / F / Rennen / Pause
# "hybrid": wischen = umsehen, tippen = benutzen, sonst Tastatur; nur die Pause-Taste am Bildschirm
# "desktop": Beruehrungen steuern nichts; die Pause-Taste blendet sich bei Beruehrung kurz ein,
#            damit man auch ohne Tastatur in die Einstellungen kommt

const JOY_R := 78.0

func _build_touch() -> void:
	touch_box = Control.new()
	touch_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_box)
	_tbtn["use"] = _touch_button("E", 1.0, 1.0, Rect2(-176, -196, 124, 124), 54)
	_tbtn["reflex"] = _touch_button("F", 1.0, 1.0, Rect2(-150, -312, 84, 84), 40)
	_tbtn["sprint"] = _touch_button("»", 1.0, 1.0, Rect2(-292, -150, 92, 92), 46)
	_tbtn["pause"] = _touch_button("II", 0.0, 0.0, Rect2(26, 26, 66, 66), 30)
	joy_base = _touch_button("", 0.0, 1.0, Rect2(70, -250, JOY_R * 2.0, JOY_R * 2.0), 10)
	joy_knob = _touch_button("", 0.0, 0.0, Rect2(0, 0, 64, 64), 10)
	joy_knob.add_theme_stylebox_override("panel", joy_knob.get_meta("down"))
	joy_knob.visible = false
	G.ctrl_changed.connect(_apply_ctrl)
	_apply_ctrl()

func _apply_ctrl() -> void:
	_release_touch()
	# im Pausemenue nur die Pause-Taste: die anderen laegen ueber dem Text
	var t := G.ctrl == "touch" and not get_tree().paused
	for k in ["use", "reflex", "sprint"]:
		(_tbtn[k] as Control).visible = t
	joy_base.visible = t
	(_tbtn["pause"] as Control).visible = G.ctrl != "desktop" or _pause_peek > 0.0
	if title_open:
		_title_text()

func _touch_button(text: String, ax: float, ay: float, r: Rect2, fs: int) -> Panel:
	var b := Panel.new()
	b.anchor_left = ax
	b.anchor_right = ax
	b.anchor_top = ay
	b.anchor_bottom = ay
	b.offset_left = r.position.x
	b.offset_top = r.position.y
	b.offset_right = r.position.x + r.size.x
	b.offset_bottom = r.position.y + r.size.y
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for st in ["up", "down"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.07 if st == "up" else 0.3)
		sb.border_color = Color(1, 1, 1, 0.34)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(r.size.x * 0.5))
		sb.corner_detail = 12
		b.set_meta(st, sb)
	b.add_theme_stylebox_override("panel", b.get_meta("up"))
	if text != "":
		var l := _label(f_main, fs, Color(1, 1, 1, 0.6))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.text = text
		b.add_child(l)
	touch_box.add_child(b)
	return b

func _touch_hit(pos: Vector2) -> String:
	for k in _tbtn:
		var c: Control = _tbtn[k]
		if c.visible and c.get_global_rect().grow(16).has_point(pos):
			return k
	return ""

func _btn_look(k: String, down: bool) -> void:
	(_tbtn[k] as Panel).add_theme_stylebox_override("panel", _tbtn[k].get_meta("down" if down else "up"))

func _touch_btn(k: String, down: bool) -> void:
	if k != "sprint":
		_btn_look(k, down)
	match k:
		"pause":
			if down:
				toggle_pause()
		"sprint":
			# Umschalter: bleibt an, bis man stehen bleibt oder die Luft ausgeht
			if down and not get_tree().paused:
				_set_sprint(not _sprint_on)
		"use", "reflex":
			if get_tree().paused:
				return
			if down:
				G.tap(k)
				Input.action_press(k)
			else:
				Input.action_release(k)

func _set_sprint(on: bool) -> void:
	_sprint_on = on
	_btn_look("sprint", on)
	if on:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")

func _joy_set(v: Vector2) -> void:
	for a in [["left", -v.x], ["right", v.x], ["fwd", -v.y], ["back", v.y]]:
		if a[1] > 0.14:
			Input.action_press(a[0], min(1.0, float(a[1])))
		elif _joy_held.has(a[0]):
			Input.action_release(a[0])
		if a[1] > 0.14:
			_joy_held[a[0]] = true
		else:
			_joy_held.erase(a[0])

func _joy_end() -> void:
	_joy_i = -1
	_joy_set(Vector2.ZERO)
	joy_knob.visible = false
	if _sprint_on:
		_set_sprint(false)

func _release_touch() -> void:
	for i in _tclaim:
		var k: String = _tclaim[i]
		if k != "sprint":
			_btn_look(k, false)
		if k == "use" or k == "reflex":
			Input.action_release(k)
	_tclaim.clear()
	_look_i = -1
	if joy_knob:
		_joy_end()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not G.touch:
			G.touch = true
		if G.ctrl == "desktop" and e.pressed:
			# Pause-Taste kurz einblenden
			_pause_peek = 4.0
			(_tbtn["pause"] as Control).visible = true
		if e.pressed:
			var k := _touch_hit(e.position)
			if k != "":
				_tclaim[e.index] = k
				_touch_btn(k, true)
			elif get_tree().paused:
				_pause_touch(e.position)
			elif G.ctrl == "touch" and _joy_i < 0 and e.position.x < get_viewport().get_visible_rect().size.x * 0.42:
				_joy_i = e.index
				_joy_c = e.position
				joy_knob.visible = true
				joy_knob.global_position = e.position - joy_knob.size * 0.5
				joy_base.global_position = e.position - joy_base.size * 0.5
			elif G.ctrl != "desktop" and _look_i < 0:
				_look_i = e.index
				_look_p = e.position
				_look_t0 = Time.get_ticks_msec()
				_look_move = 0.0
		else:
			if _tclaim.has(e.index):
				var k2: String = _tclaim[e.index]
				_tclaim.erase(e.index)
				_touch_btn(k2, false)
			elif e.index == _joy_i:
				_joy_end()
			elif e.index == _look_i:
				_look_i = -1
				# kurzes Antippen ohne Wischen = benutzen
				if _look_move < 24.0 and Time.get_ticks_msec() - _look_t0 < 330:
					G.tap("use")
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		if e.index == _joy_i:
			var v: Vector2 = (e.position - _joy_c) / JOY_R
			if v.length() > 1.0:
				v = v.normalized()
			joy_knob.global_position = _joy_c + v * JOY_R - joy_knob.size * 0.5
			if not get_tree().paused:
				_joy_set(v)
		elif e.index == _look_i:
			# Weg selbst aus der Fingerposition rechnen: e.relative stimmt im Browser
			# nicht, sobald ein zweiter Finger (Steuerknueppel) auf dem Bildschirm liegt
			var rel: Vector2 = e.position - _look_p
			_look_p = e.position
			_look_move += rel.length()
			if not get_tree().paused and G.player:
				G.player.look_by(rel, G.mouse_sens * 1.5)
		get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		# ohne gefangene Maus (z. B. iPad-Trackpad): mit gedrueckter rechter Taste umsehen
		if not get_tree().paused and G.player and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (e.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0):
			# screen_relative: gleiche Empfindlichkeit bei jeder Fenstergroesse
			G.player.look_by(e.screen_relative, G.mouse_sens)
		return
	if e.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed and not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not G.test:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Browser: Maus darf nur aus einem Tastendruck/Klick heraus gefangen werden
	if G.web and e is InputEventKey and e.pressed and not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and G.director and G.director.phase != "title" and not G.test:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not get_tree().paused:
		return
	var n := _pause_rows().size()
	if e.is_action_pressed("fwd"):
		_pause_sel = (_pause_sel + n - 1) % n
		_wipe_armed = false
	elif e.is_action_pressed("back"):
		_pause_sel = (_pause_sel + 1) % n
		_wipe_armed = false
	elif e.is_action_pressed("left") or e.is_action_pressed("right"):
		_pause_adjust(-1.0 if e.is_action_pressed("left") else 1.0)
	elif e.is_action_pressed("use") and not (e is InputEventMouseButton):
		_pause_confirm()
	if get_tree().paused and pause_lbl.text != "Daten gelöscht.":
		_pause_text()

# --- Untertitel -------------------------------------------------------------

func _fmt(text: String, who: String) -> String:
	match who:
		"": return "[center][i]" + text + "[/i][/center]"
		"sys": return "[center][code][color=#7dffb0]" + text + "[/color][/code][/center]"
		_:
			var col := "#d8c9a0"
			if who == "VATER":
				col = "#c0d0e8"
			elif who == "JERRY":
				col = "#e0b890"
			elif who == "JOHN":
				col = "#f2e6a0"
			return "[center][color=%s]%s:[/color]  %s[/center]" % [col, who, text]

# Zeigt eine Zeile und kehrt sofort zurueck.
func say(text: String, who := "", dur := -1.0) -> float:
	_sub_id += 1
	if dur < 0.0:
		dur = clamp(1.8 + text.length() * 0.07, 3.0, 9.5)
	sub.text = _fmt(text, who)
	sub.modulate.a = 0.0
	# nur ein Ablauf zugleich: sonst blendet das Ausblenden der vorigen Zeile die neue mit aus
	if _sub_tw and _sub_tw.is_valid():
		_sub_tw.kill()
	_sub_tw = create_tween()
	_sub_tw.tween_property(sub, "modulate:a", 1.0, 0.25)
	_sub_tw.tween_interval(dur)
	_sub_tw.tween_property(sub, "modulate:a", 0.0, 0.5)
	return dur

# Zeigt eine Zeile und wartet, bis sie vorbei ist.
func line(text: String, who := "", dur := -1.0) -> void:
	var d := say(text, who, dur)
	await G.wait(d + 0.35)

func clear_sub() -> void:
	_sub_id += 1
	if _sub_tw and _sub_tw.is_valid():
		_sub_tw.kill()
	sub.modulate.a = 0.0

func hint(text: String) -> void:
	_hint = text

func card(text: String, hold := 3.0, fade := 1.5, size := 64) -> void:
	big.text = text
	big.add_theme_font_size_override("font_size", size)
	var tw := create_tween()
	tw.tween_property(big, "modulate:a", 1.0, fade)
	tw.tween_interval(hold)
	tw.tween_property(big, "modulate:a", 0.0, fade)
	await tw.finished

# Systemtext, Zeichen fuer Zeichen
func sys_type(text: String, cps := 38.0, hold := 2.5, keep := false) -> void:
	small.text = text
	small.visible_characters = 0
	small.modulate.a = 1.0
	var n := text.length()
	var shown := 0.0
	while shown < n:
		await get_tree().process_frame
		var prev := int(shown)
		shown += get_process_delta_time() * cps
		small.visible_characters = int(shown)
		if int(shown) != prev and int(shown) % 2 == 0:
			Sfx.play("type", -22.0, G.rng.randf_range(0.9, 1.1), "UI")
	small.visible_characters = -1
	await G.wait(hold)
	if not keep:
		create_tween().tween_property(small, "modulate:a", 0.0, 0.6)

func sys_clear() -> void:
	small.modulate.a = 0.0

func _process(_dt: float) -> void:
	# Browser: ESC loest die Mausbindung, ohne dass das Spiel die Taste sieht -> Pause
	var cap := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if G.web and _prev_cap and not cap and not get_tree().paused and G.director and G.director.phase != "title":
		toggle_pause()
	_prev_cap = cap
	var p = G.player
	if p == null:
		return
	var label := ""
	if not get_tree().paused and not title_open:
		label = p.focus_label()
	var txt := label
	if txt == "" and _hint != "":
		txt = _hint
	if G.ctrl == "touch":
		txt = txt.replace("[SHIFT]", "[»]")
	prompt.text = txt
	if _pause_peek > 0.0:
		_pause_peek -= _dt
		if _pause_peek <= 0.0 and G.ctrl == "desktop" and not get_tree().paused:
			(_tbtn["pause"] as Control).visible = false
	if _sprint_on and (p.stamina < 0.03 or get_tree().paused):
		_set_sprint(false)
	# Steuerknueppel ruht unten links, solange kein Finger darauf liegt
	if joy_base.visible and _joy_i < 0:
		joy_base.position = Vector2(70, touch_box.size.y - 250)
	dot.visible = label != "" and not get_tree().paused
	var hp: float = p.hold_progress()
	bar_bg.visible = hp > 0.0
	bar.size.x = 160.0 * hp
