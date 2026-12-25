extends RefCounted
# what solid things stand within 3 m of the places in CC_AT="x,z;x,z", in CC_WORLD
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 3.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	for q in OS.get_environment("CC_AT").split(";"):
		var a := q.split_floats(",")
		for b in w.find_children("*", "CollisionShape3D", true, false):
			var c: Vector3 = b.global_position
			if Vector2(c.x - a[0], c.z - a[1]).length() < 3.0 and b.shape:
				var o: Node = b.get_parent()
				var kids := o.get_children().map(func(k): return k.name + ("*" if k is MeshInstance3D else "")).slice(0, 4)
				print("NEAR ", q, ": ", o.get_class(), " ", o.name, " < ", o.get_parent().name, " at ", c.round(), " ", b.shape.get_class(), " ", b.shape.get("size"), " ", b.shape.get("radius"), " ", kids, " off " if b.disabled else "")
