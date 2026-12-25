extends RefCounted
# two looks at each place: CC_SPOTS "world:x,y,z;x,y,z|world:..."  CC_FAR distance
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(420, 320)
	var far := float(OS.get_environment("CC_FAR")) if OS.has_environment("CC_FAR") else 6.0
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 4.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			f._veil(false); f.set_process(false)
		w.player.set_physics_process(false)
		var cam := Camera3D.new(); w.add_child(cam); cam.fov = 55
		var k := 0
		for s in part.get_slice(":", 1).split(";"):
			var q := s.split(",")
			var p := Vector3(float(q[0]), float(q[1]), float(q[2]))
			w.player.global_position = p + Vector3(0, 40, 0)
			await L.wait(0.5)
			for v in 2:
				var a := 0.8 + v * PI * 0.9
				cam.global_position = p + Vector3(cos(a) * far, far * 0.55, sin(a) * far); cam.look_at(p)
				for i in 2:
					cam.current = true
					L.get_viewport().disable_3d = false
					await L.get_tree().process_frame
					await RenderingServer.frame_post_draw
				L.get_viewport().get_texture().get_image().save_png("%s/s_%s_%02d_%d.png" % [OS.get_environment("CC_SHOTS"), id, k, v])
				L.get_viewport().disable_3d = true
			k += 1
