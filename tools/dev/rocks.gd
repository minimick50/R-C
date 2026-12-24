extends RefCounted
## Every cliff, crag and boulder of a level: do its feet hang in the air, does it stand in a road, does it stand in a boss's arena?
## Run through _look.gd (CC_TEST=script, CC_WORLD=...). One line per fault, starting AUDIT|, and a count of each kind at the end.

const HANGS := 0.4

func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 3.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			f._veil(false)
			f.set_process(false)
		for i in 4000:
			var weld: Node = w.get_node_or_null("Weld")
			if weld == null or weld.finished or weld._stage > 1:
				break
			await L.get_tree().process_frame
		await L.wait(0.3)
		var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
		var hung := 0
		var all := 0
		var arenas := []
		for n in w.find_children("*", "", true, false):
			if n.has_meta("arena"):
				arenas.append([n.global_position, n.get_meta("arena")])
		var rocks := []
		for b in w.find_children("*", "StaticBody3D", true, false):
			if b.has_meta("rocks"):
				rocks.append(b)
				for cs: CollisionShape3D in b.get_children():
					if cs.disabled:
						continue
					all += 1
					var worst := _feet(cs, space)
					var p := cs.global_position
					if worst > HANGS and worst < 8.0:       # some worlds have stones in the sky
						hung += 1
						print("AUDIT|%s|hangs|%s|%.1f,%.1f,%.1f|%.1f in the air" % [id, b.get_meta("rocks"), p.x, p.y, p.z, worst])
		var stood := {}
		for a in arenas:
			for k in 72:
				var at: Vector3 = a[0] + Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 72.0) * (float(a[1]) - 1.0)
				_blocked(at, space, stood, "arena", id)
		var roads: Array = Contracts.roads(Game.location)
		for path in roads:
			for i in path.size() - 1:
				var a: Vector2 = path[i]
				var b: Vector2 = path[i + 1]
				var side := (b - a).normalized().rotated(PI * 0.5)
				for k in int(a.distance_to(b)):
					for s: float in [-1.0, 0.0, 1.0]:
						var q := a.lerp(b, k / a.distance_to(b)) + side * s
						_blocked(Vector3(q.x, Terrain.height_at(q.x, q.y), q.y), space, stood, "road", id)
		print("AUDITED %s %d rocks, %d hang, %d arenas" % [id, all, hung, arenas.size()])

## How far the worst of its undersides is above the ground or whatever rock is under it.
func _feet(cs: CollisionShape3D, space: PhysicsDirectSpaceState3D) -> float:
	var f: PackedVector3Array = (cs.shape as ConcavePolygonShape3D).get_faces()
	var worst := 0.0
	var high := 0.0
	for v in f:
		high = maxf(high, v.y)
	for i in range(0, f.size(), 3):
		var mid := (f[i] + f[i + 1] + f[i + 2]) / 3.0
		var n := (f[i + 2] - f[i]).cross(f[i + 1] - f[i])
		if n.length() < 0.02 or n.normalized().y > -0.55 or mid.y > high * 0.06:
			continue
		var p := cs.global_transform * mid
		var up := p.y - Terrain.height_at(p.x, p.z)
		if up <= HANGS or up <= worst or Terrain.water_level > p.y - 0.3:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p - Vector3.UP * 0.06, p - Vector3.UP * (HANGS + 0.1), 1))
		if hit.is_empty():
			worst = up
	return worst

func _blocked(at: Vector3, space: PhysicsDirectSpaceState3D, stood: Dictionary, what: String, id: String) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.4
	c.height = 1.4
	q.shape = c
	q.transform.origin = at + Vector3.UP * 1.6
	q.collision_mask = 1
	for hit in space.intersect_shape(q, 6):
		var b: Node = hit["collider"]
		if not b.has_meta("rocks"):
			continue
		var cs: Node3D = b.shape_owner_get_owner(b.shape_find_owner(hit["shape"]))
		if stood.has(cs):
			continue
		stood[cs] = true
		print("AUDIT|%s|%s|%s|%.1f,%.1f,%.1f|rock from %s in the way" % [id, what, cs.name, at.x, at.y, at.z, cs.global_position.snapped(Vector3.ONE * 0.1)])
