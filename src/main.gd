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

	var lr := ColorRect.new()
	lr.size = Vector2(low)
	lens = ShaderMaterial.new()
	lens.shader = load("res://shaders/lens.gdshader")
	lens.set_shader_parameter("src", accum_vp.get_texture())
	lens.set_shader_parameter("res", Vector2(low))
	lens.set_shader_parameter("cloth", Mats.tex("cloth"))
	lr.material = lens
	post_vp.add_child(lr)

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
	post_vp.add_child(osd)
	osd2 = Label.new()
	osd2.add_theme_font_override("font", f)
	osd2.add_theme_font_size_override("font_size", 8)
	osd2.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	osd2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	osd2.position = Vector2(40, low.y - 36)
	osd2.size = Vector2(200, 12)
	post_vp.add_child(osd2)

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
	_env_tgt = ENVS[name].duplicate()
	if time <= 0.0 or _env_cur.is_empty():
		_env_cur = _env_tgt.duplicate()
		_apply_env()
	_env_rate = 3.0 / max(0.05, time)

func env_override(key: String, v) -> void:
	_env_tgt[key] = v

func _apply_env() -> void:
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
			else:
				_env_cur[key] = lerp(float(a), float(b), k)
		_apply_env()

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
