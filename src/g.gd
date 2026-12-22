extends Node
# Globaler Zustand + Abkuerzungen. Autoload "G".

signal flag_changed(name)

const LOW_RES := Vector2i(480, 270)
var SAVE := "user://stand.cfg"

var main: Node
var player
var ui
var world: Node3D
var director

var loop_no := 0            # wie oft die Glocke geklingelt hat
var osd_base := 48211       # Zaehler, den die Kamera einblendet
var flags := {}
var test := false
var web := OS.has_feature("web")
var touch := false           # sobald ein Finger den Bildschirm beruehrt hat
# Steuerung: "desktop" = Tastatur + Maus, "touch" = alles am Bildschirm,
# "hybrid" = Tastatur wie am Desktop, Umsehen und Antippen am Bildschirm
const CTRL_MODES := ["desktop", "touch", "hybrid"]
const CTRL_NAMES := {"desktop": "Tastatur + Maus", "touch": "Touchscreen", "hybrid": "Tastatur + Touchscreen"}
var ctrl := "desktop"
signal ctrl_changed
var simple_audio := false    # Browser ohne Threads: Ton ohne Effekte, falls es knackt
var can_simple_audio := OS.has_feature("web") and not OS.has_feature("threads")
# Grafik: "real" = Koerperkamera (Foto-Texturen, gebackenes Licht), "psx" = grobe Pixel
const GFX_NAMES := {"real": "Realistisch", "psx": "PSX"}
var gfx := "psx"
var args := {}
var mouse_sens := 0.0022
var volume := 1.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	for a in OS.get_cmdline_user_args():
		var s: String = a.trim_prefix("--")
		if "=" in s:
			args[s.get_slice("=", 0)] = s.get_slice("=", 1)
		else:
			args[s] = "1"
	test = args.has("test") or args.has("shot")
	if test:
		# unsichtbares Testfenster: ohne VSync, sonst drosselt der Compositor auf 1 Bild/s
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 60
		SAVE = "user://stand_test.cfg"      # Testlaeufe fassen den echten Spielstand nicht an
	_setup_input()
	load_opts()

func default_ctrl() -> String:
	# im Browser auf Geraeten mit Touchscreen als Hauptbedienung: Touch-Steuerung
	# die Startseite sagt, womit gestartet wurde (Finger, Tastatur am Touch-Geraet, Maus)
	if str(args.get("ctrldef", "")) in CTRL_MODES:
		return args["ctrldef"]
	if web:
		var r = JavaScriptBridge.eval("((navigator.maxTouchPoints > 0) && (matchMedia('(pointer: coarse)').matches || /iPad|iPhone|iPod|Android/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1))) ? 1 : 0", true)
		if r != null and int(r) == 1:
			return "touch"
	return "desktop"

func default_gfx() -> String:
	# im Browser muss die realistische Fassung erst geladen werden: nur auf Wunsch
	return "psx" if web or test else "real"

func load_opts() -> void:
	gfx = default_gfx()
	mouse_sens = 0.0022
	volume = 1.0
	simple_audio = false
	ctrl = default_ctrl()
	var cf := ConfigFile.new()
	if cf.load(SAVE) == OK:
		mouse_sens = cf.get_value("opt", "sens", mouse_sens)
		volume = cf.get_value("opt", "vol", volume)
		simple_audio = can_simple_audio and bool(cf.get_value("opt", "simple_audio", false))
		var c := str(cf.get_value("opt", "ctrl", ctrl))
		if c in CTRL_MODES:
			ctrl = c
		var g := str(cf.get_value("opt", "gfx", gfx))
		if g in GFX_NAMES and not test:
			gfx = g

func set_ctrl(c: String) -> void:
	if c in CTRL_MODES and c != ctrl:
		ctrl = c
		ctrl_changed.emit()

# Loescht alles Gespeicherte: Spielstand und Einstellungen.
func wipe_data() -> void:
	# Datei wirklich entfernen: eine nur geleerte Datei uebernimmt der Browser-Speicher nicht
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	load_opts()
	ctrl_changed.emit()

# Tastendruecke als Ereignis zaehlen: ein sehr kurzer Druck (oder ein langsames Bild)
# geht sonst zwischen zwei Abfragen verloren.
var _taps := {"use": 0, "reflex": 0}

func _input(e: InputEvent) -> void:
	if get_tree().paused:
		return
	for a in _taps:
		if e.is_action_pressed(a):
			_taps[a] += 1

# Tippen / Bildschirmtaste zaehlt wie ein Tastendruck
func tap(a: String) -> void:
	if not get_tree().paused:
		_taps[a] += 1

func tap_n(a: String) -> int:
	return _taps.get(a, 0)

func save_opts() -> void:
	var cf := ConfigFile.new()
	cf.load(SAVE)
	cf.set_value("opt", "sens", mouse_sens)
	cf.set_value("opt", "vol", volume)
	cf.set_value("opt", "simple_audio", simple_audio)
	cf.set_value("opt", "ctrl", ctrl)
	cf.set_value("opt", "gfx", gfx)
	cf.save(SAVE)

func set_flag(n: String, v = true) -> void:
	flags[n] = v
	flag_changed.emit(n)

func flag(n: String) -> bool:
	return flags.get(n, false) == true

func wait(sec: float) -> void:
	if sec <= 0.0:
		return
	await get_tree().create_timer(sec, false).timeout

func _key(action: String, keys: Array, pad_btn := -1) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	if pad_btn >= 0:
		var j := InputEventJoypadButton.new()
		j.button_index = pad_btn
		InputMap.action_add_event(action, j)

func _axis(action: String, axis: int, dir: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = dir
	InputMap.action_add_event(action, e)

func _setup_input() -> void:
	_key("fwd", [KEY_W, KEY_UP])
	_key("back", [KEY_S, KEY_DOWN])
	_key("left", [KEY_A, KEY_LEFT])
	_key("right", [KEY_D, KEY_RIGHT])
	_key("sprint", [KEY_SHIFT], JOY_BUTTON_LEFT_STICK)
	_key("use", [KEY_E], JOY_BUTTON_A)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("use", mb)
	_key("reflex", [KEY_F], JOY_BUTTON_X)
	_key("pause", [KEY_ESCAPE], JOY_BUTTON_START)
	_key("skip", [KEY_SPACE, KEY_ENTER], JOY_BUTTON_B)
	_axis("fwd", JOY_AXIS_LEFT_Y, -1.0)
	_axis("back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("left", JOY_AXIS_LEFT_X, -1.0)
	_axis("right", JOY_AXIS_LEFT_X, 1.0)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("use", m)
	var t := InputEventJoypadMotion.new()
	t.axis = JOY_AXIS_TRIGGER_RIGHT
	t.axis_value = 1.0
	InputMap.action_add_event("sprint", t)
