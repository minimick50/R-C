class_name Cottage
extends RefCounted
## Dresses a plain house box as a cottage: a tiled roof with deep eaves, a timber frame, a door with a porch and a
## lantern, shuttered windows with flower boxes, a chimney, and ivy up one corner. Decoration only: the house it is
## given keeps its own collision. The front faces +Z.

static func _quiet(m: MeshInstance3D) -> MeshInstance3D:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 65.0
	return m

## size: the walls. base: how high the walls start. style: roof kind ("tiles", "slate", "thatch"), chimney and flowers on or off.
static func dress(b: Node3D, size: Vector3, roof: Color, base := 0.3, style := {}) -> void:
	b.add_to_group("house")
	var seed_ := absi(hash(b.position)) % 1000
	var wood: Material = Build.mat(Color(0.34, 0.22, 0.13), 0.85, 0.0, 0.0, "planks_dark")
	var high := size.y + base
	var along_x := size.x >= size.z
	_roof(b, size, high, roof, along_x, style.get("roof", "tiles"))
	# Timber frame: posts, rails and a brace in every bay
	for side in 4:
		var wide: float = size.x if side % 2 == 0 else size.z
		var deep: float = size.z if side % 2 == 0 else size.x
		var f := Build.pivot(b, Vector3.ZERO, Vector3(0, side * 90.0, 0))
		var z := deep * 0.5 + 0.03
		Build.box(f, Vector3(wide + 0.34, 0.26, 0.16), wood, Vector3(0, base + 0.42, z))
		Build.box(f, Vector3(wide + 0.34, 0.26, 0.16), wood, Vector3(0, high - 0.1, z))
		Build.box(f, Vector3(0.36, size.y + 0.04, 0.36), wood, Vector3(-wide * 0.5, base + size.y * 0.5, deep * 0.5))
		if side == 0:
			continue
		var bays := maxi(2, int(round(wide / 2.6)))
		var bw := wide / bays
		for k in range(1, bays):
			Build.box(f, Vector3(0.2, size.y - 0.4, 0.12), wood, Vector3(-wide * 0.5 + k * bw, base + size.y * 0.5, z))
		for k in bays:
			var x := -wide * 0.5 + (k + 0.5) * bw
			if (k + seed_ + side) % 2 == 0:
				var run := Vector2(bw - 0.2, size.y - 0.85)
				Build.box(f, Vector3(0.17, run.length(), 0.1), wood, Vector3(x, base + size.y * 0.5 + 0.12, z - 0.01),
					Vector3(0, 0, rad_to_deg(atan2(run.x, run.y)) * (1.0 if k % 2 == 0 else -1.0)))
			else:
				_window(f, Vector3(x, base + size.y * 0.56, z), minf(bw * 0.42, 1.0), wood, roof, style.get("flowers", true), seed_ + k)
	# Front: door, porch, lantern and two windows
	var fz := size.z * 0.5 + 0.03
	b.set_meta("door", fz)
	var paint := Build.mat(roof.lerp(Color(0.15, 0.2, 0.25), 0.35), 0.5, 0.05, 0.0, "planks")
	Build.box(b, Vector3(1.75, 2.55, 0.16), wood, Vector3(0, 1.55, fz + 0.012))
	Build.box(b, Vector3(1.35, 2.3, 0.14), paint, Vector3(0, 1.48, fz + 0.06))
	for y in [0.95, 2.05]:
		_quiet(Build.box(b, Vector3(1.2, 0.09, 0.05), Structures.m_metal(), Vector3(0, y, fz + 0.15)))
	_quiet(Build.sphere(b, 0.07, Build.mat(Color(0.84, 0.62, 0.28), 0.3, 0.9), Vector3(0.48, 1.45, fz + 0.18), Vector3.ONE, 10))
	Build.box(b, Vector3(2.0, 0.24, 1.0), Structures.m_stone(), Vector3(0, 0.32, fz + 0.5))
	Build.box(b, Vector3(2.5, 0.22, 0.6), Structures.m_stone_dark(), Vector3(0, 0.1, fz + 1.05))
	# Something to stand on: level at the door, and an easy slope over the front of the steps
	if b is StaticBody3D:
		Build.collider_box(b, Vector3(2.0, 0.44, 0.9), Vector3(0, 0.22, fz + 0.45))
		Build.collider_box(b, Vector3(2.3, 0.2, 1.05), Vector3(0, 0.13, fz + 1.28), Vector3(26, 0, 0))
	if size.y >= 3.4 and style.get("porch", true):
		for sx in [-1, 1]:
			Build.box(b, Vector3(0.14, 1.0, 0.14), wood, Vector3(sx * 1.0, 2.62, fz + 0.4), Vector3(38, 0, 0))
			_quiet(Build.box(b, Vector3(1.35, 0.1, 1.25), Build.mat(roof, 0.7, 0.0, 0.0, style.get("roof", "tiles")),
				Vector3(sx * 0.6, 3.12, fz + 0.55), Vector3(0, 0, -sx * 24.0)))
	Build.box(b, Vector3(0.08, 0.08, 0.45), Structures.m_metal(), Vector3(1.25, 2.45, fz + 0.2))
	_quiet(Build.sphere(b, 0.16, Build.glow(Color(1.0, 0.78, 0.45), 2.4), Vector3(1.25, 2.2, fz + 0.4), Vector3(1, 1.25, 1), 12))
	for sx in [-1, 1]:
		_window(b, Vector3(sx * size.x * 0.32, base + size.y * 0.56, fz), minf(size.x * 0.12, 0.95), wood, roof, style.get("flowers", true), seed_ + sx)
	if style.get("chimney", true):
		var cx := size.x * 0.28 * (1.0 if seed_ % 2 == 0 else -1.0)
		var cz := -size.z * 0.18
		Build.box(b, Vector3(1.0, 3.6, 1.0), Build.mat(Color(0.6, 0.42, 0.34), 0.9, 0.0, 0.0, "bricks"), Vector3(cx, high + 1.3, cz))
		Build.box(b, Vector3(1.25, 0.25, 1.25), Structures.m_stone(), Vector3(cx, high + 3.1, cz))
		for k in 2:
			Build.cyl(b, 0.19, 0.55, Build.mat(Color(0.72, 0.38, 0.26), 0.85), Vector3(cx - 0.22 + k * 0.44, high + 3.45, cz), Vector3.ZERO, 0.15, 12)
		if seed_ % 3 != 0:
			_smoke(b, Vector3(cx - 0.22, high + 3.8, cz))
	if style.get("flowers", true):
		var side_x := 1.0 if seed_ % 4 < 2 else -1.0
		for k in 4:
			var leaf := Foliage.single(b, "bush", Vector3(side_x * (size.x * 0.5 + 0.05), base + 0.3 + k * size.y * 0.24,
				size.z * 0.5 - 0.5 - k * 0.12), 0.62 - k * 0.09, k * 1.7, Color(0.75, 0.95, 0.7), 0.04)
			leaf.scale.x *= 0.45
			_quiet(leaf)

