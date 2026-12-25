extends RefCounted
## Which kinds of thing ask to be drawn most often in one view (no picture needed): CC_WORLD, CC_AT="x,y,z,degrees". Counts surfaces inside the view and
## within the distance at which they are shown; the second number is how many of those also cast a shadow.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 5.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	for k in 6000:
		if w.has_node("Weld") and w.get_node("Weld")._stage == Weld.Stage.DONE: break
		await L.get_tree().process_frame
	print("DRAWERS joined: %s" % [w.get_node("Weld")._stage == Weld.Stage.DONE])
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
	await L.wait(0.2)
	var planes := cam.get_frustum()
	var rows := {}
	var total := [0, 0, 0]
	for g: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var box := g.global_transform * g.get_aabb()
		var gap := cam.global_position.distance_to(box.get_center())
		if g.visibility_range_end > 0.0 and gap > g.visibility_range_end + g.visibility_range_end_margin or gap < g.visibility_range_begin - g.visibility_range_begin_margin:
			continue
		var out := false
		for p: Plane in planes:
			if p.distance_to(box.get_support(-p.normal)) > 0.0:
				out = true
				break
		var m: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
		var n := m.get_surface_count() if m else 1
		var shade := n if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and gap < 160.0 else 0
		if out:
			total[2] += shade
			continue
		var who := ""
		var up: Node = g
		while up and up != w and who == "":
			if up.get_script():
				who = up.get_script().resource_path.get_file().get_slice(".", 0)
			elif up.has_meta("model") and up.get_meta("model") is String:
				who = up.get_meta("model")
			up = up.get_parent()
		var mesh := m.resource_path.get_file().get_slice(".", 0) if m else g.get_class()
		if mesh == "" and m: mesh = m.get_class() + " " + String(g.name).rstrip("0123456789@_")
		var key := "%s / %s" % [who, mesh] if OS.get_environment("CC_FULL") else (who if who != "" else mesh)
		if not rows.has(key): rows[key] = [0, 0, 0]
		rows[key][0] += n
		rows[key][1] += shade
		rows[key][2] += 1
		total[0] += n
		total[1] += shade
	print("DRAWERS %s: %d surfaces in view, %d of them with a shadow; %d more with a shadow out of view" % [id, total[0], total[1], total[2]])
	var keys := rows.keys()
	keys.sort_custom(func(x, y): return rows[x][0] + rows[x][1] > rows[y][0] + rows[y][1])
	for k in keys.slice(0, 26):
		print("DRAWERS   %5d %5d  in %4d pieces  %s" % [rows[k][0], rows[k][1], rows[k][2], k])
