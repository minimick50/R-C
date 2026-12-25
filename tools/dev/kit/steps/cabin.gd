extends RefCounted
# the ship's cabin of CC_WORLD: from behind Jax at both ends, and from four corners. CC_ALL=1 for the end of the game, with everything on the walls
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(800, 450)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.5, "hud": false, "flags": [id + "_intro", "intro_done", "undermail_intro", "undermail_all"]})
	await L.skip()
	Game.quests["touchdown"] = {"stage": 2, "done": true, "counter": 0}
	if OS.get_environment("CC_ALL") != "":
		for g in ["blaster", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc"]: Game.give_weapon(g)
		for wd in Post.STATIONS:
			Game.quests["um_" + wd] = {"stage": 2, "done": true, "counter": 0}
			Game.quests[Contracts.FINALE[wd]] = {"stage": 9, "done": true, "counter": 0}
	L.hide_ui(true)
	var c = w.get_node("Cabin")
	w.player.global_position = (w.markers["ship_hatch"] as Node3D).global_position + Vector3(-3, 0.3, 0)
	await L.wait(0.3)
	c.enter()
	await L.wait(2.0)
	L.hide_ui(true)
	var r: Node3D = c.room
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 70
	var n := 0
	for v in [[null, 0.0, Vector3(0, 0.1, 2.5)], [null, PI, Vector3(0, 0.1, 9.5)], [Vector3(0.4, 2.4, 0.6), Vector3(0, 1.4, 12), Vector3(0, 0.1, 4.0)], [Vector3(1.6, 2.0, 9.6), Vector3(-3.6, 1.2, 5.6), Vector3(1.0, 0.1, 6.0)],
			[Vector3(-1.6, 2.0, 9.6), Vector3(3.6, 1.2, 5.6), Vector3(-1.0, 0.1, 6.0)], [Vector3(0.0, 2.2, 11.5), Vector3(0, 1.0, 0), Vector3(0, 0.1, 6.0)]]:
		w.player.respawn(r.to_global(v[2]), r.global_rotation.y + (v[1] if v[0] == null else 0.0))
		w.player.yaw = r.global_rotation.y + (v[1] if v[0] == null else 0.0) + PI
		w.player.pitch = -0.1
		await L.wait(0.8)
		if v[0] != null:
			cam.global_position = r.to_global(v[0])
			cam.look_at(r.to_global(v[1]))
		for i in 2:
			cam.current = v[0] != null
			if v[0] == null:
				w.player.camera.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/c_%d.png" % [OS.get_environment("CC_SHOTS"), n])
		L.get_viewport().disable_3d = true
		n += 1
