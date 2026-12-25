extends RefCounted
# the extra land of CC_WORLD: five views from behind Jax and three from the air, at the places where the most stands.
# With CC_AT="a,b,degrees,distance,height;..." it looks at those places instead, in the land's own measure; distance 0 is from behind Jax
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(640, 360)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 3.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var f = null
	for n in w.get_children():
		if n is Frontier:
			f = n
	var p = w.player
	var cells := {}
	for c in f.get_children():
		if c is Node3D and not c is Enemy and c.position != Vector3.ZERO and (f.here_now(c.global_position) if f.has_method("here_now") else f.inside(c.global_position.x, c.global_position.z, 1.1)):
			var k := Vector2i(roundi(c.global_position.x / 34.0), roundi(c.global_position.z / 34.0))
			if not cells.has(k):
				cells[k] = [0, Vector3.ZERO]
			cells[k][0] += 1
			cells[k][1] += c.global_position
	var spots: Array = cells.values()
	spots.sort_custom(func(a, b): return a[0] > b[0])
	spots = spots.slice(0, 5).map(func(q): return q[1] / float(q[0]))
	print("LANDS ", id, " ", cells.size(), " cells ", spots.map(func(q): return q.round()))
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.set_physics_process(false)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.far = 2000
	cam.fov = 55
	var sp = w.get_world_3d().direct_space_state
	if OS.has_environment("CC_CALL"):
		f.call(OS.get_environment("CC_CALL"))
	var n_at := 0
	for q in OS.get_environment("CC_AT").split(";", false):
		var v := q.split_floats(",")
		var c: Vector3 = f.at(v[0], v[1])
		var turn := deg_to_rad(v[2])
		var d := Vector3(sin(turn), 0, cos(turn))
		if v[3] > 0.0:
			p.respawn(f.at(v[0], v[1], 0.2), 0.0)
			await L.wait(1.2)
			cam.global_position = c + d * v[3] + Vector3.UP * v[4]
			cam.look_at(c + Vector3.UP * minf(2.0, v[4]))
		else:
			p.respawn(c + Vector3.UP * 0.2, turn + PI)
			p.yaw = turn
			p.pitch = -0.1
			await L.wait(1.4)
		if w.dialogue.active:
			w.dialogue._lines = []
			w.dialogue._end()
		p.visible = v[3] <= 0.0
		for i in 2:
			cam.current = v[3] > 0.0
			if v[3] <= 0.0:
				p.camera.current = true
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/a_%s_%02d.png" % [OS.get_environment("CC_SHOTS"), id, n_at])
		L.get_viewport().disable_3d = true
		n_at += 1
	if n_at > 0:
		return
	for i in spots.size():
		var at: Vector3 = spots[i]
		at.y = Terrain.height_at(at.x, at.z)
		# From the side with the longest free look at it
		var best := 0.0
		var far := -1.0
		for k in 16:
			var a := k * TAU / 16.0
			var d := Vector3(sin(a), 0, cos(a))
			var back := at + d * 15.0
			back.y = Terrain.height_at(back.x, back.z)
			if absf(back.y - at.y) > 5.0 or Terrain.water_level > back.y:
				continue
			var h: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(back + Vector3.UP * 2.2, back + Vector3.UP * 2.2 - d * 60.0, 1))
			var s: float = 60.0 if h.is_empty() else back.distance_to(h["position"])
			if s > far:
				far = s
				best = a
		var from := at + Vector3(sin(best), 0, cos(best)) * 15.0
		from.y = Terrain.height_at(from.x, from.z) + 0.1
		p.respawn(from, best + PI)
		p.yaw = best
		p.pitch = -0.1
		await L.wait(1.4)
		if w.dialogue.active:
			w.dialogue._lines = []
			w.dialogue._end()
		for go in (2 if i < 3 else 1):
			if go == 1:
				var a2 := best + 0.5
				cam.global_position = at + Vector3(sin(a2) * 40.0, 27.0, cos(a2) * 40.0)
				cam.look_at(at)
			for q in 2:
				cam.current = go == 1
				if go == 0:
					p.camera.current = true
				L.get_viewport().disable_3d = false
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/l_%s_%s%d.png" % [OS.get_environment("CC_SHOTS"), id, "air" if go else "eye", i])
			L.get_viewport().disable_3d = true
