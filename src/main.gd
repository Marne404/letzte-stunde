extends Node
# Aufbau der Bildkette:
#   world_vp (3D, PSX-Aufloesung) -> accum_vp (Sensor-Nachzieher) -> post_vp (Linse, Belichtung, Dither, OSD)
#   -> Bildschirm (scharfes Upscaling) + UI in voller Aufloesung.

var world_vp: SubViewport
var accum_vp: SubViewport
var post_vp: SubViewport
var lens: ShaderMaterial
var accum: ShaderMaterial
var screen: TextureRect
var osd: Label
var osd2: Label
var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var world: Node3D

var exposure := 1.0
var exp_key := 0.30
var exp_min := 0.55
var exp_max := 3.4
var exp_lock := -1.0
var _meter_n := 0
var _lum := 0.3
var lens_fx := {}          # Zusatzwerte der Regie (glitch, fade, cloth_amt, ...)
var _env_cur := {}
var _env_tgt := {}
var _env_rate := 2.0
var zone := ""
var zone_lock := ""
var osd_time := 16.0 * 3600 + 10 * 60 + 2
var osd_mode := "cam"
var osd_run := true
var trail := 0.0

# --- Realistische Bildkette (Einstellung "Grafik") ---
var real := false
var REAL_RES := Vector2i(1280, 720)
var accum_rect: ColorRect
var lens_rect: ColorRect
var final_mat: ShaderMaterial
var osd_root: Control
var meter_vp: SubViewport
var sky_psx: Sky
var sky_real: Sky
var sky_real_mat: ShaderMaterial
var sky_info := {}
var rexp := 1.0
var _env_name := "dusk"
var _sky_name := ""
var _last_fwd := Vector2.ZERO
var _set_cache := {}
# Himmel, Nebel, Belichtung der realistischen Fassung; Eingriffe der Regie (env_override) wirken verhaeltnisgleich mit
const RENVS := {
	"dusk": {"sky": "belfast_sunset_puresky", "fog": Color(0.30, 0.25, 0.27), "fog_a": 18.0, "fog_b": 210.0, "amb": Color(0.5, 0.45, 0.55), "amb_e": 0.5,
		"key": 0.29, "desat": 0.1, "grade": Color(1.0, 0.985, 0.96), "noise": 0.05, "trail": 0.1, "mul": Color(1, 1, 1), "emin": 0.16, "emax": 5.0},
	"class": {"sky": "belfast_sunset_puresky", "fog": Color(0.30, 0.25, 0.27), "fog_a": 25.0, "fog_b": 260.0, "amb": Color(0.6, 0.52, 0.42), "amb_e": 0.25,
		"key": 0.34, "desat": 0.1, "grade": Color(1.0, 0.985, 0.95), "noise": 0.05, "trail": 0.1, "mul": Color(1, 1, 1), "emin": 0.5, "emax": 7.0},
	"hall": {"sky": "belfast_sunset_puresky", "fog": Color(0.12, 0.13, 0.12), "fog_a": 8.0, "fog_b": 120.0, "amb": Color(0.45, 0.5, 0.45), "amb_e": 0.2,
		"key": 0.29, "desat": 0.15, "grade": Color(0.97, 1.0, 0.95), "noise": 0.07, "trail": 0.14, "mul": Color(1, 1, 1), "emin": 0.5, "emax": 6.0},
	"house": {"sky": "belfast_sunset_puresky", "fog": Color(0.01, 0.011, 0.014), "fog_a": 3.0, "fog_b": 40.0, "amb": Color(0.4, 0.45, 0.6), "amb_e": 0.03,
		"key": 0.21, "desat": 0.25, "grade": Color(0.95, 0.98, 1.03), "noise": 0.11, "trail": 0.25, "mul": Color(1, 1, 1), "emin": 0.6, "emax": 9.0},
	"memory": {"sky": "kloppenheim_06_puresky", "fog": Color(1.0, 0.92, 0.76), "fog_a": 4.0, "fog_b": 130.0, "amb": Color(1.0, 0.92, 0.75), "amb_e": 0.8,
		"key": 0.5, "desat": 0.15, "grade": Color(1.05, 1.0, 0.88), "noise": 0.06, "trail": 0.35, "mul": Color(1.25, 1.1, 0.9), "emin": 0.4, "emax": 4.0},
	"memory_night": {"sky": "rogland_moonlit_night", "fog": Color(0.02, 0.022, 0.035), "fog_a": 3.0, "fog_b": 40.0, "amb": Color(0.4, 0.5, 0.8), "amb_e": 0.04,
		"key": 0.18, "desat": 0.3, "grade": Color(0.94, 0.97, 1.05), "noise": 0.11, "trail": 0.35, "mul": Color(1, 1, 1), "emin": 0.6, "emax": 8.0},
	"void": {"sky": "", "fog": Color(0, 0, 0), "fog_a": 6.0, "fog_b": 60.0, "amb": Color(0.6, 0.7, 0.7), "amb_e": 0.2,
		"key": 0.2, "desat": 0.35, "grade": Color(0.94, 1.02, 1.0), "noise": 0.08, "trail": 0.3, "mul": Color(0, 0, 0), "emin": 0.5, "emax": 5.0},
	"rocket": {"sky": "", "fog": Color(0, 0.003, 0.006), "fog_a": 8.0, "fog_b": 90.0, "amb": Color(0.4, 0.55, 0.65), "amb_e": 0.1,
		"key": 0.25, "desat": 0.25, "grade": Color(0.93, 1.0, 1.05), "noise": 0.06, "trail": 0.15, "mul": Color(0, 0, 0), "emin": 0.5, "emax": 5.0},
}

