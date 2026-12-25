extends RefCounted
## Water as it is seen from the shore: for every sheet of it in CC_WORLD, one picture along the water's edge and one looking down into the shallows
func run(L) -> void:
	L.get_window().size = Vector2i(800, 450)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	for f in w.find_children("*", "Frontier", true, false): f._veil(false)
	var space = w.get_world_3d().direct_space_state
	var n := 0
	for sheet in L.get_tree().get_nodes_in_group("water_sheet"):
		var box: AABB = sheet.global_transform * sheet.get_aabb()
		var level := box.position.y
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var best := []
		for k in 60000:
			var q := Vector2(rng.randf_range(box.position.x + 25, box.end.x - 25), rng.randf_range(box.position.z + 25, box.end.z - 25))
			var h := Terrain.height_at(q.x, q.y) - level
			if h < 0.15 or h > 0.8: continue
			var a := rng.randf() * TAU
			var d := Vector2(sin(a), cos(a))
			var good := 0
			for r in [3.0, 6.0, 9.0, 13.0]:
				good += int(Terrain.height_at(q.x + d.x * r, q.y + d.y * r) < level - 0.25)
			if good < 4: continue
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, level + 25.0, q.y), Vector3(q.x, level - 3.0, q.y), 1))
			if hit.is_empty() or absf(hit["position"].y - level - h) > 0.4: continue
			best = [q, d]
			break
		if best.is_empty():
			print("SHORE ", id, " ", n, " no shore found")
			n += 1
			continue
		var c := Vector3(best[0].x, level, best[0].y)
		var dir := Vector3(best[1].x, 0, best[1].y)
		w.player.global_position = c + dir * 4.5 + dir.cross(Vector3.UP) * 1.6 + Vector3.UP * 0.6
		w.player._facing = atan2(dir.x, dir.z) + 0.8
		await L.wait(0.8)
		await L.cam("sh_%s_%d_a" % [id, n], c - dir * 1.5 + Vector3.UP * 2.6, c + dir * 9.0, 62.0)
		await L.cam("sh_%s_%d_b" % [id, n], c + dir * 0.5 + Vector3.UP * 2.0, c + dir * 4.0, 60.0)
		n += 1
	print("SHORE ", id, " sheets ", n)
