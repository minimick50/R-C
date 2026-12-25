extends RefCounted
## What is at a pixel: CC_CAMS one view as in spots3 (heights above the ground), CC_PIX "x,y;..." of a 960 by 540 picture at 55 degrees
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(960, 540)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 3.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	await L.wait(2.0)
	var q := OS.get_environment("CC_CAMS").split_floats(",")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = float(OS.get_environment("CC_FOV")) if OS.get_environment("CC_FOV") else 55.0
	cam.global_position = Vector3(q[0], Terrain.height_at(q[0], q[2]) + q[1], q[2])
	cam.look_at(Vector3(q[3], Terrain.height_at(q[3], q[5]) + q[4], q[5]))
	if OS.get_environment("CC_MOON"):
		cam.global_position = w.player.global_position + Vector3.UP * 14.0
		for m in w.find_children("*", "MeshInstance3D", true, false):
			if m is FarWorld:
				cam.look_at(m.global_position - Vector3.UP * 170.0)
	cam.make_current()
	await L.get_tree().process_frame
	for t in OS.get_environment("CC_PIX").split(";"):
		var p := t.split_floats(",")
		var from := cam.global_position
		var k := tan(deg_to_rad(cam.fov * 0.5))
		var dir := (cam.global_basis * Vector3((p[0] / 480.0 - 1.0) * k * 16.0 / 9.0, (1.0 - p[1] / 270.0) * k, -1.0)).normalized()
		var best := 5000.0
		print("WHAT from ", from.round(), " towards ", dir.snapped(Vector3.ONE * 0.01))
		var who := "nothing"
		for m in w.find_children("*", "GeometryInstance3D", true, false):
			if not m.is_visible_in_tree(): continue
			var mesh: Mesh = m.mesh if m is MeshInstance3D else (m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else null)
			if mesh == null: continue
			var many: Array = [m.global_transform]
			if m is MultiMeshInstance3D:
				many = range(m.multimesh.instance_count).map(func(i): return m.global_transform * m.multimesh.get_instance_transform(i))
			var tri: TriangleMesh = null
			for tr: Transform3D in many:
				var b := tr * mesh.get_aabb()
				var hit_box = b.intersects_ray(from, dir)
				if hit_box == null: continue
				if tri == null: tri = mesh.generate_triangle_mesh()
				if tri == null: break
				var inv := tr.affine_inverse()
				var hit := tri.intersect_ray(inv * from, (inv.basis * dir).normalized())
				if hit.is_empty(): continue
				var at: Vector3 = tr * (hit["position"] as Vector3)
				if at.distance_to(from) < best:
					best = at.distance_to(from)
					who = "%s in %s at %s, mesh %s, box %s" % [m.name, m.get_parent().name, at.round(), mesh.resource_path.get_file() if mesh.resource_path else mesh.get_class(), b.size.round()]
		print("WHAT ", t, " ", who, " %.0f m away" % best)
