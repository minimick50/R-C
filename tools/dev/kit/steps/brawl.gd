extends RefCounted
## Dust and smoke in a fight on CC_WORLD: a hammer slam, a robot blown up, a run and a stop, three moments of each, with every frame drawn.
func run(L) -> void:
	L.get_window().size = Vector2i(640, 360)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	RenderingServer.render_loop_enabled = false
	L.get_viewport().disable_3d = false
	var p = w.player
	var at: Vector3 = p.global_position
	var fwd: Vector3 = Basis(Vector3.UP, p._facing) * Vector3(0, 0, 1)
	var foes := []
	for k in 3:
		var e := Enemy.create("scrapper", at + fwd * (5.0 + k) + fwd.cross(Vector3.UP) * (k - 1) * 2.4 + Vector3.UP * 0.5)
		w.add_child(e)
		foes.append(e)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 60.0
	cam.global_position = at - fwd * 4.6 + Vector3.UP * 2.6
	cam.look_at(at + fwd * 4.0 + Vector3.UP * 1.0)
	cam.current = true
	await L.wait(0.8)
	for what in ["slam", "blast", "stop"]:
		match what:
			"slam": FX.dust(at + fwd * 1.5, 16, 0.9, Color(0.75, 0.7, 0.62, 0.6), 5.0)
			"blast":
				for e in foes.slice(0, 2):
					if is_instance_valid(e): e.take_damage(999.0, at, "rocket") if e.get_method_list().any(func(m): return m["name"] == "take_damage" and m["args"].size() >= 3) else e.take_damage(999.0)
			"stop":
				p.model.speed = 8.0
				p.model.skid()
				FX.dust(at + Vector3(0, 0.05, 0) + fwd * 0.3, 4, 0.4)
		RenderingServer.render_loop_enabled = true
		var t := 0.0
		for stop in [0.12, 0.35, 0.8]:
			while t < stop:
				t += L.get_process_delta_time()
				cam.current = true
				await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
			L.sheet_add(L.get_viewport().get_texture().get_image(), 640)
		RenderingServer.render_loop_enabled = false
		await L.wait(1.0)
	L.sheet_save("brawl_" + id, 3)
