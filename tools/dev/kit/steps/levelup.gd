extends RefCounted
func run(L) -> void:
	L.get_window().size = Vector2i(960, 540)
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var p = w.player
	L.get_viewport().disable_3d = true
	Game.level_up.emit(5)
	var t := 0.0
	var i := 0
	for stop in [0.2, 0.6, 1.0]:
		while t < stop:
			await L.get_tree().process_frame
			t += 1.0 / 60.0
		L.get_viewport().disable_3d = false
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/u_%d.png" % [OS.get_environment("CC_SHOTS"), i])
		L.get_viewport().disable_3d = true
		i += 1
