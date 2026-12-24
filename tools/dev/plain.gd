extends RefCounted
## Where the plainest things are: large boxes, cylinders and balls with nothing on them, worst first.
## CC_WORLD: which world. Prints AUDIT|world|plain|size|where|what it is part of.
func run(L) -> void:
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 3.0, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var found := {}
	for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or m.mesh.get_surface_count() != 1:
			continue
		var faces := 0
		if m.mesh is PrimitiveMesh:
			faces = 12
		elif m.mesh is ArrayMesh:
			faces = (m.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		if faces == 0 or faces > 120:
			continue
		var s := m.mesh.get_aabb().size * m.global_basis.get_scale()
		var sides := [s.x * s.y, s.y * s.z, s.x * s.z]
		sides.sort()
		# the side of it that somebody standing next to it looks at
		var side: float = maxf(s.x, s.z) * s.y
		if side < 3.0 or side > 900.0 or s.y < 0.5:
			continue
		var at := m.global_position
		var g := Terrain.height_at(at.x, at.z)
		if at.y + s.y < g or at.y - s.y * 0.5 > g + 9.0:
			continue
		var mt = m.material_override if m.material_override else m.mesh.surface_get_material(0)
		if mt is StandardMaterial3D and ((mt as StandardMaterial3D).transparency != 0 or (mt as StandardMaterial3D).emission_enabled):
			continue
		var key := "%d,%d" % [roundi(at.x / 5.0), roundi(at.z / 5.0)]
		var own: Node = m
		while own.get_parent() and own.get_parent() != w:
			own = own.get_parent()
		if not found.has(key):
			found[key] = [0.0, at, 0, String(own.name), s]
		found[key][0] += side
		found[key][2] += 1
	var list := found.values()
	list.sort_custom(func(a, b): return a[0] > b[0])
	for f in list.slice(0, 14):
		print("AUDIT|%s|plain|%.0f sq m in %d|%s|%s %s" % [id, f[0], f[2], str((f[1] as Vector3).snapped(Vector3.ONE * 0.1)), f[3], str((f[4] as Vector3).snapped(Vector3.ONE * 0.1))])
	print("AUDITED %s %d plain" % [id, found.size()])