const ENVS := {
	"dusk": {
		"fog": Color(0.42, 0.27, 0.3), "fog_a": 7.0, "fog_b": 85.0,
		"amb": Color(0.34, 0.3, 0.42), "amb_e": 0.62,
		"sun": Color(1.0, 0.56, 0.3), "sun_e": 0.62, "fill": Color(0.3, 0.32, 0.55), "fill_e": 0.42,
		"top": Color(0.05, 0.06, 0.17), "mid": Color(0.36, 0.2, 0.33), "hor": Color(0.93, 0.47, 0.2),
		"stars": 0.0, "tear": 0.0, "key": 0.27, "desat": 0.08, "grade": Color(1.0, 0.97, 0.94), "noise": 0.05, "trail": 0.22,
	},
	"class": {
		"fog": Color(0.2, 0.17, 0.17), "fog_a": 14.0, "fog_b": 110.0,
		"amb": Color(0.42, 0.36, 0.34), "amb_e": 0.34,
		"sun": Color(1.0, 0.56, 0.3), "sun_e": 0.62, "fill": Color(0.3, 0.32, 0.55), "fill_e": 0.42,
		"top": Color(0.05, 0.06, 0.17), "mid": Color(0.36, 0.2, 0.33), "hor": Color(0.93, 0.47, 0.2),
		"stars": 0.0, "tear": 0.0, "key": 0.25, "desat": 0.1, "grade": Color(1.0, 0.98, 0.92), "noise": 0.05, "trail": 0.2,
	},
	"hall": {
		"fog": Color(0.09, 0.1, 0.09), "fog_a": 5.0, "fog_b": 38.0,
		"amb": Color(0.3, 0.36, 0.3), "amb_e": 0.22,
		"sun": Color(1.0, 0.56, 0.3), "sun_e": 0.62, "fill": Color(0.3, 0.32, 0.55), "fill_e": 0.42,
		"top": Color(0.05, 0.06, 0.17), "mid": Color(0.36, 0.2, 0.33), "hor": Color(0.93, 0.47, 0.2),
		"stars": 0.0, "tear": 0.0, "key": 0.22, "desat": 0.16, "grade": Color(0.94, 1.0, 0.92), "noise": 0.07, "trail": 0.3,
	},
	"house": {
		"fog": Color(0.02, 0.02, 0.03), "fog_a": 2.5, "fog_b": 17.0,
		"amb": Color(0.2, 0.22, 0.34), "amb_e": 0.1,
		"sun": Color(1.0, 0.56, 0.3), "sun_e": 0.5, "fill": Color(0.3, 0.32, 0.55), "fill_e": 0.35,
		"top": Color(0.03, 0.04, 0.12), "mid": Color(0.2, 0.12, 0.24), "hor": Color(0.6, 0.28, 0.16),
		"stars": 0.0, "tear": 0.0, "key": 0.17, "desat": 0.3, "grade": Color(0.9, 0.95, 1.05), "noise": 0.1, "trail": 0.5,
	},
	"memory": {
		"fog": Color(1.0, 0.93, 0.78), "fog_a": 3.0, "fog_b": 34.0,
		"amb": Color(1.0, 0.92, 0.75), "amb_e": 0.85,
		"sun": Color(1.0, 0.92, 0.7), "sun_e": 1.1, "fill": Color(0.8, 0.8, 0.7), "fill_e": 0.5,
		"top": Color(0.75, 0.82, 0.9), "mid": Color(1.0, 0.93, 0.8), "hor": Color(1.0, 0.97, 0.88),
		"stars": 0.0, "tear": 0.0, "key": 0.56, "desat": 0.25, "grade": Color(1.08, 1.0, 0.82), "noise": 0.09, "trail": 0.55,
	},
	"memory_night": {
		"fog": Color(0.03, 0.03, 0.06), "fog_a": 2.0, "fog_b": 16.0,
		"amb": Color(0.2, 0.24, 0.4), "amb_e": 0.16,
		"sun": Color(0.3, 0.4, 0.7), "sun_e": 0.0, "fill": Color(0.2, 0.25, 0.5), "fill_e": 0.0,
		"top": Color(0.01, 0.01, 0.04), "mid": Color(0.03, 0.03, 0.08), "hor": Color(0.06, 0.06, 0.12),
		"stars": 0.6, "tear": 0.0, "key": 0.2, "desat": 0.4, "grade": Color(0.9, 0.95, 1.1), "noise": 0.11, "trail": 0.55,
	},
	"void": {
		"fog": Color(0.0, 0.0, 0.0), "fog_a": 4.0, "fog_b": 46.0,
		"amb": Color(0.5, 0.6, 0.6), "amb_e": 0.5,
		"sun": Color(0.6, 0.8, 0.8), "sun_e": 0.2, "fill": Color(0.3, 0.4, 0.4), "fill_e": 0.2,
		"top": Color(0.0, 0.0, 0.0), "mid": Color(0.0, 0.0, 0.0), "hor": Color(0.0, 0.02, 0.01),
		"stars": 0.0, "tear": 1.0, "key": 0.26, "desat": 0.5, "grade": Color(0.9, 1.05, 1.0), "noise": 0.08, "trail": 0.4,
	},
	"rocket": {
		"fog": Color(0.0, 0.01, 0.02), "fog_a": 6.0, "fog_b": 60.0,
		"amb": Color(0.3, 0.45, 0.55), "amb_e": 0.22,
		"sun": Color(0.6, 0.8, 1.0), "sun_e": 0.0, "fill": Color(0.3, 0.4, 0.4), "fill_e": 0.0,
		"top": Color(0.0, 0.0, 0.0), "mid": Color(0.0, 0.0, 0.0), "hor": Color(0.0, 0.0, 0.0),
		"stars": 1.0, "tear": 0.0, "key": 0.24, "desat": 0.35, "grade": Color(0.88, 1.0, 1.08), "noise": 0.06, "trail": 0.25,
	},
}

