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
			"press":
				Input.action_press(c[1])
			"release":
				Input.action_release(c[1])
			"tap":
				Input.action_press(c[1])
				await get_tree().create_timer(0.12, true, false, true).timeout
				Input.action_release(c[1])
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
			"quit":
				get_tree().quit()
