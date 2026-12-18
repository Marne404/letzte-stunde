class_name Door
extends Node3D
# Tuer am Scharnier. Ursprung = Scharnierkante unten; Blatt zeigt nach +X (lokal).

var leaf: Node3D
var body: StaticBody3D
var width := 0.95
var height := 2.05
var open_angle := 100.0
var is_open := false
var locked := false
var snd_open := "door_open"
var snd_close := "door_close"
var snd_locked := "door_rattle"
var on_use: Callable
var label_open := "[E]  Öffnen"
var label_locked := ""
var tw: Tween

static func make(parent: Node3D, pos: Vector3, yaw_deg: float, tex_front: String, tex_back := "", w := 0.95, h := 2.05, layers := 3, thick := 0.05) -> Door:
	var d := Door.new()
	parent.add_child(d)
	d.position = pos
	d.rotation_degrees.y = yaw_deg
	d.width = w
	d.height = h
	d.leaf = Node3D.new()
	d.add_child(d.leaf)
	if tex_back == "":
		tex_back = tex_front
	var b := Build.object(d.leaf, "leaf", layers)
	var t := thick * 0.5
	# Vorderseite (+Z) und Rueckseite (-Z) mit ganzer Tuertextur, Kanten dunkel
	b.quad(Vector3(0, 0, t), Vector3(w, 0, t), Vector3(w, h, t), Vector3(0, h, t), "t:" + tex_front, Rect2(0, 0, 1, 1))
	b.quad(Vector3(w, 0, -t), Vector3(0, 0, -t), Vector3(0, h, -t), Vector3(w, h, -t), "t:" + tex_back, Rect2(0, 0, 1, 1))
	b.quad(Vector3(w, 0, t), Vector3(w, 0, -t), Vector3(w, h, -t), Vector3(w, h, t), "wood_dark")
	b.quad(Vector3(0, 0, -t), Vector3(0, 0, t), Vector3(0, h, t), Vector3(0, h, -t), "wood_dark")
	b.quad(Vector3(0, h, t), Vector3(w, h, t), Vector3(w, h, -t), Vector3(0, h, -t), "wood_dark")
	b.commit()
	d.body = StaticBody3D.new()
	d.body.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, h, max(thick, 0.12))
	cs.shape = sh
	cs.position = Vector3(w * 0.5, h * 0.5, 0)
	d.body.add_child(cs)
	d.leaf.add_child(d.body)
	d.body.set_meta("use", {"label": d._label, "fn": d._use, "id": "door"})
	return d

func _label() -> String:
	if is_open:
		return ""
	if locked:
		return label_locked
	return label_open

func _use() -> void:
	if on_use.is_valid():
		on_use.call()
		return
	if locked:
		rattle()
		return
	if not is_open:
		open()

func rattle() -> void:
	Sfx.at(snd_locked, global_position + Vector3(0, 1, 0), -4.0, G.rng.randf_range(0.95, 1.05), 4.0)
	var t := create_tween()
	t.tween_property(leaf, "rotation_degrees:y", 1.6, 0.05)
	t.tween_property(leaf, "rotation_degrees:y", -1.0, 0.06)
	t.tween_property(leaf, "rotation_degrees:y", 0.0, 0.08)

func open(time := 0.9, angle := -1000.0, sound := true) -> void:
	if angle < -999.0:
		angle = open_angle
	is_open = true
	body.collision_layer = 0
	if sound:
		Sfx.at(snd_open, global_position + Vector3(0, 1, 0), -5.0, G.rng.randf_range(0.95, 1.05), 4.0)
	if tw:
		tw.kill()
	tw = create_tween()
	tw.tween_property(leaf, "rotation_degrees:y", angle, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func close(time := 0.6, sound := true, slam := false) -> void:
	is_open = false
	if tw:
		tw.kill()
	tw = create_tween()
	tw.tween_property(leaf, "rotation_degrees:y", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		body.collision_layer = 1
		if sound:
			Sfx.at("door_slam" if slam else snd_close, global_position + Vector3(0, 1, 0), 0.0 if slam else -5.0, 1.0, 5.0))

func set_closed_now() -> void:
	if tw:
		tw.kill()
	is_open = false
	leaf.rotation_degrees.y = 0.0
	body.collision_layer = 1

func shake(strength := 2.0) -> void:
	var t := create_tween()
	t.tween_property(leaf, "rotation_degrees:y", strength, 0.03)
	t.tween_property(leaf, "rotation_degrees:y", -strength * 0.4, 0.05)
	t.tween_property(leaf, "rotation_degrees:y", 0.0, 0.08)
