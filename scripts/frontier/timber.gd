class_name Timber
extends RefCounted
## Carpentry for the new lands: anything made of planks that Jax can walk on. Everything is a walkway along a line of points, with
## boards across it, a smooth sloping floor underneath for his feet, and ropes or posts at its sides.

static var _plank: BoxMesh
static var _stick: CylinderMesh

static func _batch(parent: Node3D, m: Mesh, spots: Array, mat: Material, far := 0.0) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_end = far
	parent.add_child(mi)

static func _shapes() -> void:
	if _plank == null:
		_plank = BoxMesh.new()
		_plank.size = Vector3.ONE
		_stick = CylinderMesh.new()
		_stick.top_radius = 0.5
		_stick.bottom_radius = 0.5
		_stick.height = 1.0
		_stick.radial_segments = 7
		_stick.rings = 1

## A round stick or a length of rope between two points.
static func _between(a: Vector3, b: Vector3, thick: float) -> Transform3D:
	var d := b - a
	var up := d.normalized()
	var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	return Transform3D(Basis(x * thick, d, x.cross(up) * thick), (a + b) * 0.5)

## opts: rope (hand ropes, default yes), posts (metres down to the ground, or true to find it), gap (between boards), wood, sides
## [left, right], far.
static func walk(parent: Node3D, pts: Array, width := 2.2, opts := {}) -> StaticBody3D:
	_shapes()
	var body := StaticBody3D.new()
	parent.add_child(body)
	var curve := Curve3D.new()
	for q in pts:
		curve.add_point(q)
	var length := curve.get_baked_length()
	var wood: Material = Build.mat(opts.get("wood", Color(0.45, 0.32, 0.2)), 0.85)
	var rope := Build.mat(Color(0.62, 0.52, 0.36), 0.95)
	var boards := []
	var ropes := []
	var sticks := []
	var gap: float = opts.get("gap", 0.46)
	var n := maxi(2, int(length / gap))
	for i in n:
		var s := (i + 0.5) * length / n
		var at := curve.sample_baked(s)
		var d := (curve.sample_baked(minf(length, s + 0.3)) - curve.sample_baked(maxf(0.0, s - 0.3))).normalized()
		var side := Vector3.UP.cross(d).normalized()
		var up := d.cross(side).normalized()
		var wob := sin(i * 12.9898) * 0.5
		boards.append(Transform3D(Basis(side * (width * (1.0 + wob * 0.07)), up * 0.09, d * gap * 0.86).rotated(up, wob * 0.05),
			at - up * 0.05 + side * wob * 0.06))
	var last := Vector3.ZERO
	var m := maxi(1, int(length / 2.0))
	var sides: Array = opts.get("sides", [true, true])
	var tops := [Vector3.ZERO, Vector3.ZERO]
	for i in m + 1:
		var s := i * length / m
		var at := curve.sample_baked(s)
		var d := (curve.sample_baked(minf(length, s + 0.3)) - curve.sample_baked(maxf(0.0, s - 0.3))).normalized()
		var side := Vector3.UP.cross(d).normalized()
		if i > 0:
			var mid := (last + at) * 0.5
			var f := (at - last).normalized()
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(width, 0.24, last.distance_to(at) + 0.12)
			cs.shape = b
			body.add_child(cs)
			cs.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), mid - Vector3.UP * 0.12)
			for k in 2:
				var e := side * width * 0.46 * (1.0 if k == 0 else -1.0)
				ropes.append(_between(last + e - Vector3.UP * 0.16, at + e - Vector3.UP * 0.16, 0.12))
		for k in 2:
			if not opts.get("rope", true) or not sides[k]:
				continue
			var e := side * width * 0.5 * (1.0 if k == 0 else -1.0)
			var top := at + e + Vector3.UP * 1.02
			sticks.append(_between(at + e - Vector3.UP * 0.3, top + Vector3.UP * 0.06, 0.1))
			if i > 0:
				ropes.append(_between(tops[k], top, 0.055))
				ropes.append(_between(tops[k] - Vector3.UP * 0.45, top - Vector3.UP * 0.45, 0.04))
			tops[k] = top
		if opts.has("posts") and i % 2 == 0:
			for k in [-1.0, 1.0]:
				var foot: Vector3 = at + side * width * 0.42 * k
				var low := Terrain.height_at(foot.x, foot.z) - 0.6
				if low > -40.0 and foot.y - low > 0.4:
					sticks.append(_between(Vector3(foot.x, low, foot.z), foot, 0.24))
		last = at
	_batch(parent, _plank, boards, wood, opts.get("far", 160.0))
	_batch(parent, _stick, ropes, rope, 90.0)
	_batch(parent, _stick, sticks, wood, 130.0)
	return body