func _ready() -> void:
	G.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pipeline()
	_environment()
	var ui_script: Script = load("res://src/ui.gd")
	var ui: CanvasLayer = ui_script.new()
	add_child(ui)
	G.ui = ui
	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world_vp.add_child(world)
	G.world = world
	Sfx.world_root = world
	Sfx.set_volume(G.volume)
	var p := Player.new()
	p.name = "Player"
	world.add_child(p)
	G.player = p
	set_env("dusk", 0.0)
	var dir_script: Script = load("res://src/director.gd")
	var d: Node = dir_script.new()
	d.name = "Director"
	d.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(d)
	G.director = d
	if G.gfx == "real":
		choose_gfx.call_deferred("real")
	if G.test:
		var ts: Script = load("res://src/testdrive.gd")
		var t: Node = ts.new()
		add_child(t)

func _pipeline() -> void:
	var low := G.LOW_RES
	post_vp = SubViewport.new()
	post_vp.size = low
	post_vp.disable_3d = true
	post_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(post_vp)
	accum_vp = SubViewport.new()
	accum_vp.size = low
	accum_vp.disable_3d = true
	accum_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	accum_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	post_vp.add_child(accum_vp)
	world_vp = SubViewport.new()
	world_vp.size = low
	world_vp.audio_listener_enable_3d = true
	world_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_vp.msaa_3d = Viewport.MSAA_DISABLED
	world_vp.positional_shadow_atlas_size = 0
	accum_vp.add_child(world_vp)

	var ar := ColorRect.new()
	ar.size = Vector2(low)
	accum = ShaderMaterial.new()
	accum.shader = load("res://shaders/accum.gdshader")
	accum.set_shader_parameter("src", world_vp.get_texture())
	ar.material = accum
	accum_vp.add_child(ar)
	accum_rect = ar

	var lr := ColorRect.new()
	lr.size = Vector2(low)
	lens = ShaderMaterial.new()
	lens.shader = load("res://shaders/lens.gdshader")
	lens.set_shader_parameter("src", accum_vp.get_texture())
	lens.set_shader_parameter("res", Vector2(low))
	lens.set_shader_parameter("cloth", Mats.tex("cloth"))
	lr.material = lens
	post_vp.add_child(lr)
	lens_rect = lr
	osd_root = Control.new()
	post_vp.add_child(osd_root)

	var f: FontFile = load("res://assets/fonts/Silkscreen-Regular.ttf")
	osd = Label.new()
	osd.add_theme_font_override("font", f)
	osd.add_theme_font_size_override("font_size", 8)
	osd.add_theme_color_override("font_color", Color(1, 1, 1, 0.82))
	osd.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	osd.add_theme_constant_override("line_spacing", -2)
	osd.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	osd.position = Vector2(low.x - 178, 22)
	osd.size = Vector2(140, 24)
	osd_root.add_child(osd)
	osd2 = Label.new()
	osd2.add_theme_font_override("font", f)
	osd2.add_theme_font_size_override("font_size", 8)
	osd2.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	osd2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	osd2.position = Vector2(40, low.y - 36)
	osd2.size = Vector2(200, 12)
	osd_root.add_child(osd2)

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE      # sonst schluckt der Hintergrund jede Mausbewegung
	add_child(bg)
	var arc := AspectRatioContainer.new()
	arc.ratio = float(low.x) / low.y
	arc.set_anchors_preset(Control.PRESET_FULL_RECT)
	arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arc)
	screen = TextureRect.new()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.texture = post_vp.get_texture()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/final.gdshader")
	fm.set_shader_parameter("src", post_vp.get_texture())
	fm.set_shader_parameter("res", Vector2(low))
	screen.material = fm
	final_mat = fm
	arc.add_child(screen)
	RenderingServer.global_shader_parameter_set("psx_snap", Vector2(low) * 0.5)

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("clouds", Mats.tex("clouds"))
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky = sky
	sky_psx = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 1.0
	env.fog_sky_affect = 0.0
	env.fog_light_energy = 1.0
	env.fog_density = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	world_vp.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-14, -127, 0)   # tief im Westen
	sun.light_cull_mask = 1
	sun.shadow_enabled = false
	world_vp.add_child(sun)
	fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-55, 110, 0)
	fill.light_cull_mask = 1
	fill.shadow_enabled = false
	world_vp.add_child(fill)

