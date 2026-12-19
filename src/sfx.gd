extends Node
# Audio-Regie. Autoload "Sfx".
# Trockene Samples, Hall und Daempfung entstehen hier in den Bussen.

const DIR := "res://assets/audio/"

var lib := {}          # name -> AudioStream
var variants := {}     # basis -> [namen]
var _last_var := {}
var loops := {}        # id -> {p, base_db}
var world_root: Node3D
var _pool2d: Array[AudioStreamPlayer] = []
var _pool3d: Array[AudioStreamPlayer3D] = []
var _warned := {}

var tension := 0.0     # 0..1: Herzschlag
var breath := 0.0      # 0..1: Atmung
var panic := 0.0       # 0..1: Angst-Atem
var _heart_t := 0.0
var _breath_t := 0.0
var _lp_master: AudioEffectLowPassFilter
var _lp_world: AudioEffectLowPassFilter
var _lp_amb: AudioEffectLowPassFilter
var _reverb: AudioEffectReverb
var _dist: AudioEffectDistortion
var _pitch: AudioEffectPitchShift
var _rev_target := {"room": 0.3, "damp": 0.5, "wet": 0.1}
var _amb_lp_target := 20000.0
var _master_lp_target := 20500.0
var _world_lp_target := 20500.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_buses()
	_scan()
	for i in 14:
		var p := AudioStreamPlayer.new()
		_pb(p)
		add_child(p)
		_pool2d.append(p)

func _bus(name: String, send := "Master") -> int:
	var i := AudioServer.get_bus_index(name)
	if i >= 0:
		return i
	AudioServer.add_bus()
	i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, name)
	AudioServer.set_bus_send(i, send)
	return i

func _buses() -> void:
	_lp_master = AudioEffectLowPassFilter.new()
	_lp_master.cutoff_hz = 20500.0
	AudioServer.add_bus_effect(0, _lp_master)
	_dist = AudioEffectDistortion.new()
	_dist.mode = AudioEffectDistortion.MODE_LOFI
	_dist.drive = 0.0
	AudioServer.add_bus_effect(0, _dist)
	AudioServer.set_bus_effect_enabled(0, 1, false)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.6
	AudioServer.add_bus_effect(0, lim)
	var w := _bus("World")
	_lp_world = AudioEffectLowPassFilter.new()
	_lp_world.cutoff_hz = 20500.0
	AudioServer.add_bus_effect(w, _lp_world)
	_reverb = AudioEffectReverb.new()
	_reverb.dry = 1.0
	_reverb.wet = 0.1
	_reverb.room_size = 0.3
	_reverb.damping = 0.5
	_reverb.spread = 0.9
	_reverb.hipass = 0.15
	AudioServer.add_bus_effect(w, _reverb)
	_bus("Steps", "World")
	var a := _bus("Amb")
	_lp_amb = AudioEffectLowPassFilter.new()
	_lp_amb.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(a, _lp_amb)
	_bus("Self")
	_bus("Drone")
	_bus("UI")

func _scan() -> void:
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for f in d.get_files():
		var fn: String = f.trim_suffix(".import").trim_suffix(".remap")
		if not (fn.ends_with(".ogg") or fn.ends_with(".wav") or fn.ends_with(".mp3")):
			continue
		var name := fn.get_basename()
		if lib.has(name):
			continue
		lib[name] = null
		var m := RegEx.create_from_string("^(.*)_(\\d+)$").search(name)
		if m:
			var base := m.get_string(1)
			if not variants.has(base):
				variants[base] = []
			variants[base].append(name)

func has(name: String) -> bool:
	return lib.has(name) or variants.has(name)

func stream(name: String) -> AudioStream:
	if variants.has(name) and not lib.has(name):
		var list: Array = variants[name]
		var pick: String = list[G.rng.randi() % list.size()]
		if list.size() > 1:
			while pick == _last_var.get(name, ""):
				pick = list[G.rng.randi() % list.size()]
		_last_var[name] = pick
		name = pick
	if not lib.has(name):
		if not _warned.has(name):
			_warned[name] = true
			push_warning("Sound fehlt: " + name)
		return null
	if lib[name] == null:
		for ext in ["ogg", "wav", "mp3"]:
			var p: String = DIR + name + "." + ext
			if ResourceLoader.exists(p):
				lib[name] = load(p)
				break
	return lib[name]

