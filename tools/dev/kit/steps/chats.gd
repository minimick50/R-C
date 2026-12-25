extends RefCounted
## Up to CC_MANY (5) people of CC_WORLD, each saying one line to Jax and he one back: a small picture of each, for finding bad angles, on one sheet.
func run(L) -> void:
	L.get_window().size = Vector2i(800, 450)
	var v: Viewport = L.get_viewport()
	v.disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.5, "hud": true, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	w.hud.visible = false
	w.dialogue._cam.cull_mask = 0        # without the little portrait, whose materials take a software renderer a minute
	var many := int(OS.get_environment("CC_MANY")) if OS.get_environment("CC_MANY") else 5
	var took := []
	for n in L.get_tree().get_nodes_in_group("npc"):
		if many == 0:
			break
		if not n.is_visible_in_tree() or n.interact_point == null or n.model == null:
			continue
		many -= 1
		print("CHATS at %.1f s: %s" % [Time.get_ticks_msec() / 1000.0, n.display_name])
		var at: Vector3 = n.interact_point.global_position
		var f := Basis(Vector3.UP, n._base_yaw) * Vector3(0, 0, 1)
		w.player.global_position = Vector3(at.x, n.global_position.y, at.z) + f * 2.2 + Vector3.UP * 0.3
		w.player.yaw = atan2(f.x, f.z)
		w.player._facing = atan2(-f.x, -f.z)
		await L.wait(0.7)
		var t0 := Time.get_ticks_usec()
		w._talk([[n.display_name, "Mind the step. It's been there forty years."], ["Jax", "I'll mind it."], ["Pip", "I mind everything."]])
		took.append((Time.get_ticks_usec() - t0) / 1000)
		for i in 3:
			await L.wait(1.0)
			var c = L.get_viewport().get_camera_3d()
			v.disable_3d = false
			for k in 3:
				await L.get_tree().process_frame
			L.sheet_add(await L.grab("x", false), 420)
			v.disable_3d = true
			if not c is TalkCam:
				print("CHATS ", id, " ", n.display_name, " line ", i, ": the usual view")
			w.dialogue._index += 1
			w.dialogue._show_current()
		await L.skip()
		await L.wait(0.7)
		if L.get_viewport().get_camera_3d() != w.player.camera:
			print("CHATS ", id, " ", n.display_name, ": NOT GIVEN BACK")
	L.sheet_save("chats_" + id, 3)
	print("CHATS ", id, " opened in ms: ", took)