func set_env(name: String, time := 1.5) -> void:
	_env_name = name
	_env_tgt = ENVS[name].duplicate()
	_env_cur.erase("r_sky")
	for k in RENVS[name]:
		if k != "sky":
			_env_tgt["r_" + k] = RENVS[name][k]
	if time <= 0.0 or _env_cur.is_empty():
		_env_cur = _env_tgt.duplicate()
		_apply_env()
	_env_rate = 3.0 / max(0.05, time)

func env_override(key: String, v) -> void:
	if key.begins_with("r_"):      # gilt nur fuer die realistische Fassung
		_env_tgt[key] = v
		if v is String:
			_env_cur[key] = v
		return
	_env_tgt[key] = v
	# dasselbe Verhaeltnis auf die realistische Fassung uebertragen
	var base = ENVS[_env_name].get(key)
	if key == "hor":
		_env_tgt["r_mul"] = _ratio(RENVS[_env_name].mul, v, base)
	elif RENVS[_env_name].has(key):
		var rb = RENVS[_env_name][key]
		if v is Color:
			_env_tgt["r_" + key] = _ratio(rb, v, base)
		elif float(base) > 0.0001:
			_env_tgt["r_" + key] = float(rb) * float(v) / float(base)
		else:
			_env_tgt["r_" + key] = v

func _ratio(rb: Color, v: Color, base: Color) -> Color:
	return Color(rb.r * clamp(v.r / max(base.r, 0.02), 0.0, 3.0), rb.g * clamp(v.g / max(base.g, 0.02), 0.0, 3.0), rb.b * clamp(v.b / max(base.b, 0.02), 0.0, 3.0))

func _put(o: Object, prop: String, v) -> void:
	# nur bei echter Aenderung setzen: sonst rechnet Godot den Himmel jedes Bild neu
	var k := "%d|%s" % [o.get_instance_id(), prop]
	if _set_cache.has(k) and typeof(_set_cache[k]) == typeof(v) and _set_cache[k] == v:
		return
	_set_cache[k] = v
	if o is ShaderMaterial:
		(o as ShaderMaterial).set_shader_parameter(prop, v)
	else:
		o.set(prop, v)

