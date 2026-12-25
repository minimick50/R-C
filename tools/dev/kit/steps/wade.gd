extends RefCounted
## Jax running through the shallows of CC_WORLD (CC_SHEET=1: those of its extra land), and just after jumping in
func run(L) -> void:
	L.get_window().size = Vector2i(900, 520)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var p = w.player
	for f in w.find_children("*", "Frontier", true, false): f._veil(false)
	var sheets: Array = L.get_tree().get_nodes_in_group("water_sheet")
	var sheet: MeshInstance3D = sheets[mini(int(OS.get_environment("CC_SHEET")), sheets.size() - 1)]
	var box := sheet.global_transform * sheet.get_aabb()
	var level := box.position.y
	var spot := Vector2.INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var space = w.get_world_3d().direct_space_state
	for k in 40000:
		var q := Vector2(rng.randf_range(box.position.x + 20, box.end.x - 20), rng.randf_range(box.position.z + 20, box.end.z - 20))
		var ok := true
		for d in [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
			var h := level - Terrain.height_at(q.x + d.x, q.y + d.y)
			ok = ok and h > 0.12 and h < 0.9
		if ok:
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, level + 12.0, q.y), Vector3(q.x, level - 3.0, q.y), 1))
			if not hit.is_empty() and hit["position"].y < level:
				spot = q
				break
	print("WADE at ", spot, " level ", level)
	if spot == Vector2.INF: return
	p.global_position = Vector3(spot.x - 2.0, level + 0.3, spot.y)
	await L.wait(0.4)
	var from := Vector3(spot.x + 0.5, level + 1.9, spot.y + 5.0)
	for k in 14:
		p.velocity = Vector3(5.5, p.velocity.y, 0)
		p._facing = PI * 0.5
		p.model.speed = 5.5
		await L.get_tree().process_frame
	await L.cam("wade_a", from, Vector3(p.global_position.x, level + 0.6, spot.y), 50.0)
	if OS.get_environment("CC_ALL") != "": await L.wait(1.6)
	if OS.get_environment("CC_ALL") != "": await L.cam("wade_b", from, Vector3(p.global_position.x, level + 0.6, spot.y), 50.0)
	p.global_position = Vector3(spot.x, level + 4.5, spot.y)
	for k in 40:
		await L.get_tree().process_frame
		if p.global_position.y < level - 0.05: break
	for k in 3: await L.get_tree().process_frame
	await L.cam("wade_c", from, Vector3(p.global_position.x, level + 0.6, spot.y), 50.0)
