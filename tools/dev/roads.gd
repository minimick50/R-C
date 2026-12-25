extends RefCounted
## Is anything lying on the roads of the extra lands? Goes along every one of them in CC_WORLD, a metre at a time and as wide as Jax, and lists what is in the way.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 2.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var p = Frontier.plan({"jungle": "verdance"}.get(id, id))
		if p == null:
			continue
		var space = w.get_world_3d().direct_space_state
		var found := {}
		var metres := 0
		for road in p.roads:
			for i in road.size() - 1:
				var a: Vector2 = road[i]
				var b: Vector2 = road[i + 1]
				var side := (b - a).normalized().orthogonal()
				for k in int(a.distance_to(b)):
					metres += 1
					var blocked := []
					for off: float in [-1.0, 0.0, 1.0]:
						var q := a + (b - a).normalized() * k + side * off
						var h := Terrain.height_at(q.x, q.y)
						var s := PhysicsShapeQueryParameters3D.new()
						var c := CapsuleShape3D.new()
						c.radius = 0.35
						c.height = 1.3
						s.shape = c
						s.collision_mask = 1
						s.transform.origin = Vector3(q.x, h + 1.45, q.y)
						for r in space.intersect_shape(s, 6):
							var o: Node = r["collider"]
							if o.get_parent() == w and o.get_child_count() == 1 and o.get_child(0) is CollisionShape3D and o.get_child(0).shape is ConcavePolygonShape3D \
									and (o.get_child(0).shape as ConcavePolygonShape3D).get_faces().size() > 60000:
								continue
							blocked.append(o)
					# Something in the middle, or on both sides at once: nobody walks past that without going round
					for o in blocked:
						if blocked.count(o) >= 2:
							found[o] = [found.get(o, [0])[0] + 1, (a + (b - a).normalized() * k).snapped(Vector2.ONE)]
		for o: Node in found:
			var name := String(o.name)
			for m in o.find_children("*", "MeshInstance3D", true, false):
				name += " " + m.name
				break
			var path := []
			var u := o
			while u and u != w:
				path.append(String(u.name))
				u = u.get_parent()
			print("ROADS %s: in the way for %d m by %s: %s %s" % [id, found[o][0] / 2, found[o][1], name, path.slice(1, 3)])
		print("ROADS %s: %d m of road looked at, %d things on it" % [id, metres, found.size()])