static func _roof(b: Node3D, size: Vector3, high: float, roof: Color, along_x: bool, kind: String, steep := 0.36) -> void:
	## Overlapping courses up two slopes, a ridge, barge boards, and a plastered gable at each end.
	var r := Build.pivot(b, Vector3(0, high, 0), Vector3(0, 0.0 if along_x else 90.0, 0))
	var long := (size.x if along_x else size.z) + 1.5
	var span := (size.z if along_x else size.x) + 1.7
	var rise := span * steep
	var slope := atan2(rise, span * 0.5)
	var run := sqrt(rise * rise + span * span * 0.25)
	var rows := maxi(4, int(run / 0.75))
	var wood: Material = Build.mat(Color(0.34, 0.22, 0.13), 0.85, 0.0, 0.0, "planks_dark")
	for s in [-1.0, 1.0]:
		for k in rows:
			var q := (k + 0.5) / rows
			var tone := roof.darkened(0.05 * ((k * 7) % 3)) if kind != "thatch" else roof
			Build.box(r, Vector3(long - 0.02 * (k % 2), 0.15, run / rows + 0.24), Build.mat(tone, 0.7, 0.0, 0.0, kind),
				Vector3(0, rise * q - 0.12, s * span * 0.5 * (1.0 - q)), Vector3(rad_to_deg(slope) * s - 4.0 * s, 0, 0))
		for e in [-1.0, 1.0]:
			Build.box(r, Vector3(0.14, 0.3, run + 0.2), wood, Vector3(e * long * 0.5, rise * 0.5 - 0.06, s * span * 0.25), Vector3(rad_to_deg(slope) * s, 0, 0))
	Build.cyl(r, 0.17, long + 0.12, Build.mat(roof.darkened(0.25), 0.7, 0.0, 0.0, "grain"), Vector3(0, rise + 0.02, 0), Vector3(0, 0, 90), -1.0, 12)
	# The gable ends, filled in under the slopes
	var inner := Build.prism(r, Vector3((size.x if along_x else size.z) - 0.04, rise * 0.86, span - 1.5),
		Build.mat(Color(0.85, 0.79, 0.66), 0.88, 0.0, 0.0, "plaster"), Vector3(0, rise * 0.4 - 0.1, 0))
	inner.rotation_degrees.y = 90.0
	inner.scale = Vector3((span - 1.5) / ((size.x if along_x else size.z) - 0.04), 1.0, ((size.x if along_x else size.z) - 0.04) / (span - 1.5))
	for e in [-1.0, 1.0]:
		var gx: float = e * ((size.x if along_x else size.z) * 0.5 + 0.02)
		Build.box(r, Vector3(0.12, rise * 0.8, 0.2), wood, Vector3(gx, rise * 0.4, 0))
		_quiet(Build.cyl(r, 0.34, 0.1, Surf.pane(Color(1.0, 0.8, 0.5), 0.9), Vector3(gx + e * 0.05, rise * 0.36, 0), Vector3(0, 0, 90), -1.0, 20))
		_quiet(Build.torus(r, 0.32, 0.42, wood, Vector3(gx + e * 0.08, rise * 0.36, 0), Vector3(0, 0, 90)))

