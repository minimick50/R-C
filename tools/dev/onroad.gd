extends RefCounted
## Walks a body the size of Jax down the middle of every road of CC_WORLD, the old ones and those of the new land, and says what stands in it.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 6.0, "hud": false})
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var f := Frontier.here
	var seen := {}
	if f and f.p:
		for r in f.p.roads:
			for i in r.size() - 1:
				var a: Vector2 = r[i]
				var b: Vector2 = r[i + 1]
				var n := int(a.distance_to(b) / 0.8)
				for k in n:
					var q := a.lerp(b, float(k) / n)
					var ask := PhysicsShapeQueryParameters3D.new()
					var can := CapsuleShape3D.new()
					can.radius = 0.45
					can.height = 1.3
					ask.shape = can
					ask.collision_mask = 1
					ask.transform = Transform3D(Basis(), Vector3(q.x, Terrain.height_at(q.x, q.y) + 1.5, q.y))
					for h in space.intersect_shape(ask, 3):
						var c: Node = h["collider"]
						if c is CharacterBody3D or seen.has(c):
							continue
						seen[c] = true
						var l: Vector2 = f.p.local(q.x, q.y)
						var kid := c.get_child(0) if c.get_child_count() else null
						print("AUDIT|%s|on the road|%s %s %s|%.0f,%.0f|here %.0f,%.0f" % [id, c.name, c.get_meta("skin", ""), kid.name if kid else "", l.x, l.y, q.x, q.y])
	print("AUDITED ", id)
