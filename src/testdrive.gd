extends Node
# Automatischer Testlauf: --test="tp 0 0 0 90 0;wait 1;shot a;quit"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var script: String = G.args.get("test", "")
	if script == "":
		script = "wait 2;shot shot;quit"
	await get_tree().process_frame
	await get_tree().process_frame
	for raw in script.split(";"):
		var c := raw.strip_edges().split(" ", false)
		if c.is_empty():
			continue
		match c[0]:
			"tp":
				G.player.seated = false
				G.player.eye = Player.EYE
				G.player.eye_target = Player.EYE
				G.player.teleport(Vector3(float(c[1]), float(c[2]), float(c[3])), float(c[4]) if c.size() > 4 else 0.0, float(c[5]) if c.size() > 5 else 0.0)
			"look":
				G.player.yaw = deg_to_rad(float(c[1]))
				G.player.pitch = deg_to_rad(float(c[2]) if c.size() > 2 else 0.0)
				G.player.cam_yaw = G.player.yaw
				G.player.cam_pitch = G.player.pitch
			"wait":
				await get_tree().create_timer(float(c[1]), true, false, true).timeout
			"shot":
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))
				await G.main.shot(ProjectSettings.globalize_path("res://shots/%s.png" % c[1]))
			"lshot":
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))
				await G.main.shot_low(ProjectSettings.globalize_path("res://shots/%s.png" % c[1]))
			"env":
				G.main.zone_lock = c[1]
				G.main.set_env(c[1], 0.0)
			"mouse":
				# echtes Mausereignis durch die ganze Eingabekette: mouse dx dy
				# (rechte Taste gehalten, weil Testlaeufe die Maus nicht fangen)
				var mm := InputEventMouseMotion.new()
				mm.position = Vector2(get_window().size) * 0.5
				mm.global_position = mm.position
				mm.relative = Vector2(float(c[1]), float(c[2]))
				mm.screen_relative = mm.relative
				mm.button_mask = MOUSE_BUTTON_MASK_RIGHT
				Input.parse_input_event(mm)
				await get_tree().process_frame
				await get_tree().process_frame
			"press":
				Input.action_press(c[1])
			"release":
				Input.action_release(c[1])
			"tap":
				Input.action_press(c[1])
				await get_tree().create_timer(0.12, true, false, true).timeout
				Input.action_release(c[1])
			"ctrl":
				G.set_ctrl(c[1])
				G.save_opts()
			"wipe":
				G.ui._wipe()
			"opts":
				print("OPTS ctrl=", G.ctrl, " datei=", FileAccess.file_exists(G.SAVE), " titel=", G.ui.title_open, " pause=", get_tree().paused, " ex=", snapped(G.player.exertion, 0.01), " fear=", snapped(G.player.fear, 0.01), " v=", snapped(G.player.hspeed, 0.01), " yaw=", snapped(rad_to_deg(G.player.yaw), 0.1), " pitch=", snapped(rad_to_deg(G.player.pitch), 0.1))
			"subs":
				# Untertitel mitschreiben: subs <sekunden>
				var t_end := float(c[1])
				var tt := 0.0
				var row := ""
				var last := ""
				while tt < t_end:
					await get_tree().create_timer(0.25, true, false, true).timeout
					tt += 0.25
					var txt: String = G.ui.sub.get_parsed_text()
					if txt != last:
						if last != "":
							print("SUB ", row, "  | ", last.left(46))
						row = ""
						last = txt
					row += str(int(round(G.ui.sub.modulate.a * 9.0)))
				print("SUB ", row, "  | ", last.left(46))
			"real":
				var t0 := Time.get_ticks_msec()
				G.main.set_real(c[1] == "1")
				print("REAL ", c[1], " ", Time.get_ticks_msec() - t0, " ms")
			"key":
				# echter Tastendruck ueber die Eingabekette: key Escape
				for pr in [true, false]:
					var ke := InputEventKey.new()
					ke.keycode = OS.find_keycode_from_string(c[1])
					ke.physical_keycode = ke.keycode
					ke.pressed = pr
					Input.parse_input_event(ke)
					await get_tree().create_timer(0.08, true, false, true).timeout
			"vis":
				G.world.find_child("City", true, false).nodes[c[1]].visible = c[2] == "1"
			"credits":
				G.director.seq += 1
				G.director.phase = "credits"
				G.director.acts.credits(G.director.seq, "LETZTE STUNDE", "Test")
			"acts":
				var aa := []
				for i in range(2, c.size()):
					aa.append(str_to_var(c[i]))
				G.director.acts.callv(c[1], aa)
			"left":
				# alte Netze, die in der realistischen Fassung noch zu sehen sind
				for m in G.world.find_children("*", "MeshInstance3D", true, false):
					if m.has_meta("real") or m.layers == Real.LAYER or not m.is_visible_in_tree() or m.layers == 0:
						continue
					var lm: Material = m.get_active_material(0) if m.mesh and m.mesh.get_surface_count() > 0 else null
					print("LEFT ", str(G.world.get_path_to(m)).left(70), " @", m.global_position.snapped(Vector3.ONE * 0.1), " ", lm.shader.resource_path.get_file() if lm is ShaderMaterial else "-", " ", lm.resource_name if lm else "")
			"who":
				# sichtbare Netze, deren Kasten den Punkt enthaelt: who x y z
				var wp := Vector3(float(c[1]), float(c[2]), float(c[3]))
				for m in G.main.find_children("*", "MeshInstance3D", true, false):
					var mi: MeshInstance3D = m
					if mi.is_visible_in_tree() and (mi.global_transform * mi.get_aabb()).grow(0.1).has_point(wp):
						var am := mi.get_active_material(0)
						print("WHO ", mi.get_path(), " mat=", am.resource_name if am else "-", " ", am.shader.resource_path.get_file() if am is ShaderMaterial else "", " layers=", mi.layers, " box=", (mi.global_transform * mi.get_aabb()).position.snapped(Vector3.ONE * 0.1), (mi.global_transform * mi.get_aabb()).size.snapped(Vector3.ONE * 0.1))
			"setmat":
				# Materialwert der neuen Welt aendern: setmat <Name|lit|Zone> <Parameter> <Ausdruck>
				var ex := Expression.new()
				ex.parse(c[3])
				var sm: ShaderMaterial = Real._mat.get(c[1])
				print("MAT ", c[1], " ", sm.shader.resource_path.get_file() if sm else "fehlt", " vorher=", sm.get_shader_parameter(c[2]) if sm else null)
				if sm:
					sm.set_shader_parameter(c[2], ex.execute())
			"free":
				G.player.can_move = true
			"call":
				var a := []
				for i in range(2, c.size()):
					a.append(c[i])
				G.director.callv(c[1], a)
			"fx":
				G.main.fx(c[1], float(c[2]))
			"speed":
				Engine.time_scale = float(c[1])
			"print":
				print("TEST ", " ".join(c.slice(1)), " pos=", G.player.global_position, " zone=", G.main.zone, " loop=", G.loop_no, " phase=", G.director.get("phase"), " exp=", snapped(G.main.exposure, 0.01), " fps=", Engine.get_frames_per_second(), " t=", snapped(G.director.loop_t, 0.1), " obj=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " prim=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " dc=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			"standup":
				# drueckt E, bis der Spieler laufen kann
				var tw := 0.0
				while tw < 70.0 and not (G.player.can_move and not G.player.seated and G.director.phase == "walk"):
					Input.action_press("use")
					await get_tree().create_timer(0.1, true, false, true).timeout
					Input.action_release("use")
					await get_tree().create_timer(0.7, true, false, true).timeout
					tw += 0.8
				print("STANDUP ", tw)
			"goto":
				# laeuft wie ein Spieler zu einem Punkt: goto x z [sprint]
				var tgt := Vector3(float(c[1]), 0, float(c[2]))
				var t := 0.0
				Input.action_press("fwd")
				if c.size() > 3:
					Input.action_press("sprint")
				while t < 40.0:
					var pp: Vector3 = G.player.global_position
					var dd := Vector2(tgt.x - pp.x, tgt.z - pp.z)
					if dd.length() < 0.3:
						break
					G.player.yaw = atan2(-dd.x, -dd.y)
					await get_tree().process_frame
					t += get_process_delta_time()
				Input.action_release("fwd")
				Input.action_release("sprint")
				var st: Vector3 = G.director.stalker.global_position
				print("GOTO ", c[1], " ", c[2], " t=", snapped(t, 0.01), " stalker_dist=", snapped(st.distance_to(G.player.global_position), 0.1), " stamina=", snapped(G.player.stamina, 0.01))
			"face":
				# schaut auf einen Punkt: face x y z
				var cp: Vector3 = G.player.cam.global_position
				var fd := Vector3(float(c[1]), float(c[2]), float(c[3])) - cp
				G.player.yaw = atan2(-fd.x, -fd.z)
				G.player.pitch = atan2(fd.y, Vector2(fd.x, fd.z).length())
			"put":
				# stellt eine Figur auf: put <id> x y z drehung animation
				G.director.place(c[1], Vector3(float(c[2]), float(c[3]), float(c[4])), float(c[5]), c[6])
			"npc":
				# schaut eine Figur an und nennt ihre Lage: npc <id>
				var nn: Node3D = G.director.npcs[c[1]]
				var np: Vector3 = nn.global_position + Vector3(0, 1.0, 0)
				var cp2: Vector3 = G.player.cam.global_position
				var fd2 := np - cp2
				G.player.yaw = atan2(-fd2.x, -fd2.z)
				G.player.pitch = atan2(fd2.y, Vector2(fd2.x, fd2.z).length())
				print("NPC ", c[1], " pos=", nn.global_position, " vis=", nn.visible, " dist=", snapped(fd2.length(), 0.1))
			"quit":
				get_tree().quit()
