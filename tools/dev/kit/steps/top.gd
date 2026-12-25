extends RefCounted
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(900, 560)
	var w = await L.level("jubilee", {"wait": 6.0, "hud": false, "flags": ["jubilee_intro", "intro_done"]})
	await L.skip()
	w.player.set_physics_process(false)
	var c: Vector3 = w._vp(Fairground.BIGTOP)
	var cr = w.find_children("*", "Crowd", true, false)
	var t := 0
	for p in (cr[0]._pairs if cr else []): t += p[0].multimesh.mesh.surface_get_array_index_len(0) / 3 * p[0].multimesh.instance_count
	print("TOP crowds ", cr.size(), " people ", cr[0].spots.size(), " triangles ", t)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 70
	w.player.global_position = c + Vector3(4, 0.1, 4)
	var e := Fairground.entry_dir()
	var out := Vector3(e.x, 0, e.y)
	for v in 4:
		await L.wait(0.8)
		cam.global_position = [c + out * 14.0 + Vector3(0, 2.4, 0), c + out.cross(Vector3.UP) * 10.0 + Vector3(0, 2.4, 0), c - out.rotated(Vector3.UP, 0.8) * 50.0 + Vector3(0, 5, 0), c + out * 4.0 + Vector3(0, 2.4, 0)][v]
		cam.look_at([c - out * 20.0 + Vector3(0, 7, 0), c - out.cross(Vector3.UP) * 20 + Vector3(0, 8, 0), c + Vector3(0, 7, 0), c + out.cross(Vector3.UP) * 24 + out * 24 + Vector3(0, 9, 0)][v])
		for i in 2:
			cam.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/t_%d.png" % [OS.get_environment("CC_SHOTS"), v])
		L.get_viewport().disable_3d = true