static func _window(p: Node3D, at: Vector3, w: float, wood: Material, tint: Color, flowers: bool, k: int) -> void:
	var h := w * 1.05
	_quiet(Build.box(p, Vector3(w, h, 0.08), Surf.pane(Color(1.0, 0.82, 0.54), 1.1), at + Vector3(0, 0, 0.0)))
	for sx in [-1, 1]:
		_quiet(Build.box(p, Vector3(0.1, h + 0.16, 0.16), wood, at + Vector3(sx * w * 0.5, 0, 0.03)))
		_quiet(Build.box(p, Vector3(w * 0.42, h + 0.06, 0.07), Build.mat(tint.lerp(Color(0.2, 0.35, 0.4), 0.3), 0.6, 0.0, 0.0, "planks"),
			at + Vector3(sx * (w * 0.5 + w * 0.26), 0, 0.03), Vector3(0, sx * 9.0, 0)))
	for y in [-0.5, 0.5]:
		_quiet(Build.box(p, Vector3(w + 0.16, 0.1, 0.18), wood, at + Vector3(0, y * h, 0.04)))
	_quiet(Build.box(p, Vector3(0.05, h, 0.1), wood, at + Vector3(0, 0, 0.03)))
	_quiet(Build.box(p, Vector3(w, 0.05, 0.1), wood, at + Vector3(0, h * 0.08, 0.03)))
	if flowers:
		Build.box(p, Vector3(w * 1.2, 0.26, 0.34), wood, at + Vector3(0, -h * 0.5 - 0.2, 0.2))
		for i in 3:
			var f := Foliage.single(p, "flower", at + Vector3((i - 1) * w * 0.36, -h * 0.5 - 0.2, 0.22), 0.36, i * 2.0, Color.WHITE, 0.2)
			f.mesh = Foliage.plant("flower", [Color(1.0, 0.35, 0.4), Color(1.0, 0.8, 0.3), Color(0.75, 0.6, 1.0), Color(1.0, 0.65, 0.8)][absi(k + i) % 4])
			_quiet(f)

