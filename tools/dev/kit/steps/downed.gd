extends RefCounted
## Jax beaten and getting up again, from the side and as the player sees it
func run(L) -> void:
	L.get_window().size = Vector2i(960, 540)
	var w = await L.level("jungle", {"wait": 3.0, "hud": false, "flags": ["jungle_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var p = w.player
	await L.wait(1.5)
	L.get_viewport().disable_3d = true
	var t := 0.0
	var side: Vector3 = p.global_position + Basis(Vector3.UP, p.model.rotation.y) * Vector3(-2.6, 1.5, -1.9)
	var at: Vector3 = p.global_position + Basis(Vector3.UP, p.model.rotation.y) * Vector3(0, 0.45, -0.4)
	p.dead = true
	p.go_down()
	w.pip.worry()
	var n := 0
	for stop in [0.25, 1.5]:
		while t < stop:
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		L.get_viewport().disable_3d = false
		var im = await L.cam("", side, at, 50.0, false)
		im.save_png("%s/d_%d.png" % [OS.get_environment("CC_SHOTS"), n])
		n += 1
		if stop == 1.5:
			p.camera.current = true
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/d_%d.png" % [OS.get_environment("CC_SHOTS"), n])
			n += 1
		L.get_viewport().disable_3d = true
	p.dead = false
	p.model.pose = ""
	t = 0.0
	for stop in [0.3, 0.55, 0.75]:
		while t < stop:
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		L.get_viewport().disable_3d = false
		var im = await L.cam("", side, at, 50.0, false)
		im.save_png("%s/d_%d.png" % [OS.get_environment("CC_SHOTS"), n])
		n += 1
		L.get_viewport().disable_3d = true
