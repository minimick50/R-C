extends RefCounted
## The family photo at the end of the game: the group as the camera sees it, and the picture that is kept
func run(L) -> void:
	L.get_window().size = Vector2i(1280, 720)
	var w = await L.level("jubilee", {"wait": 3.0, "hud": true, "flags": ["jubilee_intro", "intro_done"]})
	await L.skip()
	if OS.get_environment("CC_QUICK") == "": L.smooth()
	L.get_viewport().disable_3d = true
	w.npcs["korr"].visible = true
	var got := [null, false]
	var go := func():
		got[0] = await FamilyPhoto.take(w, w.carousel, w._vp(Fairground.GATE))
		got[1] = true
	go.call()
	var n := 0
	var shown := false
	while not got[1] and n < 900:
		if n == 70:
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/a_group.png" % OS.get_environment("CC_SHOTS"))
			L.get_viewport().disable_3d = true
		if w.player.model.pose == "show" and not shown and w.player.model._rig._show_w > 0.95:
			shown = true
			L.get_viewport().disable_3d = false
		await L.get_tree().process_frame
		n += 1
	L.get_viewport().disable_3d = true
	if got[0]: got[0].get_image().save_png("%s/b_photo.png" % OS.get_environment("CC_SHOTS"))
	await L.wait(1.0)
	print("FAMILY frames ", n, " got ", got[0] != null, " kept ", FamilyPhoto.kept() != null, " controls ", w.player.controls_enabled, " pip ", w.pip.visible, " rina ", w.npcs["rina"].visible)
