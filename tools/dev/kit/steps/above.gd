extends RefCounted
# CC_SPOTS "world:x,z,y,away,degrees;..." looking down at a place from the air
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 400)
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 2.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		w.player.set_physics_process(false)
		var cam := Camera3D.new(); w.add_child(cam); cam.fov = 55; cam.far = 2000
		var k := 0
		for t in part.get_slice(":", 1).split(";"):
			var q := t.split_floats(",")
			var at := Vector3(q[0], q[2], q[1])
			var a := deg_to_rad(q[4])
			w.player.global_position = at + Vector3(0, 30, 0)
			cam.global_position = at + Vector3(sin(a) * q[3], q[3] * 0.62, cos(a) * q[3])
			cam.look_at(at)
			await L.wait(0.4)
			for i in 2:
				cam.current = true
				L.get_viewport().disable_3d = false
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/v_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, k])
			L.get_viewport().disable_3d = true
			k += 1
