extends RefCounted
## How the drawing orders of one view of CC_WORLD divide: CC_AT="x,y,z,degrees". The whole, then without the sun's shadow, then without each kind of owner.
func run(L) -> void:
	L.get_window().size = Vector2i(320, 180)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 5.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	RenderingServer.render_loop_enabled = false
	L.get_viewport().disable_3d = false
	for k in 6000:
		if w.has_node("Weld") and w.get_node("Weld")._stage == Weld.Stage.DONE: break
		await L.get_tree().process_frame
	var v := OS.get_environment("CC_AT").split_floats(",")
	var at := Vector3(v[0], v[1], v[2])
	w.player.global_position = at + Vector3.UP * 0.5
	await L.wait(1.0)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.far = w.player.camera.far
	cam.fov = w.player.camera.fov
	cam.global_position = at + Vector3.UP * 3.0
	var a := deg_to_rad(v[3])
	cam.look_at(cam.global_position + Vector3(sin(a), -0.08, cos(a)))
	cam.current = true
	L.get_tree().paused = true
	var read := func() -> Array:
		RenderingServer.render_loop_enabled = true
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var vp: RID = L.get_viewport().get_viewport_rid()
		var out := []
		for kind in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			out.append(RenderingServer.viewport_get_render_info(vp, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			out.append(RenderingServer.viewport_get_render_info(vp, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000)
		return out
	await read.call()
	var all: Array = await read.call()
	print("SPLIT %s: seen %d orders, %d thousand triangles; shadows %d orders, %d thousand triangles" % [id, all[0], all[1], all[2], all[3]])
	var kinds := {}
	for g: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree(): continue
		var who := ""
		var up: Node = g
		while up and up != w and who == "":
			if up.get_script(): who = up.get_script().resource_path.get_file().get_slice(".", 0)
			up = up.get_parent()
		if who == "":
			var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
			who = "- " + (mesh.resource_path.get_file().get_slice(".", 0) if mesh and mesh.resource_path.get_file() != "" else (String(g.name) if not String(g.name).begins_with("@") else g.get_class()))
		if not kinds.has(who): kinds[who] = []
		kinds[who].append(g)
	var rows := []
	for k in kinds:
		if kinds[k].size() < 12: continue
		for g in kinds[k]: g.visible = false
		var less: Array = await read.call()
		for g in kinds[k]: g.visible = true
		rows.append([all[0] - less[0], all[2] - less[2], all[1] - less[1], all[3] - less[3], k, kinds[k].size()])
	rows.sort_custom(func(x, y): return x[0] + x[1] > y[0] + y[1])
	for r in rows.slice(0, 11):
		print("SPLIT   orders %4d + %4d shadow, thousand triangles %4d + %4d  %s (%d)" % r)
