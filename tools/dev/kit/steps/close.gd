extends RefCounted
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 360)
	var w = await L.level("jungle", {"wait": 5.0, "hud": false, "flags": ["jungle_intro", "intro_done"]})
	await L.skip()
	var p = w.player
	# back to a wall of a house: find one
	var sp = w.get_world_3d().direct_space_state
	var n := 0
	for a in 16:
		var d := Vector3(sin(a * TAU / 16.0), 0, cos(a * TAU / 16.0))
		var from := Vector3(-14, 5.2, -6)
		var h = sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 14.0, 1))
		if h.is_empty() or absf(h["normal"].y) > 0.1 or n >= 3: continue
		for gap in [0.7, 1.8]:
			if n >= 3: break
			var at: Vector3 = h["position"] + h["normal"] * gap; at.y = Terrain.height_at(at.x, at.z) + 0.1
			p.respawn(at, atan2(h["normal"].x, h["normal"].z)); p.global_position = at
			p.yaw = atan2(-h["normal"].x, -h["normal"].z); p.pitch = -0.1
			await L.wait(1.0)
			print("CLOSE gap %.1f camera %.2f from his head, aside %s" % [gap, p.camera.global_position.distance_to(p.global_position + Vector3.UP * 1.6), p._aside])
			for j in 2:
				L.get_viewport().disable_3d = false
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/c_%d.png" % [OS.get_environment("CC_SHOTS"), n])
			L.get_viewport().disable_3d = true
			n += 1
