extends RefCounted
## Stands Jax in a few hundred places, most of them with something close by, turns the camera right round in each, and says where it
## ends up inside something or with something between it and him.
## Run through _look.gd (CC_TEST=script, CC_WORLD=...). One line per fault, starting AUDIT|.

const PLACES := 60
const TURNS := 8

func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 4.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for e in L.get_tree().get_nodes_in_group("enemy"):
			e.queue_free()
		var p: Player = w.player
		var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
		var eyes: Node = load("res://tools/dev/audit.gd").new()
		eyes._scene = w
		eyes._look_round()
		var spots := []
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		# Round about the people and the markers, which is where he will be
		var from: Array = L.get_tree().get_nodes_in_group("npc").filter(func(n): return n.is_visible_in_tree()).map(func(n): return n.global_position)
		for m in w.markers.values():
			if is_instance_valid(m) and m is Node3D:
				from.append((m as Node3D).global_position)
		for tries in 6000:
			if spots.size() >= PLACES:
				break
			var c: Vector3 = from[rng.randi() % from.size()] + Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 3.0, c - Vector3.UP * 6.0, 1))
			if hit.is_empty() or hit["normal"].y < 0.8 or absf(hit["position"].y - Terrain.height_at(c.x, c.z)) > 1.0:
				continue
			var stand: Vector3 = hit["position"]
			if Terrain.water_level > stand.y:
				continue
			if eyes._solid(stand + Vector3.UP * 1.05, 0.42, 1.6, []) != "":
				continue
			# With something in reach of his back
			var near := false
			for i in 8:
				var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0)
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(stand + Vector3.UP * 1.4, stand + Vector3.UP * 1.4 + d * 3.0, 1)).is_empty():
					near = true
			if near:
				spots.append(stand)
		var inside := {}
		var hidden := {}
		var looks := 0
		for s: Vector3 in spots:
			for k in TURNS:
				p.respawn(s + Vector3.UP * 0.05, 0.0)
				p.global_position = s + Vector3.UP * 0.05
				p.yaw = k * TAU / TURNS
				p.pitch = -0.12
				for i in 28:
					await L.get_tree().physics_frame
				await L.get_tree().process_frame
				looks += 1
				var cam := p.camera.global_position
				var at := p.global_position
				if at.distance_to(s) > 1.5:
					continue
				var shut: String = eyes._within(cam, p)
				if shut != "":
					_count(inside, shut, at, cam)
					continue
				var head := at + Vector3.UP * 1.5
				for m: MeshInstance3D in eyes._near((cam + head) * 0.5, cam.distance_to(head) * 0.5, p):
					if m.get_parent() is Humanoid or (m.global_transform * m.get_aabb()).size.length() < 1.6:
						continue
					var t: TriangleMesh = eyes._shape_of(m)
					var inv := m.global_transform.affine_inverse()
					if t and not t.intersect_segment(inv * cam, inv * head).is_empty() and not t.intersect_segment(inv * cam, inv * (at + Vector3.UP * 0.9)).is_empty():
						_count(hidden, "%s %s %s" % [eyes._name(m.get_parent()).get_slice(" at ", 0), m.name if not String(m.name).begins_with("@") else "", (m.global_transform * m.get_aabb()).size.snapped(Vector3.ONE * 0.1)], at, cam)
						break
		for g in [["inside", inside], ["behind", hidden]]:
			for k in g[1]:
				print("AUDIT|%s|camera|%s|%s|%d times, Jax at %s, camera at %s" % [id, g[0], k, g[1][k][0], g[1][k][1].snapped(Vector3.ONE * 0.1), g[1][k][2].snapped(Vector3.ONE * 0.1)])
		print("AUDITED %s camera: %d looks from %d places, inside something %d, something in the way %d" % [id, looks, spots.size(),
			inside.values().reduce(func(a, b): return a + b[0], 0), hidden.values().reduce(func(a, b): return a + b[0], 0)])
		eyes.free()

func _count(into: Dictionary, what: String, at: Vector3, cam: Vector3) -> void:
	if not into.has(what):
		into[what] = [0, at, cam]
	into[what][0] += 1
