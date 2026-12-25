extends RefCounted
# robots that stand inside something once the level has settled, without anybody having come near
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 7.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var n := 0
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if not e is CharacterBody3D or not e.is_inside_tree():
			continue
		n += 1
		var ask := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.28
		ask.shape = s
		ask.collision_mask = 1
		ask.exclude = [e.get_rid()]
		ask.transform = Transform3D(Basis(), e.global_position + Vector3.UP * 1.1)
		var hits := space.intersect_shape(ask, 2)
		if not hits.is_empty():
			var c: Node = hits[0]["collider"]
			var kid := c.get_child(0) if c.get_child_count() else null
			print("AUDIT|%s|robot inside|%s at %s|%s %s %s" % [id, e.name, e.global_position.round(), c.name, c.get_meta("skin", ""), kid.name if kid else ""])
	print("AUDIT ", id, " robots looked at: ", n)
