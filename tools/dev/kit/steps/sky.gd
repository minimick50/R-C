extends RefCounted
# the cloud sea of CC_WORLD, from Jax's height at the edge and from above
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(960, 540)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.5, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.far = 3000
	cam.fov = 60
	var n := 0
	for q in OS.get_environment("CC_AT").split(";", false):
		var v := q.split_floats(",")
		cam.global_position = Vector3(v[0], v[1], v[2])
		cam.look_at(Vector3(v[3], v[4], v[5]))
		await L.wait(0.3)
		for i in 2:
			cam.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/s_%d.png" % [OS.get_environment("CC_SHOTS"), n])
		L.get_viewport().disable_3d = true
		n += 1