static func _smoke(b: Node3D, at: Vector3) -> void:
	var s := CPUParticles3D.new()
	s.amount = 9
	s.lifetime = 5.0
	s.preprocess = 5.0
	s.direction = Vector3(0.3, 1, 0.1)
	s.spread = 8.0
	s.gravity = Vector3(0.12, 0.1, 0)
	s.initial_velocity_min = 0.5
	s.initial_velocity_max = 0.8
	s.scale_amount_min = 0.7
	s.scale_amount_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0.25))
	c.add_point(Vector2(1, 1.0))
	s.scale_amount_curve = c
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.95, 0.95, 0.95, 0.0), Color(0.95, 0.95, 0.95, 0.32), Color(0.95, 0.95, 0.95, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	s.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	q.material = FX._puff_material()
	s.mesh = q
	s.position = at
	s.visibility_range_end = 70.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(s)

## Dresses a plain prefab box as a working station cabin: corner posts, ribbed panels, portholes, vents, pipes, and
## machinery on the roof. base is the height the walls start at. The front (+Z) is left clear for its door and sign.
static func module(b: Node3D, size: Vector3, base: float, accent: Color, warm := Color(1.0, 0.82, 0.55), roof := true) -> void:
	b.add_to_group("house")
	b.set_meta("detailed", true)
	var seed_ := absi(hash(size + b.global_position.round())) % 997
	var steel := Build.mat(Color(0.34, 0.36, 0.4), 0.45, 0.75)
	var dark := Build.mat(Color(0.14, 0.15, 0.17), 0.6, 0.3)
	var trim := Build.mat(accent, 0.5, 0.2, 0.0, "paint")
	var top := base + size.y
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Build.box(b, Vector3(0.43, size.y + 0.15, 0.43), trim, Vector3(sx * size.x * 0.5, base + size.y * 0.5, sz * size.z * 0.5))
	for side in range(1, 4):
		var wide: float = size.x if side == 2 else size.z
		var deep: float = size.z if side == 2 else size.x
		var f := Build.pivot(b, Vector3.ZERO, Vector3(0, side * 90.0, 0))
		var z := deep * 0.5 + 0.04
		var bays := maxi(2, int(round(wide / 2.2)))
		var bw := wide / bays
		for k in range(1, bays):
			_quiet(Build.box(f, Vector3(0.18, size.y - 0.2, 0.16), steel, Vector3(-wide * 0.5 + k * bw, base + size.y * 0.5, z)))
		for k in bays:
			var at := Vector3(-wide * 0.5 + (k + 0.5) * bw, base + size.y * 0.5, z)
			match (k + side + seed_) % 3:
				0:
					Models.place(f, "town/window_forge", at + Vector3(0, 0.1, -0.04), 0.0, 1.0, {"glow_cool": warm}, {"shadow": false})
				1:
					_quiet(Build.box(f, Vector3(bw * 0.62, 1.0, 0.1), dark, at + Vector3(0, -0.5, 0)))
					for j in 5:
						_quiet(Build.box(f, Vector3(bw * 0.58, 0.07, 0.14), steel, at + Vector3(0, -0.86 + j * 0.18, 0.03), Vector3(28, 0, 0)))
				2:
					_quiet(Build.box(f, Vector3(0.75, 0.95, 0.26), trim, at + Vector3(-0.1, -0.35, 0.08)))
					_quiet(Build.box(f, Vector3(0.14, 0.14, 0.05), Build.glow(Color(0.5, 1.0, 0.6), 2.0), at + Vector3(0.08, -0.1, 0.23)))
					_quiet(Build.cyl(f, 0.06, size.y * 0.5, steel, at + Vector3(-0.3, size.y * 0.22, 0.1), Vector3.ZERO, -1.0, 10))
	if not roof:
		return
	var ac := Build.pivot(b, Vector3(size.x * 0.2 * (1.0 if seed_ % 2 == 0 else -1.0), top + 0.3, -size.z * 0.12))
	Build.box(ac, Vector3(1.7, 0.85, 1.3), steel, Vector3(0, 0.42, 0))
	_quiet(Build.cyl(ac, 0.46, 0.14, dark, Vector3(0, 0.88, 0), Vector3.ZERO, -1.0, 20))
	for k in 3:
		_quiet(Build.box(ac, Vector3(0.86, 0.05, 0.12), steel, Vector3(0, 0.97, 0), Vector3(0, k * 60.0, 0)))
	Build.cyl(b, 0.12, size.x * 0.4, steel, Vector3(0, top + 0.5, size.z * 0.28), Vector3(0, 0, 90), -1.0, 12)
	Build.cyl(b, 0.05, 2.6, steel, Vector3(-size.x * 0.4, top + 1.5, -size.z * 0.35), Vector3.ZERO, 0.03, 8)
	_quiet(Build.sphere(b, 0.1, Build.glow(Color(1.0, 0.35, 0.28), 3.0), Vector3(-size.x * 0.4, top + 2.85, -size.z * 0.35), Vector3.ONE, 10))

## Dresses a desert house: roof parapet, timber beam ends, lattice windows, corner buttresses, water jars and a tiled band.
## A real sign: a framed board on two brackets with the name painted on it, never wider than its wall.
static func board(p: Node3D, text: String, at: Vector3, back: Color, kind: String, paint: Color, wall := 8.0) -> void:
	var w := minf(text.length() * 0.33 + 0.8, wall * 0.92)
	Build.box(p, Vector3(w, 0.86, 0.12), Build.mat(back, 0.7, 0.4 if kind == "metal" else 0.0, 0.0, kind), at)
	var rim := Build.mat(paint.darkened(0.25), 0.4, 0.5)
	for side in [-1, 1]:
		_quiet(Build.box(p, Vector3(w + 0.14, 0.09, 0.18), rim, at + Vector3(0, 0.44 * side, 0.01)))
		_quiet(Build.box(p, Vector3(0.09, 0.96, 0.18), rim, at + Vector3((w * 0.5 + 0.03) * side, 0, 0.01)))
		_quiet(Build.box(p, Vector3(0.1, 0.7, 0.1), rim, at + Vector3(w * 0.32 * side, -0.55, -0.053)))
	var l := Build.label(p, text, at + Vector3(0, 0, 0.075), paint, 96, false)
	l.outline_size = 10
	l.pixel_size *= minf(1.0, (w - 0.4) / maxf(text.length() * 0.32, 0.1))

static func adobe(b: Node3D, size: Vector3, accent: Color) -> void:
	b.add_to_group("house")
	var clay := Build.mat(Color(0.88, 0.72, 0.53), 0.9, 0.0, 0.0, "plaster")
	var wood := Build.mat(Color(0.4, 0.26, 0.15), 0.85, 0.0, 0.0, "planks_dark")
	var jar := Build.mat(Color(0.75, 0.42, 0.26), 0.7)
	var seed_ := absi(hash(size + b.position.round())) % 997
	for side in 4:
		var wide: float = size.x if side % 2 == 0 else size.z
		var deep: float = size.z if side % 2 == 0 else size.x
		var f := Build.pivot(b, Vector3.ZERO, Vector3(0, side * 90.0, 0))
		var z := deep * 0.5
		var teeth := maxi(3, int(wide / 1.1))
		for k in teeth:
			Build.box(f, Vector3(0.55, 0.42, 0.34), clay, Vector3(-wide * 0.5 + (k + 0.5) * wide / teeth, size.y + 0.36, z - 0.026))
		for k in maxi(3, int(wide / 1.4)):
			_quiet(Build.cyl(f, 0.09, 0.6, wood, Vector3(-wide * 0.5 + 0.6 + k * (wide - 1.2) / (maxi(3, int(wide / 1.4)) - 1),
				size.y - 0.5, z + 0.12), Vector3(90, 0, 0), -1.0, 10))
		_quiet(Build.box(f, Vector3(wide + 0.04, 0.3, 0.08), Build.mat(accent.lerp(Color(0.9, 0.85, 0.7), 0.25), 0.55, 0.0, 0.0, "tiles"),
			Vector3(0, 0.55, z + 0.02)))
		Build.box(f, Vector3(0.7, size.y * 0.75, 0.7), clay, Vector3(-wide * 0.5 + 0.05, size.y * 0.36, z - 0.05), Vector3(0, 0, 0))
		var corner := StaticBody3D.new()
		f.add_child(corner)
		Build.collider_box(corner, Vector3(0.7, size.y * 0.75, 0.7), Vector3(-wide * 0.5 + 0.05, size.y * 0.36, z - 0.05))
		if side == 0:
			continue
		var bays := maxi(1, int(wide / 3.2))
		for k in bays:
			var at := Vector3(-wide * 0.5 + (k + 0.5) * wide / bays, size.y * 0.55, z + 0.02)
			_quiet(Build.box(f, Vector3(0.95, 1.15, 0.1), Build.glow(Color(1.0, 0.78, 0.46), 0.9), at))
			_quiet(Build.box(f, Vector3(1.25, 0.16, 0.34), clay, at - Vector3(0, 0.66, -0.06)))
			_quiet(Build.box(f, Vector3(1.25, 0.14, 0.24), wood, at + Vector3(0, 0.64, 0.05)))
			for j in 4:
				_quiet(Build.box(f, Vector3(0.05, 1.15, 0.05), wood, at + Vector3(-0.36 + j * 0.24, 0, 0.07)))
			for j in 4:
				_quiet(Build.box(f, Vector3(0.95, 0.05, 0.05), wood, at + Vector3(0, -0.42 + j * 0.28, 0.08)))
	for k in 3:
		var s := 0.8 + 0.25 * ((k + seed_) % 3)
		var at := Vector3((1.0 if seed_ % 2 == 0 else -1.0) * (size.x * 0.5 - 0.3 - k * 0.55), 0, size.z * 0.5 + 0.45 + 0.2 * (k % 2))
		Build.sphere(b, 0.24 * s, jar, at + Vector3(0, 0.28 * s, 0), Vector3(1, 1.2, 1), 16)
		_quiet(Build.cyl(b, 0.1 * s, 0.16 * s, jar, at + Vector3(0, 0.6 * s, 0), Vector3.ZERO, 0.14 * s, 14))
