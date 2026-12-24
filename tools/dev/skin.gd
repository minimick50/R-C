extends RefCounted
## Is the solid part of a thing as big as the thing looks? Takes points all over the upright sides of everything that stands still,
## at the height of somebody walking by, and sees whether there is anything solid close behind each.
## Run through _look.gd (CC_TEST=script, CC_WORLD=...). One line for each kind of thing that is hollow in places, starting AUDIT|.

const DEEP := 0.42          # how far one may sink in before it shows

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
		var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
		var eyes: Node = load("res://tools/dev/audit.gd").new()
		eyes._scene = w
		eyes._look_round()
		var kinds := {}
		var ball := SphereShape3D.new()
		ball.radius = DEEP
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = ball
		q.collision_mask = 1
		for g in eyes._walls:
			var m: MeshInstance3D = g[1]
			var box: AABB = g[0]
			if box.size.y < 0.9 or maxf(box.size.x, box.size.z) < 1.1 or _moves(m, w):
				continue
			var f := m.mesh.get_faces()
			var what: String = ("(minded) " if Tidy._minded(m, w) else "") + m.mesh.resource_path.get_file().get_slice(".", 0) if m.mesh.resource_path != "" else eyes._name(m.get_parent()).get_slice(" at ", 0) + " " + m.mesh.get_class()
			var n := f.size() / 3
			var got := 0
			for k in 160:
				if got >= 14 or n == 0:
					break
				var t := ((k * 7919 + 13) % n) * 3
				var p := m.global_transform * ((f[t] + f[t + 1] + f[t + 2]) / 3.0)
				var side := (m.global_basis * (f[t + 2] - f[t]).cross(f[t + 1] - f[t])).normalized()
				if absf(side.y) > 0.6:
					continue
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + side * 0.6 + Vector3.UP * 0.3, p + side * 0.6 - Vector3.UP * 2.2, 1))
				if hit.is_empty() or hit["normal"].y < 0.7:
					continue
				if hit["position"].y - Terrain.height_at(hit["position"].x, hit["position"].z) > 1.3:
					continue                 # a roof
				var up: float = p.y - hit["position"].y
				if up < 0.55 or up > 1.8:
					continue
				got += 1
				if not kinds.has(what):
					kinds[what] = [0, 0, Vector3.ZERO, {}]
				kinds[what][1] += 1
				q.transform.origin = p - side * 0.05
				if space.intersect_shape(q, 1).is_empty():
					kinds[what][0] += 1
					kinds[what][2] = p
					kinds[what][3][m] = true
		for k in kinds:
			var g: Array = kinds[k]
			if g[0] >= 4 and float(g[0]) / g[1] > 0.3:
				print("AUDIT|%s|skin|%s|%d of %d points hollow, on %d of them|%s" % [id, k, g[0], g[1], g[3].size(), g[2].snapped(Vector3.ONE * 0.1)])
		print("AUDITED %s skin: %d kinds of thing" % [id, kinds.size()])
		eyes.free()

func _moves(n: Node, w: Node) -> bool:
	while n and n != w:
		if n is CharacterBody3D or n is AnimatableBody3D or n is NPC or n is Pickup or n is Humanoid or n.is_in_group("boss") or n is Interactable:
			return true
		n = n.get_parent()
	return false
