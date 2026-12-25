extends RefCounted
# CC_SPOTS "world:x,y,z,r|..." what is drawn there
func run(L) -> void:
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro", "intro_done"]})
		for t in part.get_slice(":", 1).split(";"):
			var q := t.split_floats(",")
			var at := Vector3(q[0], q[1], q[2])
			for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null or not m.is_visible_in_tree(): continue
				var b: AABB = m.global_transform * m.mesh.get_aabb()
				if b.get_center().distance_to(at) < q[3] and b.size.y > 1.0:
					print("NEAR %s %s %s size %s in %s < %s" % [t, m.name, m.mesh.resource_path.get_file(), b.size.snapped(Vector3.ONE * 0.1), m.get_parent().name, m.get_parent().get_parent().name], " at ", b.get_center().snapped(Vector3.ONE * 0.1))
