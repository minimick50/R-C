extends RefCounted
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(900, 560)
	var w = await L.level("halcyon", {"wait": 6.0, "hud": false, "flags": ["halcyon_intro", "intro_done"]})
	await L.skip()
	w.player.set_physics_process(false)
	var c: Vector3 = w.arena["centre"]
	print("STANDS centre ", c)
	var cr = w.find_children("*", "Crowd", true, false)
	print("STANDS crowds ", cr.size(), " looks ", cr[0]._pairs.size() if cr else 0, " ", cr[0].spots.size() if cr else 0)
	var t := 0
	for p in (cr[0]._pairs if cr else []): t += p[0].multimesh.mesh.surface_get_array_index_len(0) / 3 * p[0].multimesh.instance_count
	print("STANDS triangles ", t)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 60
	var mid := Vector3.ZERO
	for s in cr[0].spots: mid += s.origin
	mid /= cr[0].spots.size()
	w.player.global_position = c + Vector3(0, 0.1, 0)
	for v in 3:
		await L.wait(0.8)
		cam.global_position = [c + Vector3(0, 2.2, 0), c + (mid - c) * 0.55 + Vector3(0, 1.8, 0), c - (mid - c) * 0.6 + Vector3(0, 5, 0)][v]
		cam.look_at(mid + Vector3.UP * 0.8)
		for i in 2:
			cam.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/a_%d.png" % [OS.get_environment("CC_SHOTS"), v])
		L.get_viewport().disable_3d = true
