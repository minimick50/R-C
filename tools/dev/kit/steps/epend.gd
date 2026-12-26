extends RefCounted
func run(L) -> void:
	L.get_window().size = Vector2i(1280, 720)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.get_viewport().disable_3d = true
	Game.play_time = 47000.0
	Game.enemies_defeated = 1312
	if id == "haven":
		w._credits = CanvasLayer.new()
		w._credits.layer = 50
		w.add_child(w._credits)
	w._show_end_panel()
	for i in 80: await L.get_tree().process_frame
	L.get_viewport().disable_3d = false
	await L.get_tree().process_frame
	await RenderingServer.frame_post_draw
	L.get_viewport().get_texture().get_image().save_png("%s/z_%s.png" % [OS.get_environment("CC_SHOTS"), id])
	L.get_viewport().disable_3d = true
	if id == "haven": w.close_credits()
	else: w.close_end_panel()
	await L.wait(1.0)
	print("EPEND ", id, " closed, controls ", w.player.controls_enabled, " talk ", w.dialogue.active)
