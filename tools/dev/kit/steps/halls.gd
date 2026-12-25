extends RefCounted
# (CC_N="0,4" for some of them) every hall of the sorting station under CC_WORLD, from behind Jax as he comes in, and once from a corner under the ceiling
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 360)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var u: Undermail
	for n in w.get_children():
		if n is Undermail:
			u = n
	u.enter()
	await L.wait(3.0)
	await L.skip()
	L.hide_ui(true)
	var p = w.player
	print("HALLS ", id, " ", u.vault.rooms.size(), " ", u.vault.rooms.map(func(r): return r.get("kind", r.keys())))
	for i in u.vault.rooms.size():
		if OS.has_environment("CC_N") and not str(i) in OS.get_environment("CC_N").split(","):
			continue
		var r: Dictionary = u.vault.rooms[i]
		p.respawn(r["spot"], r["yaw"])
		p.yaw = r["yaw"] + PI
		p.pitch = -0.12
		await L.wait(1.0)
		if w.dialogue.active:
			w.dialogue._lines = []
			w.dialogue._end()
		L.get_viewport().disable_3d = false
		for k in 2:
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/h_%s_%02d.png" % [OS.get_environment("CC_SHOTS"), id, i])
		L.get_viewport().disable_3d = true
