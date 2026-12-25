extends RefCounted
func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var h: Vector3 = w.markers["ship_hatch"].global_position
		var n := 0
		for l in w.find_children("*", "Label3D", true, false):
			if l.text == "THINGS TO DO":
				n += 1
				var hit = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(h + Vector3.UP * 0.6, l.global_position + l.global_basis.z * 0.5, 1))
				print("BOARD %s at %s, %.0f m from the hatch, %s" % [id, l.global_position.snapped(Vector3.ONE * 0.1), h.distance_to(l.global_position), "in view" if hit.is_empty() else "behind " + str(hit["collider"].name)])
		if n == 0: print("BOARD ", id, " none")
