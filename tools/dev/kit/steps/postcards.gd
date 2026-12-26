extends RefCounted
## Two views of the liveliest place of CC_WORLD for the postcards at the end of the game, without Jax and without display
func run(L) -> void:
	L.get_window().size = Vector2i(1120, 630)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 4.0, "hud": false, "flags": [id + "_intro", "intro_done"] + Array(OS.get_environment("CC_MORE").split(",", false))})
	await L.skip()
	L.hide_ui(true)
	L.smooth()
	NPC.tags = false
	for e in L.get_tree().get_nodes_in_group("enemy"): e.visible = false
	var p = w.player
	var mid: Vector3
	var out: Array
	var q = Quarter.here
	if q:
		mid = q.seat
		out = [q.to_global(Vector3(float(OS.get_environment("CC_X")) if OS.has_environment("CC_X") else 2.5, 0, 17)) - q.seat, q.to_global(Vector3(-3, 0, -17)) - q.seat]
	else:
		mid = w.npcs.values()[0].global_position
		out = [Vector3(14, 0, 20), Vector3(-18, 0, 14), Vector3(16, 0, -18)]
	# he stands where the crowd wakes up, but out of the picture
	p.respawn(mid + Vector3(0, 0.3, 0), 0.0)
	p.visible = false
	w.pip.visible = false
	await L.wait(3.0)
	if w.dialogue.active: await L.skip()
	if OS.has_environment("CC_NOLABEL"):
		for l in w.find_children("*", "Label3D", true, false): l.visible = false
	for i in out.size():
		var from: Vector3 = mid + out[i]
		from.y = maxf(Terrain.height_at(from.x, from.z), mid.y) + [4.3, 4.6, 5.0][i]
		p.respawn(mid + out[i] * 0.5 + Vector3.UP * 0.3, 0.0)
		await L.wait(0.6)
		if Townsfolk.here:
			for q2 in Townsfolk.here._people: q2._bubble.modulate.a = 0.0; q2._bubble.outline_modulate.a = 0.0
		L.get_viewport().disable_3d = false
		var im = await L.cam("", from, mid - out[i] * 0.5 + Vector3.UP * 2.6, 58.0, false)
		im.save_png("%s/pc_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, i])
		L.get_viewport().disable_3d = true
