extends RefCounted
func run(L) -> void:
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 3.0, "flags": [id + "_intro", "intro_done"]})
		for t in part.get_slice(":", 1).split(";"):
			var q := t.split_floats(",")
			var at := Vector3(q[0], q[1], q[2])
			var sp := PhysicsShapeQueryParameters3D.new(); var b := SphereShape3D.new(); b.radius = q[3]; sp.shape = b; sp.transform.origin = at
			var seen := {}
			for h in w.get_world_3d().direct_space_state.intersect_shape(sp, 24):
				if seen.has(h["collider"]): continue
				seen[h["collider"]] = true
				var c = h["collider"]
				print("BODY ", t, " ", c.name, " at ", c.global_position.snapped(Vector3.ONE * 0.1), " in ", c.get_parent().name, " kids ", c.get_children().map(func(k): return String(k.name) + ":" + (k.scene_file_path.get_file() if k.scene_file_path else "")).slice(0, 5))
