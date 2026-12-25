extends RefCounted
# the same view with the old shadow setting and the new: CC_SPOTS "world:x,z,towards x,towards z,distance|..."
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(560, 350)
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 2.5, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		w.player.set_physics_process(false)
		var cam := Camera3D.new(); w.add_child(cam); cam.fov = 60; cam.far = 2000
		var k := 0
		for t in part.get_slice(":", 1).split(";"):
			var q := t.split_floats(",")
			var way := Vector2(q[2], q[3]).normalized()
			var c := Vector2(q[0], q[1]) + way * q[4]
			w.player.global_position = Vector3(c.x - way.x * 6.0 + way.y * 2.5, Terrain.height_at(c.x - way.x * 6.0 + way.y * 2.5, c.y - way.y * 6.0 - way.x * 2.5) + 0.05, c.y - way.y * 6.0 - way.x * 2.5)
			cam.global_position = Vector3(c.x, Terrain.height_at(c.x, c.y) + 2.6, c.y)
			cam.look_at(Vector3(q[0], cam.global_position.y + 0.3, q[1]))
			await L.wait(0.5)
			for old in [true, false]:
				w.sun.directional_shadow_pancake_size = 20.0 if old else 140.0
				for i in 2:
					cam.current = true
					L.get_viewport().disable_3d = false
					await L.get_tree().process_frame
					await RenderingServer.frame_post_draw
				L.get_viewport().get_texture().get_image().save_png("%s/h_%s_%d_%s.png" % [OS.get_environment("CC_SHOTS"), id, k, "a_old" if old else "b_new"])
			L.get_viewport().disable_3d = true
			k += 1
