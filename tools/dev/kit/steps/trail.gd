extends RefCounted
# the first walk of the game: from the ship to Mossgate along the path, a picture every dozen metres, with the robots that stand about
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 360)
	var w = await L.level("jungle", {"wait": 3.0, "hud": false, "flags": ["intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var p = w.player
	var spots := []
	for i in 12:
		var z := 128.0 - i * 11.0
		var best := Vector2(0, z)
		for x in range(-60, 61, 2):
			if Terrain.path_distance(Vector2(x, z)) < Terrain.path_distance(best) - 0.01 or absf(Terrain.path_distance(Vector2(x, z)) - Terrain.path_distance(best)) < 0.5 and absf(x) < absf(best.x):
				best = Vector2(x, z)
		spots.append(best)
	print("TRAIL ", spots)
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if e.global_position.z > -20.0 and e.global_position.z < 140.0 and absf(e.global_position.x) < 70.0:
			print("TRAIL foe ", e.get("kind"), " at ", e.global_position.round())
		e.set_physics_process(false)
	for i in spots.size():
		var at: Vector2 = spots[i]
		var to: Vector2 = spots[mini(i + 1, spots.size() - 1)] if i < spots.size() - 1 else at + Vector2(0, -8)
		var d := (to - at).normalized()
		p.respawn(Vector3(at.x, Terrain.height_at(at.x, at.y) + 0.2, at.y), atan2(d.x, d.y))
		p.yaw = atan2(-d.x, -d.y)
		p.pitch = -0.1
		await L.wait(1.0)
		if w.dialogue.active:
			w.dialogue._lines = []
			w.dialogue._end()
		L.get_viewport().disable_3d = false
		for k in 2:
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/t_%02d.png" % [OS.get_environment("CC_SHOTS"), i])
		L.get_viewport().disable_3d = true
