extends RefCounted
## Jax running through the shallows of CC_WORLD, standing in them, and just after jumping in
func run(L) -> void:
	L.get_window().size = Vector2i(900, 520)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var p = w.player
	var spot := Vector2.INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 30000:
		var q := Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 150))
		var ok := true
		for d in [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
			var h := Terrain.water_level - Terrain.height_at(q.x + d.x, q.y + d.y)
			ok = ok and h > 0.12 and h < 0.7
		if ok:
			spot = q
			break
	print("WADE at ", spot, " level ", Terrain.water_level)
	if spot == Vector2.INF: return
	p.global_position = Vector3(spot.x - 2.0, Terrain.water_level + 0.3, spot.y)
	await L.wait(0.4)
	var from := Vector3(spot.x + 0.5, Terrain.water_level + 1.9, spot.y + 5.0)
	for k in 14:
		p.velocity = Vector3(5.5, p.velocity.y, 0)
		p._facing = PI * 0.5
		p.model.speed = 5.5
		await L.get_tree().process_frame
	await L.cam("wade_a", from, Vector3(p.global_position.x, Terrain.water_level + 0.6, spot.y), 50.0)
	if OS.get_environment("CC_ALL") != "": await L.wait(1.6)
	if OS.get_environment("CC_ALL") != "": await L.cam("wade_b", from, Vector3(p.global_position.x, Terrain.water_level + 0.6, spot.y), 50.0)
	p.global_position = Vector3(spot.x, Terrain.water_level + 4.5, spot.y)
	for k in 40:
		await L.get_tree().process_frame
		if p.global_position.y < Terrain.water_level - 0.05: break
	for k in 3: await L.get_tree().process_frame
	await L.cam("wade_c", from, Vector3(p.global_position.x, Terrain.water_level + 0.6, spot.y), 50.0)
