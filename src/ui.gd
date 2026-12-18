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
var _hint := ""
var title_open := false
var _pause_sel := 0
var _prev_cap := false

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
	var m: Label = title_box.get_node("menu")
	m.text = "[E]  Beginnen" + ("\n[F]  Weiterspielen" if can_continue else "") + "\n[ESC]  Einstellungen"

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

func _pause_text() -> void:
	var rows := [
		"Weiter",
		"Maus-Empfindlichkeit   < %d >" % int(round(G.mouse_sens / 0.0022 * 10.0)),
		"Lautstärke   < %d >" % int(round(G.volume * 10.0)),
		"Vollbild umschalten",
		"Zum Titel" if G.web else "Beenden",
	]
	var s := "PAUSE\n\n"
	for i in rows.size():
		s += ("> " if i == _pause_sel else "  ") + rows[i] + "\n"
	s += "\n[W/S] wählen   [A/D] ändern   [E] bestätigen\n\nWASD laufen · Maus umsehen · Shift rennen · E benutzen"
	pause_lbl.text = s

func toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	pause_box.visible = p
	_pause_sel = 0
	if p:
		_pause_text()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		G.save_opts()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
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
	if e.is_action_pressed("fwd"):
		_pause_sel = (_pause_sel + 4) % 5
	elif e.is_action_pressed("back"):
		_pause_sel = (_pause_sel + 1) % 5
	elif e.is_action_pressed("left") or e.is_action_pressed("right"):
		var d := -1.0 if e.is_action_pressed("left") else 1.0
		if _pause_sel == 1:
			G.mouse_sens = clamp(G.mouse_sens + d * 0.00022, 0.00022, 0.0066)
		elif _pause_sel == 2:
			G.volume = clamp(G.volume + d * 0.1, 0.0, 1.5)
			Sfx.set_volume(G.volume)
	elif e.is_action_pressed("use") and not (e is InputEventMouseButton):
		match _pause_sel:
			0: toggle_pause()
			3:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode != Window.MODE_WINDOWED else Window.MODE_EXCLUSIVE_FULLSCREEN
			4:
				G.save_opts()
				if G.web:
					JavaScriptBridge.eval("location.reload()")
				else:
					get_tree().quit()
	if get_tree().paused:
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
	var id := _sub_id
	if dur < 0.0:
		dur = clamp(1.6 + text.length() * 0.058, 2.2, 8.0)
	sub.text = _fmt(text, who)
	sub.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(sub, "modulate:a", 1.0, 0.25)
	tw.tween_interval(dur)
	tw.tween_callback(func():
		if _sub_id == id:
			create_tween().tween_property(sub, "modulate:a", 0.0, 0.5))
	return dur

# Zeigt eine Zeile und wartet, bis sie vorbei ist.
func line(text: String, who := "", dur := -1.0) -> void:
	var d := say(text, who, dur)
	await G.wait(d + 0.35)

func clear_sub() -> void:
	_sub_id += 1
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
	prompt.text = txt
	dot.visible = label != "" and not get_tree().paused
	var hp: float = p.hold_progress()
	bar_bg.visible = hp > 0.0
	bar.size.x = 160.0 * hp