## A hanging bridge: it dips in the middle.
static func bridge(parent: Node3D, a: Vector3, b: Vector3, width := 2.0, sag := -1.0) -> StaticBody3D:
	var pts := []
	var drop := sag if sag >= 0.0 else a.distance_to(b) * 0.06
	for i in 13:
		var k := i / 12.0
		pts.append(a.lerp(b, k) - Vector3.UP * drop * 4.0 * k * (1.0 - k))
	return walk(parent, pts, width)

## A stair that winds round something: from angle a0 at height y0, `turns` times round, up to y1.
static func spiral(parent: Node3D, c: Vector3, r: float, y0: float, y1: float, a0: float, turns: float, width := 2.2) -> StaticBody3D:
	var pts := []
	var n := int(absf(turns) * 26.0)
	for i in n + 1:
		var k := float(i) / n
		var a := a0 + turns * TAU * k
		pts.append(Vector3(c.x + cos(a) * r, lerpf(y0, y1, k), c.z + sin(a) * r))
	return walk(parent, pts, width, {"sides": [turns < 0.0, turns > 0.0]})

## A round platform about c (its top at c.y), with a hole r0 across for a trunk. `gaps` are the angles where a bridge or a stair
## comes in: no railing there.
static func deck(parent: Node3D, c: Vector3, r0: float, r1: float, gaps: Array = [], opts := {}) -> StaticBody3D:
	_shapes()
	var body := StaticBody3D.new()
	parent.add_child(body)
	var wood := Build.mat(opts.get("wood", Color(0.45, 0.32, 0.2)), 0.85)
	var rope := Build.mat(Color(0.62, 0.52, 0.36), 0.95)
	var boards := []
	var sticks := []
	var ropes := []
	var rings := maxi(1, int(ceil((r1 - r0) / 3.2)))
	for g in rings:
		var a0 := lerpf(r0, r1, float(g) / rings)
		var a1 := lerpf(r0, r1, float(g + 1) / rings)
		var n := int(TAU * a1 / 0.62)
		for i in n:
			var a := (i + 0.5) * TAU / n
			var d := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-d.z, 0, d.x)
			boards.append(Transform3D(Basis(side * (TAU * (a0 + a1) * 0.5 / n * 1.12), Vector3.UP * 0.1, d * (a1 - a0 + 0.14)),
				c + d * (a0 + a1) * 0.5 - Vector3.UP * (0.055 + 0.012 * (i % 2))))
	var m := 14
	for i in m:
		var a := (i + 0.5) * TAU / m
		var d := Vector3(cos(a), 0, sin(a))
		Build.collider_box(body, Vector3(TAU * r1 / m + 0.25, 0.3, r1 - r0 + 0.1), c + d * (r0 + r1) * 0.5 - Vector3.UP * 0.15,
			Vector3(0, 90.0 - rad_to_deg(a), 0))
		if r0 > 0.5:
			sticks.append(_between(c + d * (r0 * 0.96) - Vector3.UP * (r1 - r0) * 0.75, c + d * (r1 * 0.9) - Vector3.UP * 0.14, 0.26))
	var posts := int(TAU * r1 / 2.1)
	var prev := Vector3.INF
	for i in posts + 1:
		var a := i * TAU / posts
		var open := false
		for g in gaps:
			if absf(wrapf(a - g, -PI, PI)) * r1 < 1.75:
				open = true
		if open:
			prev = Vector3.INF
			continue
		var foot := c + Vector3(cos(a), 0, sin(a)) * (r1 - 0.12)
		var top := foot + Vector3.UP * 1.05
		if i < posts:
			sticks.append(_between(foot - Vector3.UP * 0.3, top + Vector3.UP * 0.06, 0.12))
		if prev != Vector3.INF:
			ropes.append(_between(prev, top, 0.055))
			ropes.append(_between(prev - Vector3.UP * 0.45, top - Vector3.UP * 0.45, 0.045))
			var mid := (prev + top) * 0.5
			var f := top - prev
			Build.collider_box(body, Vector3(0.12, 1.1, f.length()), mid - Vector3.UP * 0.5, Vector3(0, rad_to_deg(atan2(f.x, f.z)), 0))
		prev = top
	_batch(parent, _plank, boards, wood, opts.get("far", 200.0))
	_batch(parent, _stick, ropes, rope, 90.0)
	_batch(parent, _stick, sticks, wood, 160.0)
	return body
