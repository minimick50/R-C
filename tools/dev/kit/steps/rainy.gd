extends RefCounted
## The rain on Vesper: from behind Jax, close to the ground, and from under the eaves of a house
func run(L) -> void:
	L.get_window().size = Vector2i(1000, 620)
	var w = await L.level("vesper", {"wait": 1.2, "hud": false, "flags": ["vesper_intro", "intro_done"]})
	await L.skip()
	var p: Vector3 = w.player.global_position
	await L.play("rain_a", p, 20.0, -8.0, 0.6)
	p = w.player.global_position
	await L.cam("rain_b", p + Vector3(2.6, 0.9, 2.6), p + Vector3(0, 0.3, 0), 55.0)
	var r = w.get("rain")
	# the nearest square metre with a roof well above the ground
	var best := Vector3.INF
	if r is Rain:
		for i in 1600:
			var c: Vector2 = r._whose[i]
			var g := Terrain.height_at(c.x, c.y)
			if r._tops[i] > g + 2.6 and Vector2(c.x - p.x, c.y - p.z).length() < best.length():
				best = Vector3(c.x - p.x, 0, c.y - p.z)
		var at := p + best
		var h := Terrain.height_at(at.x, at.z)
		await L.cam("rain_c", Vector3(at.x, h + 1.6, at.z), Vector3(p.x, h + 1.0, p.z), 65.0)