func _apply_real() -> void:
	var e := _env_cur
	env.fog_light_color = e.r_fog
	env.fog_depth_begin = e.r_fog_a
	env.fog_depth_end = e.r_fog_b
	env.ambient_light_color = e.r_amb
	env.ambient_light_energy = e.r_amb_e
	sun.light_energy = 0.0
	fill.light_energy = 0.0
	var sn: String = e.get("r_sky", RENVS[_env_name].sky)
	if sn != _sky_name and sn != "":
		_sky_name = sn
		var i: Dictionary = sky_info[sn]
		sky_real_mat.set_shader_parameter("pano", load("res://assets/real/sky/%s.jpg" % sn))
		sky_real_mat.set_shader_parameter("gain", i.gain)
		sky_real_mat.set_shader_parameter("rot", i.rot)
	var m: Color = e.r_mul
	_put(sky_real_mat, "mul", Vector3(snappedf(m.r, 0.02), snappedf(m.g, 0.02), snappedf(m.b, 0.02)))
	_put(sky_real_mat, "stars", snappedf(e.stars, 0.02))
	_put(sky_real_mat, "tear", snappedf(e.tear, 0.02))
	trail = e.r_trail

# Umschalten der ganzen Bildkette
# --- Umschalten der Grafik ---------------------------------------------------
# Im Browser liegt die realistische Fassung in eigenen Paketen neben dem Spiel (real.json zaehlt sie auf)
# und wird erst geholt, wenn sie gewaehlt ist.
var _gfx_busy := false
var _gfx_err := ""
var _gfx_done := 0
var _gfx_total := 0

func gfx_note() -> String:
	if _gfx_err != "":
		return "   " + _gfx_err
	if G.gfx != "real" or real:
		return ""
	if _gfx_total > 0 and _gfx_done < _gfx_total:
		return "   lädt %d von %d MB" % [int(_gfx_done / 1e6), int(ceil(_gfx_total / 1e6))]
	return "   einen Moment …"

func choose_gfx(m: String) -> void:
	G.gfx = m
	_gfx_err = ""
	if m == "psx":
		set_real(false)
		return
	if _gfx_busy or real:
		return
	_gfx_busy = true
	if not Real.available() and not await _fetch_real():
		_gfx_busy = false
		if G.gfx == "real":
			G.gfx = "psx"
			_gfx_err = "(Laden fehlgeschlagen)"
		_gfx_refresh()
		return
	_gfx_refresh()
	# ein Bild abwarten, damit "einen Moment" noch zu sehen ist
	await get_tree().process_frame
	await get_tree().process_frame
	# waehrend gespielt wird nicht ruckeln: erst in der Pause, am Titel oder bei schwarzem Bild umschalten
	while G.gfx == "real" and not (get_tree().paused or G.director == null or G.director.phase == "title" or float(lens_fx.get("fade", 0.0)) > 0.98):
		await get_tree().process_frame
	_gfx_busy = false
	if G.gfx == "real":
		set_real(true)
	_gfx_refresh()

func _gfx_refresh() -> void:
	if G.ui and G.ui.pause_box.visible:
		G.ui._pause_text()

# Der Browser laedt und entpackt selbst (viel schneller als HTTPRequest, das je Bild nur ein Stueck abholt)
const LOADER_JS := """
(function () {
	const L = window._lsreal = { got: 0, total: 0, state: 'lauf', files: [], bufs: {} };
	const base = new URL('.', location.href).href;
	const one = async (f, v) => {
		const r = await fetch(base + f[0] + '?v=' + v);
		if (!r.ok) { throw new Error(f[0] + ' ' + r.status); }
		const rd = r.body.getReader(); const parts = [];
		for (;;) { const q = await rd.read(); if (q.done) { break; } parts.push(q.value); L.got += q.value.length; }
		let blob = new Blob(parts); const h = new Uint8Array(await blob.slice(0, 2).arrayBuffer());
		if (h[0] === 0x1f && h[1] === 0x8b) { blob = await new Response(blob.stream().pipeThrough(new DecompressionStream('gzip'))).blob(); }
		L.bufs[f[0]] = await blob.arrayBuffer(); L.files.push(f[0]);
	};
	(async () => {
		const info = await (await fetch(base + 'real.json', { cache: 'no-cache' })).json();
		const kind = (/[?&]pack=([dm])/.exec(location.search) || [0, KIND])[1];
		const list = info.g.concat(kind === 'd' ? info.d : info.m);
		L.total = list.reduce((n, f) => n + f[1], 0);
		const q = list.slice(); const work = async () => { while (q.length) { await one(q.shift(), info.v); } };
		await Promise.all([work(), work(), work()]);
		L.state = 'fertig';
	})().catch((e) => { console.error('Realistische Grafik:', e); L.state = 'fehler'; });
	window._lsnext = () => L.files.length ? L.files.shift() : '';
	window._lstake = (n) => { const b = L.bufs[n]; delete L.bufs[n]; return b; };
})()
"""

