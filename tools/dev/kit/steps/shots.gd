extends RefCounted
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(800, 400)
	var w = await L.level("embrys", {"wait": 3.0, "hud": false, "flags": ["embrys_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"): e.queue_free()
	var at: Vector3 = w.markers["ruins"].global_position + Vector3(5.0, 0, 7.0)
	at.y = Terrain.height_at(at.x, at.z)
	w.player.set_physics_process(false)
	w.player.global_position = at + Vector3(-2.4, 0, 0)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 45
	cam.global_position = at + Vector3(0, 1.8, 4.6); cam.look_at(at + Vector3(0, 1.4, 0))
	var k := 0
	for t in [["mortar", Color(1.0, 0.5, 0.15)], ["plasma", Color(1.0, 0.45, 0.2)], ["plasma", Color(0.5, 0.9, 1.0)], ["mortar", Color(0.6, 0.5, 1.0)]]:
		var p := Projectile.spawn(w, at + Vector3(-0.9 + k * 1.1, 1.7 - (k % 2) * 0.7, 0), Vector3(-1, 0, 0.3), 1, t[0], "enemy", t[1])
		p.set_physics_process(false); k += 1
	for i in 3:
		cam.current = true
		L.get_viewport().disable_3d = false
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
	L.get_viewport().get_texture().get_image().save_png("%s/shots.png" % OS.get_environment("CC_SHOTS"))
