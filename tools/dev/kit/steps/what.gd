extends RefCounted
func run(L) -> void:
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 4.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for t in part.get_slice(":", 1).split(";"):
			var q := t.split_floats(",")
			var p := Vector3(q[0], q[1], q[2])
			var n := 0
			for m in w.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null or not m.is_visible_in_tree() or m.skin: continue
				var b: AABB = m.global_transform * m.get_aabb()
				if b.size.y < 0.9 or b.size.length() > 60 or not b.grow(0.05).has_point(p) or n > 3: continue
				n += 1
				var up: Node = m; var path := ""
				for i in 5:
					if up == null or up == w: break
					path = "%s%s/" % [up.name, "(" + up.scene_file_path.get_file() + ")" if up.scene_file_path else (" " + up.get_script().resource_path.get_file() if up.get_script() else "")] + path; up = up.get_parent()
				var mat = m.get_active_material(0)
				print("WHAT %s %s: %s size %s mat %s %s" % [id, p, path, b.size.snapped(Vector3.ONE * 0.1), mat.resource_name if mat else "-", mat.get_shader_parameter("albedo") if mat is ShaderMaterial else (mat.albedo_color if mat else "")])