func _fetch_real() -> bool:
	if not G.web:
		return false
	var kind := "d" if RenderingServer.has_os_feature("s3tc") else "m"
	JavaScriptBridge.eval(LOADER_JS.replace("KIND", "'%s'" % kind), true)
	var win := JavaScriptBridge.get_interface("window")
	_gfx_total = 0
	_gfx_done = 0
	_gfx_tick()
	while true:
		await get_tree().create_timer(0.1).timeout
		var st := str(JavaScriptBridge.eval("window._lsreal.state", true))
		_gfx_total = int(JavaScriptBridge.eval("window._lsreal.total", true))
		_gfx_done = int(JavaScriptBridge.eval("window._lsreal.got", true))
		if st == "fehler":
			return false
		var n := str(JavaScriptBridge.eval("window._lsnext()", true))
		if n == "":
			if st == "fertig":
				break
			continue
		var raw := JavaScriptBridge.js_buffer_to_packed_byte_array(win._lstake(n))
		var to := "/tmp/" + n.trim_suffix(".gz")
		var out := FileAccess.open(to, FileAccess.WRITE)
		if out == null or raw.is_empty():
			return false
		out.store_buffer(raw)
		out.close()
		if not ProjectSettings.load_resource_pack(to):
			return false
	return Real.available()

func _gfx_tick() -> void:
	if _gfx_busy and not real:
		_gfx_refresh()
		get_tree().create_timer(0.5).timeout.connect(_gfx_tick)

func set_real(v: bool) -> void:
	if v == real:
		return
	real = v
	Real.set_on(v)
	if G.player and G.player.cam:
		G.player.cam.fov = 94.0 if v else 86.0
	if G.director and G.director.acts:
		G.director.acts.mirror_gfx(v)
	var r := REAL_RES if v else G.LOW_RES
	for vp in [world_vp, accum_vp, post_vp]:
		vp.size = r
	accum_rect.size = Vector2(r)
	lens_rect.size = Vector2(r)
	world_vp.msaa_3d = Viewport.MSAA_2X if v else Viewport.MSAA_DISABLED
	world_vp.use_hdr_2d = false
	lens.shader = load("res://shaders/real/lens.gdshader" if v else "res://shaders/lens.gdshader")
	lens.set_shader_parameter("res", Vector2(r))
	lens.set_shader_parameter("cloth", Real.ph("rough_linen_d.jpg") if v else Mats.tex("cloth"))
	final_mat.set_shader_parameter("res", Vector2(r))
	final_mat.set_shader_parameter("scan", 0.0 if v else 0.06)
	final_mat.set_shader_parameter("grain", 0.012 if v else 0.035)
	osd_root.scale = Vector2.ONE * (float(r.x) / G.LOW_RES.x)
	var f: Font = load("res://assets/fonts/Silkscreen-Regular.ttf")
	if v:
		f = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	for l in [osd, osd2]:
		l.add_theme_font_override("font", f)
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if v else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	RenderingServer.global_shader_parameter_set("psx_snap", Vector2(r) * 0.5)
	RenderingServer.global_shader_parameter_set("psx_affine", 0.0 if v else 0.45)
	if v and sky_real == null:
		sky_info = Real._json("res://assets/real/sky/sky.json")
		sky_real = Sky.new()
		sky_real_mat = ShaderMaterial.new()
		sky_real_mat.shader = load("res://shaders/real/sky.gdshader")
		sky_real.sky_material = sky_real_mat
		sky_real.radiance_size = Sky.RADIANCE_SIZE_128
		sky_real.process_mode = Sky.PROCESS_MODE_QUALITY
		meter_vp = SubViewport.new()
		meter_vp.size = Vector2i(44, 28)
		meter_vp.disable_3d = true
		var tr := TextureRect.new()
		tr.texture = world_vp.get_texture()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.size = Vector2(44, 28)
		meter_vp.add_child(tr)
		add_child(meter_vp)
	if meter_vp:
		meter_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if v else SubViewport.UPDATE_DISABLED
	env.sky = sky_real if v else sky_psx
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if v else Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if v else Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.glow_enabled = v
	if v:
		env.glow_intensity = 0.55
		env.glow_strength = 1.1
		env.glow_bloom = 0.04
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		env.glow_hdr_threshold = 1.0
		env.glow_hdr_scale = 1.6
	env.ssao_enabled = v
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	_set_cache.clear()
	_sky_name = ""
	_apply_env()