# "Einfacher Ton": der Browser spielt die Klaenge selbst ab (keine Effekte, dafuer kein Knacken)
func _pb(p: Node) -> void:
	if G.simple_audio:
		p.set("playback_type", AudioServer.PLAYBACK_TYPE_SAMPLE)

func _free2d() -> AudioStreamPlayer:
	for p in _pool2d:
		if not p.playing:
			return p
	var np := AudioStreamPlayer.new()
	_pb(np)
	add_child(np)
	_pool2d.append(np)
	return np

func _free3d() -> AudioStreamPlayer3D:
	for p in _pool3d:
		if is_instance_valid(p) and not p.playing and not p.has_meta("held"):
			return p
	var np := AudioStreamPlayer3D.new()
	_pb(np)
	np.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	np.attenuation_filter_cutoff_hz = 9000.0
	np.attenuation_filter_db = -18.0
	world_root.add_child(np)
	_pool3d.append(np)
	return np

func play(name: String, db := 0.0, pitch := 1.0, bus := "Self", from := 0.0) -> AudioStreamPlayer:
	var s := stream(name)
	if s == null:
		return null
	var p := _free2d()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = bus
	p.play(from)
	return p

func at(name: String, pos: Vector3, db := 0.0, pitch := 1.0, unit := 6.0, bus := "World", maxd := 60.0) -> AudioStreamPlayer3D:
	var s := stream(name)
	if s == null or world_root == null:
		return null
	var p := _free3d()
	p.stream = s
	p.global_position = pos
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = unit
	p.max_distance = maxd
	p.bus = bus
	p.play()
	return p

# Dauerschleife (2D). id frei waehlbar.
func loop(id: String, name: String, db := 0.0, bus := "Amb", fade := 1.5, pitch := 1.0) -> void:
	if loops.has(id):
		if loops[id].name == name:
			vol(id, db, fade)
			return
		stop(id, fade)
	var s := stream(name)
	if s == null:
		return
	s = _looped(s)
	var p := AudioStreamPlayer.new()
	_pb(p)
	p.stream = s
	p.bus = bus
	p.pitch_scale = pitch
	p.volume_db = -60.0
	add_child(p)
	p.play(G.rng.randf() * max(0.0, s.get_length() - 0.5))
	loops[id] = {"p": p, "name": name}
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, max(0.02, fade))

func loop_at(id: String, name: String, pos: Vector3, db := 0.0, unit := 6.0, maxd := 45.0, bus := "World", pitch := 1.0) -> AudioStreamPlayer3D:
	if loops.has(id):
		stop(id, 0.0)
	var s := stream(name)
	if s == null or world_root == null:
		return null
	var p := AudioStreamPlayer3D.new()
	_pb(p)
	p.stream = _looped(s)
	p.bus = bus
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = maxd
	p.pitch_scale = pitch
	p.attenuation_filter_cutoff_hz = 8000.0
	world_root.add_child(p)
	p.global_position = pos
	p.play(G.rng.randf() * max(0.0, s.get_length() - 0.5))
	loops[id] = {"p": p, "name": name}
	return p

func _looped(s: AudioStream) -> AudioStream:
	var d := s.duplicate()
	if d is AudioStreamOggVorbis:
		d.loop = true
	elif d is AudioStreamWAV:
		d.loop_mode = AudioStreamWAV.LOOP_FORWARD
		d.loop_end = d.data.size() / (2 * (2 if d.stereo else 1))
	elif d is AudioStreamMP3:
		d.loop = true
	return d

func vol(id: String, db: float, fade := 1.0) -> void:
	if not loops.has(id):
		return
	var p = loops[id].p
	if not is_instance_valid(p):
		return
	if fade <= 0.0:
		p.volume_db = db
	else:
		var tw := create_tween()
		tw.tween_property(p, "volume_db", db, fade)

func pitch(id: String, v: float, fade := 0.0) -> void:
	if not loops.has(id):
		return
	var p = loops[id].p
	if fade <= 0.0:
		p.pitch_scale = v
	else:
		create_tween().tween_property(p, "pitch_scale", v, fade)

func stop(id: String, fade := 1.0) -> void:
	if not loops.has(id):
		return
	var p = loops[id].p
	loops.erase(id)
	if not is_instance_valid(p):
		return
	if fade <= 0.0:
		p.queue_free()
	else:
		var tw := create_tween()
		tw.tween_property(p, "volume_db", -60.0, fade)
		tw.tween_callback(p.queue_free)

