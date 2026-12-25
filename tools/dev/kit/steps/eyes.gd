extends RefCounted
# what a player sees: CC_WORLD, twelve places spread over the level, the real camera behind him, looking along the way he would be going
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 360)
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 5.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for e in L.get_tree().get_nodes_in_group("enemy"): e.set_physics_process(false)
		var p = w.player
		var from: int = int(OS.get_environment("CC_FROM")) if OS.has_environment("CC_FROM") else 0
		var pts := []
		for k in w.markers:
			var m = w.markers[k]
			if not is_instance_valid(m) or not m is Node3D: continue
			var q: Vector3 = m.global_position
			var hit = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.5, q - Vector3.UP * 12.0, 1))
			if hit.is_empty() or hit["normal"].y < 0.8 or Terrain.water_level > hit["position"].y: continue
			if pts.all(func(o): return o[0].distance_to(hit["position"]) > 30.0): pts.append([hit["position"], str(k)])
		for path in Contracts.roads(Game.location):
			for i in path.size() - 1:
				for t in [0.25, 0.75]:
					var a: Vector2 = path[i].lerp(path[i + 1], t)
					var q := Vector3(a.x, Terrain.height_at(a.x, a.y), a.y)
					if pts.all(func(o): return o[0].distance_to(q) > 42.0) and Terrain.water_level < q.y: pts.append([q, "road"])
		print("EYES %s %d places" % [id, pts.size()])
		var n := 0
		for i in range(from, pts.size()):
			if n >= int(OS.get_environment("CC_N")): break
			var at: Vector3 = pts[i][0]
			var best := 0.0; var far := -1.0
			for k in 16:
				var d := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
				var h = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.UP * 2.0 + d * 60.0, 1))
				var s: float = (60.0 if h.is_empty() else at.distance_to(h["position"]))
				# towards the middle of things rather than out to sea
				s += 14.0 * d.dot((Vector3.ZERO - at).normalized())
				if s > far: far = s; best = k * TAU / 16.0 + PI
			p.respawn(at + Vector3.UP * 0.1, best + PI)
			p.yaw = best; p.pitch = -0.1
			await L.wait(0.7)
			if w.dialogue.active: w.dialogue._lines = []; w.dialogue._end()
			for j in 2:
				L.get_viewport().disable_3d = false
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/e_%s_%02d.png" % [OS.get_environment("CC_SHOTS"), id, i])
			L.get_viewport().disable_3d = true
			print("EYES %s %02d %s %s" % [id, i, pts[i][1], at.round()])
			n += 1
