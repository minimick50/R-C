extends RefCounted
## The new quarter of a town (CC_WORLD) as a player sees it: coming in, from the middle to either side, and from the far end back
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 4.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var q = Quarter.here
		if q == null:
			print("QUARTER ", id, " none")
			continue
		for e in L.get_tree().get_nodes_in_group("enemy"): e.set_physics_process(false)
		var p = w.player
		var views := [[Vector3(0, 0, 27), Vector3(0, 0, 0)], [Vector3(3, 0, 3), Vector3(-14, 0, -8)], [Vector3(-3, 0, 3), Vector3(14, 0, -8)], [Vector3(2, 0, -13), Vector3(0, 0, 20)],
			[Vector3(-12, 0, 6), Vector3(14, 0, 8)], [Vector3(12, 0, 10), Vector3(-14, 0, 12)]]
		for i in views.size():
			var a: Vector3 = q.to_global(views[i][0])
			var b: Vector3 = q.to_global(views[i][1])
			a.y = Terrain.height_at(a.x, a.z) + 0.3
			var to := b - a
			p.respawn(a, 0.0)
			p.yaw = atan2(to.x, to.z) + PI
			p._facing = atan2(to.x, to.z)
			p.pitch = -0.1
			await L.wait(1.2)
			if w.dialogue.active: await L.skip()
			L.hide_ui(true)
			p.yaw = atan2(to.x, to.z) + PI
			await L.wait(0.3)
			L.get_viewport().disable_3d = false
			for k in 2:
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/q_%s_%02d.png" % [OS.get_environment("CC_SHOTS"), id, i])
			L.get_viewport().disable_3d = true
