extends RefCounted
# from Jax's height: CC_SPOTS "world:x,z,towards x,towards z,distance;..."
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(560, 360)
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 4.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			f._veil(false); f.set_process(false)
		w.player.set_physics_process(false)
		var cam := Camera3D.new(); w.add_child(cam); cam.fov = 60; cam.far = 2000
		var k := 0
		for t in part.get_slice(":", 1).split(";"):
			var q := t.split_floats(",")
			var at := Vector2(q[0], q[1])
			var way := Vector2(q[2], q[3]).normalized()
			var c := at + way * q[4]
			var m := at + way * (q[4] - 6.0) + Vector2(way.y, -way.x) * 2.5
			w.player.global_position = Vector3(m.x, Terrain.height_at(m.x, m.y) + 0.05, m.y)
			await L.wait(0.5)
			cam.global_position = Vector3(c.x, Terrain.height_at(c.x, c.y) + 2.4, c.y)
			cam.look_at(Vector3(at.x, cam.global_position.y + 0.6, at.y))
			for i in 2:
				cam.current = true
				L.get_viewport().disable_3d = false
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/f_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, k])
			L.get_viewport().disable_3d = true
			k += 1
