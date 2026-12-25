extends RefCounted
func run(L) -> void:
	L.get_window().size = Vector2i(320, 180)
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 6.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var f := Frontier.here
	var v := OS.get_environment("CC_AT").split_floats(",")
	var cam := Camera3D.new()
	w.add_child(cam)
	w.player.respawn(f.at(v[0], v[1], 0.3), 0.0)
	await L.wait(1.0)
	cam.current = true
	cam.global_position = f.at(v[0], v[1], 3.0)
	cam.look_at(cam.global_position + Vector3(sin(v[2]), -0.08, cos(v[2])))
	L.get_viewport().disable_3d = false
	var read := func() -> Array:
		for i in 2: await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		return [int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
	var all: Array = await read.call()
	print("WEIGH all ", all)
	var kinds := {}
	for g in w.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var m: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
		if m == null:
			continue
		var k: String = m.resource_path.get_file().get_slice(".", 0)
		if k == "":
			k = "%s of %s" % [m.get_class(), g.get_parent().get_script().resource_path.get_file() if g.get_parent().get_script() else g.get_parent().get_class()]
		if not kinds.has(k):
			kinds[k] = []
		kinds[k].append(g)
	var rows := []
	var guess := {}
	for k in kinds:
		guess[k] = 0
		for g in kinds[k]:
			var m: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh
			var t := 0
			for i in m.get_surface_count():
				t += (m.surface_get_array_index_len(i) if m is ArrayMesh else 600) / 3
			guess[k] += t * (g.multimesh.instance_count if g is MultiMeshInstance3D else 1)
	var order: Array = kinds.keys()
	order.sort_custom(func(a, b): return guess[a] > guess[b])
	for k in order.slice(0, 14):
		for g in kinds[k]: g.visible = false
		var less: Array = await read.call()
		for g in kinds[k]: g.visible = true
		rows.append([all[0] - less[0], all[1] - less[1], k, kinds[k].size()])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, 16):
		print("WEIGH ", r)
