extends RefCounted
## The extra land of every CC_WORLD as a player sees it: from behind Jax with the real camera, at its people, its things to do and the ends of its roads (CC_N places, 8)
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 360)
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 4.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var f = Frontier.here
		if f == null:
			print("LANDS ", id, " none")
			continue
		for e in L.get_tree().get_nodes_in_group("enemy"): e.set_physics_process(false)
		var pts := []
		for z in f.p.d.get("zones", []) if "d" in f.p else []: pts.append(z[0])
		if pts.is_empty():
			var c: Dictionary = (f.get_script() as Script).get_script_constant_map().get("PLAN", {})
			for z in c.get("zones", []): pts.append(z[0])
			for r in c.get("roads", []): pts.append(r[r.size() / 2])
		var p = w.player
		var n := int(OS.get_environment("CC_N")) if OS.get_environment("CC_N") else 8
		print("LANDS ", id, " ", pts.size(), " places")
		for i in mini(n, pts.size()):
			var q: Vector2 = pts[i]
			var at: Vector3 = f.at(q.x, q.y, 0.6)
			# Coming up to it from the middle of the land, or looking back across from the middle
			var from: Vector3 = f.at(q.x * 0.82, q.y * 0.82, 0.6) if q.length() > 30.0 else f.at(q.x + 12.0, q.y + 12.0, 0.6)
			p.respawn(from, 0.0)
			var to := at - from
			p.yaw = atan2(to.x, to.z) + PI
			p._facing = atan2(to.x, to.z)
			p.pitch = -0.12
			await L.wait(1.4)
			if w.dialogue.active: await L.skip()
			L.hide_ui(true)
			p.yaw = atan2(to.x, to.z) + PI
			await L.wait(0.4)
			L.get_viewport().disable_3d = false
			for k in 2:
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/f_%s_%02d.png" % [OS.get_environment("CC_SHOTS"), id, i])
			L.get_viewport().disable_3d = true