func stop_all(fade := 0.0, keep: Array = []) -> void:
	for id in loops.keys():
		if not id in keep and not String(id).begins_with("b_"):
			stop(id, fade)

func silence_oneshots() -> void:
	for p in _pool2d:
		p.stop()
	for p in _pool3d:
		if is_instance_valid(p):
			p.stop()

# Raumklang
func room(kind: String, time := 0.0) -> void:
	match kind:
		"class": _rev_target = {"room": 0.38, "damp": 0.55, "wet": 0.16}
		"hall": _rev_target = {"room": 0.78, "damp": 0.25, "wet": 0.34}
		"out": _rev_target = {"room": 0.25, "damp": 0.7, "wet": 0.05}
		"house": _rev_target = {"room": 0.3, "damp": 0.6, "wet": 0.14}
		"void": _rev_target = {"room": 0.98, "damp": 0.15, "wet": 0.55}
		"memory": _rev_target = {"room": 0.85, "damp": 0.4, "wet": 0.45}
		"rocket": _rev_target = {"room": 0.55, "damp": 0.1, "wet": 0.3}
	if time <= 0.0:
		_reverb.room_size = _rev_target.room
		_reverb.damping = _rev_target.damp
		_reverb.wet = _rev_target.wet

func amb_lowpass(hz: float) -> void:
	_amb_lp_target = hz

func muffle(hz: float, instant := false) -> void:
	_master_lp_target = hz
	if instant:
		_lp_master.cutoff_hz = hz

func world_lowpass(hz: float) -> void:
	_world_lp_target = hz

func lofi(amount: float) -> void:
	AudioServer.set_bus_effect_enabled(0, 1, amount > 0.01)
	_dist.drive = clamp(amount, 0.0, 0.95)

func set_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clamp(v, 0.0001, 1.5)))

func _process(dt: float) -> void:
	var k: float = 1.0 - exp(-dt * 2.5)
	_reverb.room_size = lerp(_reverb.room_size, float(_rev_target.room), k)
	_reverb.damping = lerp(_reverb.damping, float(_rev_target.damp), k)
	_reverb.wet = lerp(_reverb.wet, float(_rev_target.wet), k)
	var kf: float = 1.0 - exp(-dt * 6.0)
	_lp_amb.cutoff_hz = lerp(_lp_amb.cutoff_hz, _amb_lp_target, kf)
	_lp_master.cutoff_hz = lerp(_lp_master.cutoff_hz, _master_lp_target, kf)
	_lp_world.cutoff_hz = lerp(_lp_world.cutoff_hz, _world_lp_target, kf)
	if get_tree().paused:
		return
	# Herzschlag: einzelne Schlaege, Tempo und Lautstaerke folgen der Anspannung
	if tension > 0.03:
		_heart_t -= dt
		if _heart_t <= 0.0:
			var bpm: float = lerp(58.0, 150.0, tension)
			_heart_t = 60.0 / bpm
			play("heart", lerp(-26.0, -3.0, pow(tension, 0.7)), lerp(0.9, 1.12, tension), "Self")
	# Atem als Schleifen, Lautstaerke folgt Anstrengung und Angst
	var br_run: float = clamp(1.0 - abs(breath - 0.45) / 0.35, 0.0, 1.0) if breath > 0.12 else 0.0
	var br_spr: float = clamp((breath - 0.55) / 0.3, 0.0, 1.0)
	_breath_loop("b_run", "breath_run", br_run, -15.0, dt)
	_breath_loop("b_spr", "breath_sprint", br_spr, -10.0, dt)
	_breath_loop("b_fear", "breath_fear", panic, -11.0, dt)

func _breath_loop(id: String, name: String, v: float, db: float, dt: float) -> void:
	if v > 0.02 and not loops.has(id):
		loop(id, name, -50.0, "Self", 0.05)
	if not loops.has(id):
		return
	var p = loops[id].p
	if not is_instance_valid(p):
		loops.erase(id)
		return
	var target: float = lerp(-50.0, db, clamp(v, 0.0, 1.0))
	p.volume_db = lerp(float(p.volume_db), target, 1.0 - exp(-dt * 2.5))
	if v <= 0.02 and p.volume_db < -46.0:
		stop(id, 0.1)
