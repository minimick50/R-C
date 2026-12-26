extends RefCounted
func run(L) -> void:
	L.get_window().size = Vector2i(1280, 720)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.get_viewport().disable_3d = true
	await L.wait(0.5)
	Game.quests["signed_for"] = {"stage": 0, "done": false, "counter": 0}
	Game.complete_quest(OS.get_environment("CC_QUEST") if OS.has_environment("CC_QUEST") else "signed_for")
	var t := 0.0
	var i := 0
	for stop in [0.25, 0.68, 0.78, 2.0]:
		while t < stop:
			await L.get_tree().process_frame
			t += minf(L.get_process_delta_time(), 0.05)
		L.get_viewport().disable_3d = false
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/v_%d.png" % [OS.get_environment("CC_SHOTS"), i])
		L.get_viewport().disable_3d = true
		t += 0.05
		i += 1
