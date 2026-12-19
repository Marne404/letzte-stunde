extends Node
# Globaler Zustand + Abkuerzungen. Autoload "G".

signal flag_changed(name)

const LOW_RES := Vector2i(480, 270)
const SAVE := "user://stand.cfg"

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
var simple_audio := false    # Browser ohne Threads: Ton ohne Effekte, falls es knackt
var can_simple_audio := OS.has_feature("web") and not OS.has_feature("threads")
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
	_setup_input()
	var cf := ConfigFile.new()
	if cf.load(SAVE) == OK:
		mouse_sens = cf.get_value("opt", "sens", mouse_sens)
		volume = cf.get_value("opt", "vol", volume)
		simple_audio = can_simple_audio and bool(cf.get_value("opt", "simple_audio", false))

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
