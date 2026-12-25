extends RefCounted
## Jax standing on three steep places of CC_WORLD, seen from the side
func run(L) -> void:
	L.get_window().size = Vector2i(640, 480)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var got := 0
	for k in 4000:
		if got == 3: break
		var q := Vector2(rng.randf_range(-120, 120), rng.randf_range(-120, 120))
		var g := Vector2(Terrain.height_at(q.x + 0.5, q.y) - Terrain.height_at(q.x - 0.5, q.y), Terrain.height_at(q.x, q.y + 0.5) - Terrain.height_at(q.x, q.y - 0.5))
		if g.length() < 0.42 or g.length() > 0.62 or Terrain.height_at(q.x, q.y) < Terrain.water_level + 1.0: continue
		var h := Terrain.height_at(q.x, q.y)
		var side := Vector3(-g.y, 0, g.x).normalized()
		w.player.global_position = Vector3(q.x, h + 0.3, q.y)
		w.player._facing = atan2(side.x, side.z) + (0.0 if got < 2 else PI * 0.5)
		await L.wait(0.8)
		var p: Vector3 = w.player.global_position
		if absf(p.x - q.x) > 0.5 or absf(p.y - h) > 0.4: continue
		var from := p + (side if got < 2 else Vector3(g.x, 0, g.y).normalized().cross(Vector3.UP)) * 3.2 + Vector3.UP * 0.9
		from.y = maxf(from.y, Terrain.height_at(from.x, from.z) + 0.5)
		await L.cam("hill_%d" % got, from, p + Vector3.UP * 0.7, 42.0)
		got += 1
