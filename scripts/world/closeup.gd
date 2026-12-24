class_name Closeup
extends RefCounted
## Detail for the places that are seen from a step away: the inside of the Archive and the Gauntlet's stands on Halcyon, the
## Builders' vault on Tessaly, and Seren's floating islands. Also the sky rails on Halcyon and Seren, which do nothing at all
## until Jax comes back with the Spark Boots from Jubilee.

static func _quiet(m: GeometryInstance3D, reach := 45.0) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = reach

## Many coloured copies of one mesh in a single batch.
static func batch(parent: Node3D, mesh: Mesh, spots: Array, colors: Array, rough := 0.7, reach := 60.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	mi.material_override = m
	mi.visibility_range_end = reach
	parent.add_child(mi)
	return mi

# ------------------------------------------------------------------ the Archive
static func archive(parent: Node3D, c: Vector3, door: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	var gold := Skyport.m_gold()
	var wood := Build.mat(Color(0.36, 0.22, 0.14), 0.6, 0.0, 0.0, "planks")
	# Real books on every shelf, no two the same thickness
	var books := []
	var spines := []
	var inks := [Color(0.5, 0.14, 0.13), Color(0.13, 0.27, 0.42), Color(0.16, 0.36, 0.25), Color(0.62, 0.46, 0.2), Color(0.36, 0.2, 0.4),
		Color(0.78, 0.72, 0.6)]
	for i in 14:
		var a := (i + 0.5) * TAU / 14.0
		if absf(angle_difference(a, door)) < 0.5:
			continue
		var at := c + Vector3(sin(a) * 10.05, 0, cos(a) * 10.05)
		var side := Vector3(cos(a), 0, -sin(a))
		for shelf in 4:
			var x := -1.05
			while x < 1.05:
				var w := rng.randf_range(0.05, 0.13)
				var h := rng.randf_range(0.5, 0.86)
				if rng.randf() < 0.9:
					var lean := rng.randf_range(-0.1, 0.1) if rng.randf() < 0.2 else 0.0
					books.append(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, lean) * Basis().scaled(Vector3(w, h, 0.36)),
						at + side * (x + w * 0.5) + Vector3(0, 0.72 + shelf * 1.05 + h * 0.5 - 0.02, 0)))
					spines.append((inks[rng.randi() % 6] as Color) * rng.randf_range(0.75, 1.25))
				x += w + 0.008
		# A brass lamp over each case, and a rolling ladder on every third
		var lamp := Build.sphere(parent, 0.13, Build.glow(Color(1.0, 0.82, 0.5), 3.0), at + Vector3(-sin(a) * 0.35, 4.95, -cos(a) * 0.35), Vector3.ONE, 10)
		_quiet(lamp)
		_quiet(Build.box(parent, Vector3(2.5, 0.16, 1.0), gold, c + Vector3(sin(a) * 10.5, 4.58, cos(a) * 10.5), Vector3(0, rad_to_deg(a), 0)))
		if i % 3 == 0:
			var lad := Build.pivot(parent, at + Vector3(-sin(a) * 0.5, 0, -cos(a) * 0.5) + side * 0.4, Vector3(0, rad_to_deg(a), 0))
			lad.rotation.x = -0.1
			for s in [-0.24, 0.24]:
				_quiet(Build.box(lad, Vector3(0.06, 4.4, 0.08), wood, Vector3(s, 2.2, 0)))
			for k in 10:
				_quiet(Build.box(lad, Vector3(0.46, 0.05, 0.07), wood, Vector3(0, 0.4 + k * 0.42, 0)))
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	batch(parent, bm, books, spines, 0.75, 55.0)
	# The gallery round the wall above, with its own rail
	_quiet(Build.torus(parent, 9.7, 11.6, wood, c + Vector3(0, 5.35, 0)), 70.0)
	for k in 28:
		var a := k * TAU / 28.0
		_quiet(Build.cyl(parent, 0.035, 0.9, gold, c + Vector3(sin(a) * 9.75, 5.95, cos(a) * 9.75), Vector3.ZERO, 0.035, 8), 50.0)
	_quiet(Build.torus(parent, 9.7, 9.82, gold, c + Vector3(0, 6.4, 0)), 70.0)
	# An orrery hung from the dome
	var o := Build.pivot(parent, c + Vector3(0, 10.2, 0))
	_quiet(Build.cyl(o, 0.05, 3.4, gold, Vector3(0, 1.8, 0), Vector3.ZERO, 0.05, 8), 90.0)
	_quiet(Build.sphere(o, 0.6, Build.glow(Color(1.0, 0.78, 0.4), 2.6), Vector3.ZERO, Vector3.ONE, 18), 90.0)
	for k in 5:
		var r := 1.3 + k * 0.72
		_quiet(Build.torus(o, r - 0.025, r + 0.025, gold, Vector3.ZERO, Vector3(k * 7.0 - 14.0, 0, k * 5.0)), 90.0)
		var a := k * 2.3
		_quiet(Build.sphere(o, 0.16 + 0.05 * (k % 3), Build.mat([Color(0.3, 0.65, 0.4), Color(0.86, 0.6, 0.5), Color(0.75, 0.88, 1.0),
			Color(0.85, 0.55, 0.3), Color(0.6, 0.45, 0.8)][k], 0.35, 0.1), Vector3(cos(a) * r, 0, sin(a) * r), Vector3.ONE, 14), 90.0)
	var turn := o.create_tween().set_loops()
	turn.tween_property(o, "rotation:y", TAU, 60.0).as_relative()
	# Two reading desks, left in a hurry
	for s in [-1.0, 1.0]:
		var a: float = door + s * 1.35
		var d := StaticBody3D.new()
		parent.add_child(d)
		d.position = c + Vector3(sin(a) * 7.9, 0, cos(a) * 7.9)
		d.rotation.y = a
		Build.collider_box(d, Vector3(2.4, 1.0, 1.1), Vector3(0, 0.5, 0))
		Build.box(d, Vector3(2.4, 0.1, 1.1), wood, Vector3(0, 0.95, 0))
		for x in [-1.05, 1.05]:
			Build.box(d, Vector3(0.12, 0.92, 0.9), wood, Vector3(x, 0.46, 0))
		_quiet(Build.cyl(d, 0.1, 0.04, gold, Vector3(0.8, 1.02, 0.2)))
		_quiet(Build.cyl(d, 0.02, 0.42, gold, Vector3(0.8, 1.22, 0.2), Vector3.ZERO, 0.02, 6))
		_quiet(Build.cyl(d, 0.2, 0.14, Build.glow(Color(0.45, 0.95, 0.65), 1.6), Vector3(0.8, 1.45, 0.2), Vector3.ZERO, 0.1, 14))
		var l := Build.light(d, Vector3(0.8, 1.7, 0.2), Color(1.0, 0.82, 0.55), 1.1, 5.0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 30.0
		for k in 7:
			_quiet(Build.box(d, Vector3(0.3, 0.012, 0.4), Build.mat(Color(0.94, 0.9, 0.78), 0.9),
				Vector3(rng.randf_range(-0.9, 0.5), 1.01 + k * 0.006, rng.randf_range(-0.35, 0.35)),
				Vector3(0, rng.randf_range(-40, 40), 0)))
		for k in 4:
			_quiet(Build.box(d, Vector3(0.36, 0.09, 0.48), Build.mat(inks[(k + 2) % 6], 0.7), Vector3(-0.85, 1.05 + k * 0.095, -0.2),
				Vector3(0, rng.randf_range(-14, 14), 0)))
	# Inlaid rays across the floor, like a compass
	for k in 16:
		var a := k * TAU / 16.0
		var long := 2.4 if k % 4 == 0 else 1.4
		_quiet(Build.box(parent, Vector3(0.1, 0.02, long), gold, c + Vector3(sin(a) * (6.6 - long * 0.5), 0.07,
			cos(a) * (6.6 - long * 0.5)), Vector3(0, rad_to_deg(a), 0)))

# ------------------------------------------------------------------ the Gauntlet
static func arena(parent: Node3D, c: Vector3, bridge: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 502
	# A crowd in the stands, dressed for a night out
	var bodies := []
	var heads := []
	var tops := []
	var skins := []
	for i in 9:
		for step in 3:
			for k in 3:
				if rng.randf() < 0.2:
					continue
				var a := bridge + PI + (i - 4) * 0.22 + (k - 1) * 0.064
				var r := 16.1 + step * 1.3
				var at := c + Vector3(sin(a) * r, 0.8 + step * 0.8, cos(a) * r)
				bodies.append(Transform3D(Basis(Vector3.UP, a), at + Vector3(0, 0.42, 0)))
				heads.append(Transform3D(Basis(), at + Vector3(rng.randf_range(-0.05, 0.05), 1.0, 0)))
				tops.append(Color.from_hsv(rng.randf(), rng.randf_range(0.4, 0.75), rng.randf_range(0.5, 0.9)))
				skins.append([Color(0.86, 0.68, 0.55), Color(0.55, 0.38, 0.28), Color(0.35, 0.24, 0.2), Color(0.3, 0.55, 0.75),
					Color(0.5, 0.7, 0.45)][rng.randi() % 5])
	var cap := CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = 0.95
	cap.radial_segments = 10
	cap.rings = 3
	var ball := SphereMesh.new()
	ball.radius = 0.19
	ball.height = 0.4
	ball.radial_segments = 12
	ball.rings = 6
	var b1 := batch(parent, cap, bodies, tops, 0.85, 120.0)
	var b2 := batch(parent, ball, heads, skins, 0.7, 120.0)
	for m in [b1, b2]:
		var tw: Tween = m.create_tween().set_loops()
		tw.tween_property(m, "position:y", 0.07, 0.42).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_SINE)
	# Pennants between the light towers, and speakers at their feet
	var flags := []
	var cloth := []
	for k in 4:
		var a0 := k * TAU / 4.0 + 0.4
		var a1 := a0 + TAU / 4.0
		var p0 := c + Vector3(sin(a0) * 18.5, 8.2, cos(a0) * 18.5)
		var p1 := c + Vector3(sin(a1) * 18.5, 8.2, cos(a1) * 18.5)
		for j in 18:
			var q := (j + 0.5) / 18.0
			flags.append(Transform3D(Basis(Vector3.UP, atan2(p1.x - p0.x, p1.z - p0.z) + PI * 0.5), p0.lerp(p1, q) - Vector3(0, 4.0 * q * (1.0 - q) * 1.6, 0)))
			cloth.append([Color(1.0, 0.3, 0.6), Color(1.0, 0.8, 0.4), Color(0.4, 0.85, 1.0)][j % 3])
		var sp := c + Vector3(sin(a0) * 17.6, 0, cos(a0) * 17.6)
		for s in 2:
			var box := Build.box(parent, Vector3(1.1, 1.0, 0.8), Skyport.m_dark(), sp + Vector3(0, 0.5 + s * 1.0, 0), Vector3(0, rad_to_deg(a0), 0))
			_quiet(Build.cyl(box, 0.36, 0.06, Skyport.m_steel(), Vector3(0, 0, -0.41), Vector3(90, 0, 0)))
			_quiet(Build.torus(box, 0.36, 0.41, Build.glow(Color(1.0, 0.35, 0.6), 2.2), Vector3(0, 0, -0.44), Vector3(90, 0, 0)))
	var pm := PrismMesh.new()
	pm.size = Vector3(0.6, -0.75, 0.02)
	batch(parent, pm, flags, cloth, 0.9, 120.0)
	# Painted rings and hazard ticks on the fighting floor
	for r in [4.0, 9.0]:
		_quiet(Build.torus(parent, r, r + 0.16, Build.mat(Color(0.85, 0.75, 0.85), 0.7), c + Vector3(0, 0.02, 0)), 80.0)
	for k in 24:
		var a := k * TAU / 24.0
		_quiet(Build.box(parent, Vector3(0.3, 0.02, 1.1), Build.mat(Color(0.95, 0.75, 0.3), 0.7),
			c + Vector3(sin(a) * 12.8, 0.075, cos(a) * 12.8), Vector3(0, rad_to_deg(a), 0)), 60.0)

# ------------------------------------------------------------------ the Vault
static func vault(parent: Node3D, at: Callable) -> void:
	var gold := Glacier.m_gold()
	var dark := Build.mat(Color(0.2, 0.23, 0.31), 0.55, 0.2, 0.0, "masonry")
	var pale := Build.mat(Color(0.46, 0.5, 0.62), 0.7, 0.05, 0.0, "masonry")
	var glyph := Build.glow(Color(0.45, 0.8, 1.0), 2.4)
	# The hall: ribs across the ceiling, a runner of inlaid stone, and the makers' faces between the columns
	for k in 5:
		var z := 66.0 - k * 12.0
		for s in [-1.0, 1.0]:
			Build.box(parent, Vector3(5.0, 1.1, 1.2), dark, at.call(8.4 * s, z, 13.6), Vector3(0, 0, 38.0 * s))
			_quiet(Build.box(parent, Vector3(2.1, 0.5, 2.1), pale, at.call(10.4 * s, z, 0.25)), 90.0)
			_quiet(Build.box(parent, Vector3(2.0, 0.6, 2.0), gold, at.call(10.4 * s, z, 12.2)), 90.0)
		Build.box(parent, Vector3(13.6, 1.1, 1.2), dark, at.call(0, z, 15.0))
		# A hanging lamp from each rib
		_quiet(Build.cyl(parent, 0.03, 4.6, gold, at.call(0, z, 12.2), Vector3.ZERO, 0.03, 6), 90.0)
		_quiet(Build.torus(parent, 0.7, 0.8, gold, at.call(0, z, 9.9)), 90.0)
		_quiet(Build.sphere(parent, 0.36, Build.glow(Color(0.65, 0.9, 1.0), 3.2), at.call(0, z, 9.7), Vector3(1, 1.3, 1), 14), 90.0)
	for k in 26:
		var z := 70.0 - k * 2.2
		_quiet(Build.box(parent, Vector3(4.2, 0.03, 1.9), pale if k % 2 == 0 else dark, at.call(0, z, 0.02)), 70.0)
		for s in [-1.0, 1.0]:
			_quiet(Build.box(parent, Vector3(0.14, 0.04, 1.9), gold, at.call(2.3 * s, z, 0.025)), 70.0)
	for k in 4:
		for s in [-1.0, 1.0]:
			var face := Models.place(parent, "dress/ruin_head", at.call(10.7 * s, 60.0 - k * 12.0, 1.0), -90.0 * s, 1.15,
				{"masonry": Color(0.36, 0.4, 0.52), "stone": Color(0.5, 0.55, 0.68), "plain_green": Color(0.85, 0.93, 1.0)},
				{"shadow": false})
			for g in Surf.meshes(face):
				(g as GeometryInstance3D).visibility_range_end = 60.0
	# The Warden's ring: carved arcs in the floor, and cold fires round the edge
	var ac: Vector3 = at.call(0, -8.0, 0.0)
	for k in 32:
		var a := k * TAU / 32.0
		var r := 9.2 if k % 2 == 0 else 12.4
		_quiet(Build.box(parent, Vector3(0.16, 0.03, 2.2 if k % 2 == 0 else 1.2), glyph if k % 4 == 0 else gold,
			ac + Vector3(sin(a) * r, 0.1, cos(a) * r), Vector3(0, rad_to_deg(a), 0)), 70.0)
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		var p := ac + Vector3(sin(a) * 15.6, 0, cos(a) * 15.6)
		_quiet(Build.cyl(parent, 0.5, 0.9, pale, p + Vector3(0, 0.45, 0), Vector3.ZERO, 0.3, 10), 90.0)
		_quiet(Build.cyl(parent, 0.4, 0.3, gold, p + Vector3(0, 1.05, 0), Vector3.ZERO, 0.62, 14), 90.0)
		_quiet(Build.cyl(parent, 0.42, 1.1, Build.glow(Color(0.5, 0.85, 1.0, 0.7), 3.2), p + Vector3(0, 1.7, 0), Vector3.ZERO, 0.02, 9), 90.0)
	# The star chamber: a map of every lane across the back walls, and crystals grown up through the floor
	var rng := RandomNumberGenerator.new()
	rng.seed = 503
	for s in [-1.0, 1.0]:
		var last := Vector3.INF
		for k in 16:
			var p: Vector3 = at.call(22.3 * s, -34.0 - k * 2.6, 5.0 + 4.5 * sin(k * 1.3 + s))
			_quiet(Build.sphere(parent, rng.randf_range(0.16, 0.34), Build.glow(Color(0.85, 0.75, 1.0), 3.5), p, Vector3.ONE, 8), 90.0)
			if last != Vector3.INF:
				var d := p - last
				var line := Build.cyl(parent, 0.035, d.length(), Build.glow(Color(0.6, 0.5, 1.0), 2.0), (p + last) * 0.5, Vector3.ZERO, 0.035, 5)
				line.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
				_quiet(line, 90.0)
			last = p
		for k in 5:
			Models.place(parent, "dress/crystals", at.call((13.0 + rng.randf() * 7.0) * s, -36.0 - k * 8.0, -0.1), rng.randf() * 360.0,
				rng.randf_range(0.8, 2.0), {"glow_cool": Color(0.72, 0.55, 1.0), "rock": Color(0.3, 0.32, 0.42)}, {"shadow": false})
	for k in 40:
		# Icicles along the hall's ceiling
		var ice := Build.cyl(parent, 0.02, rng.randf_range(0.6, 2.2), Build.glow(Color(0.6, 0.85, 1.0, 0.85), 0.7),
			at.call(rng.randf_range(-10.5, 10.5), rng.randf_range(15.0, 70.0), 15.2), Vector3.ZERO, rng.randf_range(0.1, 0.22), 6)
		_quiet(ice, 60.0)

# ------------------------------------------------------------------ Seren
static func seren(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 504
	var stone := Garden.m_porcelain()
	var stones := []
	var tints := []
	var leaves := []
	var greens := []
	for isle in Garden.ISLES:
		var c: Vector2 = isle[1]
		var r: float = isle[2]
		# Vines trailing over the edge, and small rocks that never quite fell
		for k in int(r * 2.2):
			var a := k * TAU / int(r * 2.2) + rng.randf_range(-0.05, 0.05)
			# The lip of the cliff is the last place outwards that is still near the island's own height
			var edge := r + 5.0
			while edge > r - 6.0 and Garden.height_at(c.x + cos(a) * edge, c.y + sin(a) * edge) < float(isle[3]) - 3.0:
				edge -= 0.4
			var p := c + Vector2(cos(a), sin(a)) * edge
			var y := Garden.height_at(p.x, p.y) + 0.2
			var long := rng.randf_range(1.5, 6.5)
			for j in int(long / 0.5):
				var q := j * 0.5
				leaves.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU,
					rng.randf())).scaled(Vector3.ONE * rng.randf_range(1.0, 2.1)),
					Vector3(p.x + cos(a) * (1.5 + sin(q) * 0.25), y - q, p.y + sin(a) * (1.5 + sin(q) * 0.25))))
				greens.append(Color(0.2, 0.55, 0.42).lerp(Color(0.5, 0.8, 0.45), rng.randf()) if rng.randf() < 0.86 else Color(1.0, 0.7, 0.8))
		for k in int(4 + r * 0.25):
			var a := rng.randf() * TAU
			var d := r + rng.randf_range(3.0, 11.0)
			stones.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3(1.0, 0.7,
				1.2) * rng.randf_range(0.4, 1.9)), Vector3(c.x + cos(a) * d, float(isle[3]) + rng.randf_range(-9.0, 2.5),
				c.y + sin(a) * d)))
			tints.append(Color(0.78, 0.77, 0.82) * rng.randf_range(0.8, 1.1))
		if r < 10.0:
			continue
		# A pool with lilies on each of the bigger islands, wherever there is room off the paths
		for tries in 30:
			var a := rng.randf() * TAU
			var p := c + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.45, 0.75)
			if Garden.path_distance(p) < 6.0 or Garden.in_flat(p, 2.5):
				continue
			var y := Garden.height_at(p.x, p.y)
			var flat := true
			for j in 6:
				if absf(Garden.height_at(p.x + cos(j * 1.05) * 2.6, p.y + sin(j * 1.05) * 2.6) - y) > 0.35:
					flat = false
			if not flat:
				continue
			var at := Vector3(p.x, y, p.y)
			for j in 14:
				var b := j * TAU / 14.0
				_quiet(Build.box(parent, Vector3(1.05, 0.34, 0.5), stone, at + Vector3(sin(b) * 2.35, 0.1, cos(b) * 2.35),
					Vector3(rng.randf_range(-4, 4), rad_to_deg(b), 0)), 80.0)
			_quiet(Build.cyl(parent, 2.2, 0.06, Build.mat(Color(0.25, 0.7, 0.75, 0.75), 0.04, 0.2), at + Vector3(0, 0.12, 0), Vector3.ZERO, 2.2, 30), 80.0)
			for j in 7:
				var b := rng.randf() * TAU
				var q := rng.randf_range(0.4, 1.8)
				var lily := at + Vector3(cos(b) * q, 0.17, sin(b) * q)
				_quiet(Build.cyl(parent, rng.randf_range(0.18, 0.34), 0.02, Garden.m_leaf(Color(0.25, 0.6, 0.4)), lily, Vector3.ZERO, -1.0, 12))
				if j % 2 == 0:
					_quiet(Build.sphere(parent, 0.1, Build.glow(Color(1.0, 0.75, 0.85), 1.6), lily + Vector3(0, 0.09, 0), Vector3(1, 0.8, 1), 10))
			Garden.blooms(parent, at + Vector3(2.9, 0, 0.6), 0.9, rng)
			Garden.blooms(parent, at + Vector3(-2.2, 0, -2.0), 0.8, rng)
			break
	Foliage.scatter(parent, Foliage.plant("rock_bare"), stones, Foliage.make_material(0.0, 0.0), tints, false, 420.0)
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.62, 0.62)
	Foliage.scatter(parent, leaf, leaves, Foliage.make_material(0.0, 0.0), greens, false)

