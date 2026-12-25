extends RefCounted
## The landing on CC_WORLD, or with CC_OUT=1 the take-off, a picture every CC_EVERY seconds (0.8). Needs CC_SHIP=1. CC_SEEN=1: as on a second visit.
func run(L) -> void:
	L.get_window().size = Vector2i(800, 450)
	var id := OS.get_environment("CC_WORLD")
	Game.new_game()
	Game.location = {"jungle": "verdance"}.get(id, id)
	Game.has_position = false
	Game.in_menu = false
	var out := OS.get_environment("CC_OUT") != ""
	if out or OS.get_environment("CC_SEEN") != "":
		Game.flags[id + "_intro"] = true
		Game.flags["intro_done"] = true
	Game.has_position = false
	ShipScene.wanted = not out
	L.smooth()
	RenderingServer.render_loop_enabled = false
	L.get_tree().change_scene_to_file("res://scenes/%s.tscn" % id)
	for k in 12: await L.get_tree().process_frame
	var w = L.get_tree().current_scene
	if out:
		await L.wait(1.0)
		ShipScene.wanted = true
		ShipScene.leave(w, w.get("korr_ship") if OS.get_environment("CC_WING") != "" else null)
	var every := float(OS.get_environment("CC_EVERY")) if OS.get_environment("CC_EVERY") else 0.8
	var last := []
	for n in (int(OS.get_environment("CC_MANY")) if OS.get_environment("CC_MANY") else 14):
		RenderingServer.render_loop_enabled = false
		var t := 0.0
		while t < every:
			# Puffs of dust only take shape on frames that are drawn: CC_FINE is for how many seconds before each picture
			if t > every - float(OS.get_environment("CC_FINE")) and n >= int(OS.get_environment("CC_FROM")): RenderingServer.render_loop_enabled = true
			t += L.get_process_delta_time()
			await L.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		if n == 0: await RenderingServer.frame_post_draw
		print("LANDING shot %d at %.1f s, jax %s" % [n, Time.get_ticks_msec() / 1000.0, w._launching])
		if n >= int(OS.get_environment("CC_FROM")):
			L.sheet_add(L.get_viewport().get_texture().get_image(), 480)
			L.get_viewport().get_texture().get_image().save_png("%s/one_%02d.png" % [OS.get_environment("CC_SHOTS"), n])
		if out and n > 9 or not out and not w._launching: break
	print("LANDING ", id, " still going ", w._launching, " controls ", w.player.controls_enabled, " camera his own ", L.get_viewport().get_camera_3d() == w.player.camera, " ship ", w.ship_root.global_position.snapped(Vector3.ONE * 0.1))
	L.sheet_save("landing_" + id, 4)
