extends RefCounted
# where the ground of CC_WORLD goes under water, lava or cloud, or over the edge of a chasm: six places far from one another, from as near as Jax comes
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 360)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.5, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var level: float = Terrain.water_level
	var found := []
	for iz in range(-170, 171, 4):
		for ix in range(-170, 171, 4):
			var h := Terrain.height_at(ix, iz)
			for d in [Vector2(4, 0), Vector2(0, 4), Vector2(-4, 0), Vector2(0, -4)]:
				var h2 := Terrain.height_at(ix + d.x, iz + d.y)
				if level > -50.0 and h > level + 0.2 and h < level + 5.0 and h2 < level - 0.1 or h - h2 > 7.0 and h < 30.0:
					found.append([Vector3(ix, h, iz), d.normalized()])
					break
	print("SHORE ", id, " level ", level, " places ", found.size())
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 62
	var used := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var tries := 0
	while used.size() < 6 and tries < 4000 and not found.is_empty():
		tries += 1
		var f: Array = found[rng.randi() % found.size()]
		var at: Vector3 = f[0]
		if used.any(func(u): return u.distance_to(at) < 55.0):
			continue
		used.append(at)
		var d := Vector3(f[1].x, 0, f[1].y)
		var side := d.cross(Vector3.UP)
		w.player.respawn(at + Vector3.UP * 0.3 - d * 5.0, 0.0)
		w.player.visible = false
		await L.wait(1.3)
		if w.dialogue.active:
			w.dialogue._lines = []
			w.dialogue._end()
		var from := at - d * 5.0 + side * 5.0
		cam.global_position = Vector3(from.x, maxf(Terrain.height_at(from.x, from.z), at.y) + 3.0, from.z)
		cam.look_at(at + d * 3.0 - Vector3.UP * 1.0)
		for i in 2:
			cam.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/s_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, used.size()])
		L.get_viewport().disable_3d = true
	print("SHORE spots ", used.map(func(u): return u.round()))
