extends RefCounted
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 400)
	var w = await L.level("embrys", {"wait": 2.0, "hud": false, "flags": ["embrys_intro", "intro_done"]})
	await L.skip()
	w.player.set_physics_process(false)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 60; cam.far = 2000
	var at := Vector3(-30, 9, -150)
	w.player.global_position = at + Vector3(0, 0.2, 12)
	cam.global_position = at + Vector3(4, 7, 26); cam.look_at(at)
	await L.wait(1.5)
	var s: DirectionalLight3D = w.sun
	print("SUN ", s.rotation_degrees, " max ", s.directional_shadow_max_distance, " splits ", s.directional_shadow_split_1, " ", s.directional_shadow_split_2, " ", s.directional_shadow_split_3, " pancake ", s.directional_shadow_pancake_size, " mode ", s.directional_shadow_mode)
	var n := 0
	for v in [[20.0, 110.0, 0.0], [120.0, 110.0, 0.0], [0.0, 110.0, 0.0], [20.0, 300.0, 0.0]]:
		s.directional_shadow_pancake_size = v[0]; s.directional_shadow_max_distance = v[1]
		await L.wait(0.2)
		for i in 3:
			cam.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/s_%d.png" % [OS.get_environment("CC_SHOTS"), n]); n += 1