# ------------------------------------------------------------------ rails in the sky
static func halcyon_rails(parent: Node3D) -> void:
	var p := func(id: String, a: float, out: float, lift: float) -> Vector3:
		var m: Array = Skyport.MESAS[id]
		return Vector3((m[0] as Vector2).x + sin(a) * (float(m[1]) + out), float(m[2]) + lift, (m[0] as Vector2).y + cos(a) * (float(m[1]) + out))
	# From the promenade's rim out round the edge of the city to the depot, and back over the top to the Archive
	var one := [p.call("prom", 1.1, -2.0, 1.0), p.call("prom", 1.1, 9.0, 4.0), Vector3(66, 31, 40), Vector3(92, 32, 20),
		Vector3(112, 26, -6), Vector3(112, 19, -24), p.call("depot", 1.2, -4.0, 1.4)]
	var two := [p.call("depot", -2.2, -3.0, 1.0), Vector3(58, 24, -70), Vector3(20, 33, -76), Vector3(-24, 40, -66), Vector3(-56, 38, -50),
		p.call("archive", 1.9, -3.0, 1.4)]
	var three := [p.call("archive", -0.4, -3.0, 1.0), Vector3(-104, 37, 4), Vector3(-108, 34, 34), Vector3(-98, 28, 58), p.call("arena", -1.2, -2.5, 1.4)]
	for r in [one, two, three]:
		GrindRail.make(parent, r, {"speed": 21.0, "color": Color(1.0, 0.75, 0.4), "posts": false})

static func seren_rails(parent: Node3D) -> void:
	var g := func(x: float, z: float, lift: float) -> Vector3: return Garden.point(x, z, lift)
	var one := [g.call(-114, 142, 1.0), Vector3(-98, 19, 156), Vector3(-66, 22, 164), Vector3(-30, 23, 162), g.call(2, 156, 1.2)]
	var two := [g.call(-22, 108, 1.0), Vector3(0, 20, 84), Vector3(14, 19, 64), g.call(30, 48, 1.2)]
	var three := [g.call(20, 0, 1.0), Vector3(-8, 17, -34), Vector3(-26, 20, -66), g.call(-40, -98, 1.2)]
	for r in [one, two, three]:
		GrindRail.make(parent, r, {"speed": 20.0, "color": Color(0.45, 1.0, 0.85), "posts": false})