func _process_real(dt: float) -> void:
	_meter_n += 1
	if _meter_n % 4 == 0:
		var img := meter_vp.get_texture().get_image()
		if img != null and not img.is_empty():
			var sum := 0.0
			var wsum := 0.0
			for j in range(1, 27, 2):
				for i in range(1, 43, 3):
					var c := img.get_pixel(i, j)
					# Mitte und Boden zaehlen mehr, Himmel und Lampen duerfen ausbrennen
					var w: float = (2.0 if (i > 12 and i < 32 and j > 6 and j < 23) else 1.0) * (0.45 + 1.1 * j / 28.0)
					sum += minf(0.72, c.get_luminance()) * w
					wsum += w
			_lum = sum / wsum
	var e := _env_cur
	var want: float = clamp(rexp * clamp(pow(float(e.r_key) / max(0.01, _lum), 1.6), 0.2, 5.0), e.r_emin, e.r_emax)
	if exp_lock > 0.0:
		want = clamp(exp_lock * 1.5, e.r_emin, e.r_emax)
	var rate: float = 2.4 if want < rexp else 1.0
	rexp = exp(lerp(log(rexp), log(want), 1.0 - exp(-dt * rate)))
	env.tonemap_exposure = rexp
	exposure = rexp
	var gain: float = clamp(log(rexp / 1.5) / log(6.0), 0.0, 1.0)
	lens.set_shader_parameter("exposure", 1.0)
	lens.set_shader_parameter("gain_noise", float(e.r_noise) * (0.7 + gain * 0.9) + float(lens_fx.get("noise", 0.0)))
	lens.set_shader_parameter("desat", clamp(float(e.r_desat) + float(lens_fx.get("desat", 0.0)), 0.0, 1.0))
	lens.set_shader_parameter("grade", e.r_grade)
	# Bewegungsunschaerfe aus der Drehung der Kamera
	if G.player and G.player.cam:
		var fw: Vector3 = -G.player.cam.global_transform.basis.z
		var a := Vector2(atan2(fw.x, -fw.z), asin(clamp(fw.y, -1.0, 1.0)))
		var d: Vector2 = Vector2(wrapf(a.x - _last_fwd.x, -PI, PI), a.y - _last_fwd.y) * clamp(0.0166 / max(dt, 0.001), 0.3, 1.5)
		_last_fwd = a
		var mb := Vector2(d.x / 1.95, -d.y / 1.45) * 0.75
		lens.set_shader_parameter("mblur", mb.limit_length(0.07) if d.length() < 0.6 else Vector2.ZERO)
	return

func _apply_env() -> void:
	if real:
		_apply_real()
		return
	var e := _env_cur
	env.fog_light_color = e.fog
	env.fog_depth_begin = e.fog_a
	env.fog_depth_end = e.fog_b
	env.ambient_light_color = e.amb
	env.ambient_light_energy = e.amb_e
	sun.light_color = e.sun
	sun.light_energy = e.sun_e
	fill.light_color = e.fill
	fill.light_energy = e.fill_e
	sky_mat.set_shader_parameter("top", e.top)
	sky_mat.set_shader_parameter("mid", e.mid)
	sky_mat.set_shader_parameter("horizon", e.hor)
	sky_mat.set_shader_parameter("stars", e.stars)
	sky_mat.set_shader_parameter("tear", e.tear)
	exp_key = e.key
	trail = e.trail

func fx(key: String, v) -> void:
	lens_fx[key] = v

func fx_tween(key: String, to: float, time: float) -> Tween:
	var from: float = lens_fx.get(key, 0.0)
	var tw := create_tween()
	tw.tween_method(func(v): lens_fx[key] = v, from, to, max(0.001, time))
	return tw

