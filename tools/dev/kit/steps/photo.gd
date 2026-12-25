extends RefCounted
func run(L) -> void:
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	L.smooth()
	L.get_window().size = Vector2i(1280, 720)
	var w = await L.level("halcyon", {"wait": 0.8, "flags": ["halcyon_intro"]})
	await L.skip()
	Game.give_weapon("wrench")
	var p = w.player
	var fwd := Basis(Vector3.UP, p.model.rotation.y) * Vector3(0, 0, 1)
	var m = PhotoMode.start(w, p)
	await L.wait(0.2)
	print("PAUSED ", L.get_tree().paused, " cam ", L.get_viewport().get_camera_3d() == m._cam)
	var set_ := func(pose: int, look: int, blur: bool, bars: bool, side: float, up: float, dist: float, roll: float, fov: float):
		while m._pose != pose: m._next_pose()
		m._look = look; m._blur = blur; m._bars = bars; m._roll = roll; m._fov = fov; m._cam.fov = fov
		var at: Vector3 = p.model.global_position + fwd * dist + fwd.cross(Vector3.UP) * side + Vector3.UP * up
		var t := Transform3D(Basis(), at).looking_at(p.model.global_position + Vector3.UP * 1.25, Vector3.UP)
		m._cam.global_transform = t
		m._yaw = t.basis.get_euler().y; m._pitch = t.basis.get_euler().x
		m._apply()
	for q in [[2, 0, true, false, 1.0, 1.2, 2.6, 0.0, 50.0], [3, 0, false, false, -1.6, 0.8, 2.8, 0.0, 55.0], [5, 1, true, true, 2.4, 0.7, 2.6, -0.14, 55.0], [6, 3, true, true, -1.4, 1.6, 3.0, 0.0, 45.0], [1, 5, true, false, 0.5, 1.7, 1.5, 0.0, 45.0], [7, 2, true, false, -2.0, 1.0, 3.5, 0.0, 50.0]]:
		set_.callv(q)
		await L.wait(0.35)
		m._guide.visible = false
		L.sheet_add(await L.grab("", false), 800)
	await m._snap()
	print("STATUS ", m._status.text.replace("\n", " | "))
	m.stop()
	await L.wait(0.2)
	print("AFTER paused ", L.get_tree().paused, " cam back ", L.get_viewport().get_camera_3d() == p.camera, " hud ", w.find_children("*", "CanvasLayer", true, false).filter(func(c): return c.visible).size())
	await L.sheet_save("photo", 2)
