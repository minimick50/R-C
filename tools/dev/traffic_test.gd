extends RefCounted
## Runs every cart along the whole of its road and says what solid thing it goes through, if any, and how steep it gets.
func run(L) -> void:
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.5, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var t = w.get_node_or_null("Traffic")
	if t == null:
		print("TRAFFIC %s none" % id)
		return
	w.player.set_physics_process(false)
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var n := 0
	for c in t.get_children():
		n += 1
		c.set_physics_process(false)
		var hits := {}
		var steep := 0.0
		var s := 0.0
		while s <= c.long:
			c.at = s
			c._place()
			steep = maxf(steep, absf(c.rotation.x))
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = c.box * Vector3(1, 0.6, 1)
			if not c._woolly.is_empty():
				b.size.z += 3.0
			q.shape = b
			q.exclude = [c.get_rid()]
			q.transform = c.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 1.5 if not c._woolly.is_empty() else 0.0))
			for h in space.intersect_shape(q, 8):
				var o: Node = h.collider
				if o is CharacterBody3D or o == w.player or o.is_in_group("traffic"):
					continue
				var name_ := str(o.name)
				if name_.to_lower().contains("terrain") or name_.to_lower().contains("ground"):
					continue
				var key := "%s/%s" % [o.get_parent().name, name_]
				if not hits.has(key):
					hits[key] = "%s at (%.0f, %.0f) s %.0f, its place %s" % [key, c.global_position.x, c.global_position.z, s, str((o as Node3D).global_position.round())]
			s += 1.0
		print("TRAFFIC %s cart %d road %.0f m, steepest %.0f deg, %d solid things in the way" % [id, n, c.long, rad_to_deg(steep), hits.size()])
		for h in hits.values():
			print("TRAFFIC    ", h)