func _process(dt: float) -> void:
	# Umgebung weich ueberblenden
	if not _env_tgt.is_empty():
		var k: float = 1.0 - exp(-dt * _env_rate)
		for key in _env_tgt:
			var a = _env_cur.get(key, _env_tgt[key])
			var b = _env_tgt[key]
			if a is Color:
				_env_cur[key] = (a as Color).lerp(b, k)
			elif b is String:
				_env_cur[key] = b
			else:
				_env_cur[key] = lerp(float(a), float(b), k)
		_apply_env()

	if real:
		Real.tick()
		_process_real(dt)
		_lens_common(clamp((rexp - 1.0) / 4.0, 0.0, 1.0) * 0.4)
		return
	# Belichtungsmessung (mittenbetont) alle paar Bilder
	_meter_n += 1
	if _meter_n % 5 == 0:
		var img := world_vp.get_texture().get_image()
		if img != null and not img.is_empty():
			var sum := 0.0
			var wsum := 0.0
			for j in 7:
				for i in 11:
					var c := img.get_pixel(int((i + 0.5) / 11.0 * img.get_width()), int((j + 0.5) / 7.0 * img.get_height()))
					var w: float = 1.6 if (i > 2 and i < 8 and j > 1 and j < 5) else 1.0
					sum += min(1.0, c.get_luminance()) * w
					wsum += w
			_lum = sum / wsum
	var target: float = clamp(exp_key / max(0.02, _lum), exp_min, exp_max)
	if exp_lock > 0.0:
		target = exp_lock
	var rate: float = 2.2 if target < exposure else 0.85   # abblenden schneller als aufhellen
	exposure = lerp(exposure, target, 1.0 - exp(-dt * rate))

	var gain: float = clamp((exposure - 0.8) / 2.2, 0.0, 1.0)
	var e := _env_cur
	lens.set_shader_parameter("exposure", exposure)
	lens.set_shader_parameter("gain_noise", float(e.get("noise", 0.05)) * (0.7 + gain * 1.6) + float(lens_fx.get("noise", 0.0)))
	lens.set_shader_parameter("desat", clamp(float(e.get("desat", 0.0)) + float(lens_fx.get("desat", 0.0)), 0.0, 1.0))
	lens.set_shader_parameter("grade", e.get("grade", Color.WHITE))
	_lens_common(gain)

func _lens_common(gain: float) -> void:
	var dt := get_process_delta_time()
	for key in ["glitch", "blocks", "fade", "cloth_amt", "white", "tunnel", "roll_bar"]:
		lens.set_shader_parameter(key, float(lens_fx.get(key, 0.0)))
	lens.set_shader_parameter("fade_color", lens_fx.get("fade_color", Color.BLACK))
	lens.set_shader_parameter("distort", 0.42 + float(lens_fx.get("distort", 0.0)))
	# Nachzieher: im Dunkeln und bei Gain staerker
	var tr: float = clamp(trail + gain * 0.25 + float(lens_fx.get("trail", 0.0)), 0.0, 0.92)
	accum.set_shader_parameter("blend", 1.0 - tr)
	RenderingServer.global_shader_parameter_set("glitch", float(lens_fx.get("world_glitch", 0.0)))

	_update_zone()
	_update_osd(dt)

func _update_zone() -> void:
	if G.director == null or G.player == null or not G.director.has_method("zone_at"):
		return
	var z: String = zone_lock if zone_lock != "" else G.director.zone_at(G.player.global_position)
	if z != zone:
		zone = z
		G.director.on_zone(z)

func _update_osd(dt: float) -> void:
	if osd_run and not get_tree().paused:
		osd_time += dt
	var t := int(osd_time)
	var ts := "%02d:%02d:%02d" % [t / 3600 % 24, t / 60 % 60, t % 60]
	match osd_mode:
		"off":
			osd.text = ""
			osd2.text = ""
		"cam":
			osd.text = "%s\nB-02  %06d" % [ts, G.osd_base + G.loop_no]
			osd2.text = ""
		_:
			osd.text = "%s\nB-02  %06d" % [ts, G.osd_base + G.loop_no]
			osd2.text = osd_mode
	var gl: float = float(lens_fx.get("glitch", 0.0))
	if gl > 0.3 and G.rng.randf() < gl * 0.2:
		osd.text = "%02d:%02d:%02d\nA-01  %06d" % [G.rng.randi() % 99, G.rng.randi() % 99, G.rng.randi() % 99, G.rng.randi() % 999999]

func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.get_width() > 1280:
		img.resize(1280, int(1280.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	img.save_png(path)

func shot_low(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := post_vp.get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_png(path)
