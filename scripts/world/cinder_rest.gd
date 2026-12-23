class_name CinderRest
extends RefCounted
## What people have built round the Heartfire gauge: a grated square with the heat coming up through it, steel walks to the doors,
## the town smelter with its ore line, pipes from roof to roof, awnings against the ash, a market and a garden of glass. Places
## are metres from the gauge.

const WALKS := [
	[Vector2(-4.6, -4.6), Vector2(-9.6, -9.8)], [Vector2(5.6, -3.4), Vector2(11.8, -7.4)], [Vector2(-6.2, 2.4), Vector2(-15.8, 6.4)],
	[Vector2(4.0, 5.2), Vector2(8.6, 11.8)],
	[Vector2(-1.2, 6.5), Vector2(-3.2, 18.0)], [Vector2(6.5, 1.0), Vector2(17.8, 3.2)], [Vector2(-1.0, -6.4), Vector2(-2.4, -18.4)],
]

static func bare(p: Vector2) -> float:
	var best := Ashlands.path_distance(p)
	var q := p - Ashlands.OUTPOST
	if q.length() > 40.0:
		return best
	best = minf(best, maxf(0.0, q.length() - 6.8))
	for l in WALKS:
		var ab: Vector2 = l[1] - l[0]
		best = minf(best, maxf(0.0, q.distance_to(l[0] + ab * clampf((q - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - 0.8))
	return best

static func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Ashlands.point(Ashlands.OUTPOST.x + x, Ashlands.OUTPOST.y + z, lift)

static func _thing(w: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, block := Vector3.ZERO, palette := {}) -> Node3D:
	if Ashlands.path_distance(Ashlands.OUTPOST + Vector2(x, z)) < 2.2:
		return null
	if block == Vector3.ZERO:
		return Models.place(w, id, _at(x, z), yaw, s, palette)
	return Structures.stand(w, id, _at(x, z), block, s, palette, yaw)

static func dress(w: Node3D) -> void:
	_square(w)
	_smelter(w)
	_pipes(w)
	_awnings(w)
	for g in [["props/prop_stall", 7.8, -9.6, 312.0, 1.05, Vector3(3.8, 2.6, 1.8)],
		["props/prop_stall", -9.4, 9.4, 130.0, 1.05, Vector3(3.8, 2.6, 1.8)],
		["dress/hover_truck", 22.4, -14.6, 60.0, 1.15, Vector3(2.4, 1.7, 3.4)],
		["dress/cable_reel", 11.4, -15.0, 20.0, 1.1, Vector3(1.4, 1.4, 1.4)],
		["dress/generator", -22.4, -10.4, 80.0, 1.2, Vector3(2.0, 1.4, 1.2)],
		["dress/pipe_stack", 5.4, -25.6, 100.0, 1.1, Vector3(2.8, 1.5, 3.8)],
		["krell/tank", 25.6, 11.4, 120.0, 0.48, Vector3(3.1, 3.9, 3.1)], ["krell/tank", -26.2, 0.6, 20.0, 0.48, Vector3(3.1, 3.9, 3.1)],
		["dress/cart", -11.8, 15.6, 60.0, 1.1, Vector3(1.8, 1.3, 3.0)],
		["props/prop_barrel", -8.0, -17.8, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", -7.0, -18.6, 40.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", 17.6, 12.6, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["dress/pots", 4.4, 13.8, 200.0, 1.0, Vector3.ZERO], ["dress/pots", -14.8, 11.6, 40.0, 1.0, Vector3.ZERO],
		["dress/terminal", 3.6, -4.8, 330.0, 1.0, Vector3(0.7, 1.4, 0.7)],
		["dress/vending", 17.8, 17.8, 220.0, 1.0, Vector3(1.4, 2.2, 1.0)]]:
		_thing(w, g[0], g[1], g[2], g[3], g[4], g[5], {"paint_krell": Color(0.75, 0.4, 0.25),
			"plates_steel": Color(0.55, 0.42, 0.36)} if g[0] == "krell/tank" else {})
	# The glass garden: crystals grown in boxes, because nothing else will grow
	var tints := [Color(0.3, 0.95, 0.8), Color(1.0, 0.5, 0.4), Color(0.6, 0.5, 1.0), Color(1.0, 0.8, 0.35), Color(0.4, 0.75, 1.0)]
	for k in 5:
		var x := -13.0 + k * 2.7
		if Ashlands.path_distance(Ashlands.OUTPOST + Vector2(x, 27.0)) < 2.6:
			continue
		Models.place(w, "dress/planter", _at(x, 27.0), 0.0, 1.0)
		Models.place(w, "dress/crystals", _at(x, 27.0, 0.55), k * 70.0, 0.42, {"glow_cool": tints[k]})
		Build.light(w, _at(x, 27.0, 1.8), tints[k], 0.9, 5.0)

static func _square(w: Node3D) -> void:
	Build.cyl(w, 6.7, 0.1, Build.glow(Color(1.0, 0.36, 0.1), 0.5), _at(0, 0, 0.0), Vector3.ZERO, -1.0, 36)
	Build.cyl(w, 6.6, 0.1, Build.mat(Color(0.3, 0.27, 0.27), 0.5, 0.6, 0.0, "grate"), _at(0, 0, 0.07), Vector3.ZERO, -1.0, 36)
	Build.torus(w, 6.45, 6.85, Build.mat(Color(0.55, 0.33, 0.22), 0.6, 0.5), _at(0, 0, 0.12))
	var steel := Build.mat(Color(0.36, 0.32, 0.32), 0.5, 0.6, 0.0, "grate")
	var edge := Build.mat(Color(0.62, 0.36, 0.22), 0.6, 0.5)
	for l in WALKS:
		var a := _at(l[0].x, l[0].y, 0.08)
		var b := _at(l[1].x, l[1].y, 0.08)
		var d := b - a
		var yaw := Vector3(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0)
		Build.box(w, Vector3(1.8, 0.1, d.length()), steel, (a + b) * 0.5, yaw)
		var side := d.cross(Vector3.UP).normalized() * 0.92
		for e in [-1.0, 1.0]:
			Build.box(w, Vector3(0.1, 0.16, d.length()), edge, (a + b) * 0.5 + side * float(e), yaw)
	for k in 3:
		var a := deg_to_rad(60.0 + k * 120.0)
		Props.bench(w, _at(sin(a) * 5.4, cos(a) * 5.4, 0.1), rad_to_deg(a) + 180.0)

static func _smelter(w: Node3D) -> void:
	Structures.stand(w, "outlands/smelter", _at(-2.4, -24.6), Vector3(6.0, 7.0, 6.0), 1.0,
		{"bricks_red": Color(0.46, 0.26, 0.22), "glow_warm": Color(1.0, 0.45, 0.12), "glow_warm:energy": 3.2}, 0.0)
	Build.light(w, _at(-2.4, -20.4, 1.8), Color(1.0, 0.5, 0.18), 4.0, 13.0)
	# The ore line, and three carts on it
	var a := _at(26.0, -19.0, 0.1)
	var b := _at(-8.6, -20.0, 0.1)
	var d := b - a
	var f := d.normalized()
	var side := f.cross(Vector3.UP).normalized()
	var ties := []
	var rails := []
	var n := int(d.length() / 0.9)
	for i in n:
		var q := a.lerp(b, (i + 0.5) / n)
		q.y = Ashlands.height_at(q.x, q.z) + 0.07
		var basis := Basis(side, Vector3.UP, -f)
		ties.append(Transform3D(basis * Basis.from_scale(Vector3(1.9, 0.12, 0.3)), q))
		for e in [-1.0, 1.0]:
			rails.append(Transform3D(basis * Basis.from_scale(Vector3(0.1, 0.13, 0.94)), q + side * 0.68 * float(e) + Vector3.UP * 0.11))
	Timber._shapes()
	Timber._batch(w, Timber._plank, ties, Build.mat(Color(0.26, 0.2, 0.18), 0.9), 120.0)
	Timber._batch(w, Timber._plank, rails, Build.mat(Color(0.62, 0.56, 0.54), 0.35, 0.9), 160.0)
	for k in [0.2, 0.31, 0.62]:
		var q := a.lerp(b, k)
		q.y = Ashlands.height_at(q.x, q.z) + 0.24
		Structures.stand(w, "outlands/ore_cart", q, Vector3(1.8, 1.7, 2.7), 1.0,
			{"rust_pipe": Color(0.5, 0.29, 0.19), "glow_warm": Color(1.0, 0.45, 0.12)}, rad_to_deg(atan2(f.x, f.z)))

## Heat for the houses, from the smelter by way of the gauge.
static func _pipes(w: Node3D) -> void:
	var rust := Build.mat(Color(0.5, 0.3, 0.2), 0.7, 0.4, 0.0, "rust")
	var runs := [[Vector3(-2.4, 6.6, -23.0), Vector3(-2.4, 6.6, -12.0), Vector3(-0.6, 6.6, -1.4)],
		[Vector3(-2.4, 6.6, -12.0), Vector3(-12.0, 5.9, -13.0)], [Vector3(0.8, 6.2, -0.4), Vector3(8.0, 6.2, -6.0),
		Vector3(15.0, 5.3, -9.6)], [Vector3(-0.8, 6.2, 0.4), Vector3(-10.0, 6.0, 5.0), Vector3(-18.4, 4.9, 7.6)],
		[Vector3(0.6, 6.2, 0.8), Vector3(6.0, 6.0, 9.4), Vector3(11.0, 5.0, 14.4)]]
	var spots := []
	for r in runs:
		for i in (r as Array).size() - 1:
			var a := _at(r[i].x, r[i].z, r[i].y)
			var b := _at(r[i + 1].x, r[i + 1].z, r[i + 1].y)
			spots.append(Timber._between(a, b, 0.36))
			for k in 3:
				var q := a.lerp(b, (k + 0.5) / 3.0)
				var d := (b - a).normalized() * 0.1
				spots.append(Timber._between(q - d, q + d, 0.52))
			if i > 0:
				var foot := _at(r[i].x, r[i].z, -0.3)
				spots.append(Timber._between(foot, a, 0.24))
				Build.sphere(w, 0.3, rust, a, Vector3.ONE, 10)
				var sb := StaticBody3D.new()
				w.add_child(sb)
				Build.collider_cyl(sb, 0.2, 6.0, foot + Vector3.UP * 3.0)
	Timber._shapes()
	Timber._batch(w, Timber._stick, spots, rust)

## Cloth against the falling ash, over the places where people stand about.
static func _awnings(w: Node3D) -> void:
	for t in [[8.6, 6.8, 40.0, Color(0.8, 0.36, 0.26)], [-10.6, -3.4, 285.0, Color(0.9, 0.62, 0.28)],
			[-7.8, 12.4, 165.0, Color(0.32, 0.5, 0.52)], [12.6, -3.8, 100.0, Color(0.62, 0.32, 0.45)]]:
		if Ashlands.path_distance(Ashlands.OUTPOST + Vector2(t[0], t[1])) < 3.0:
			continue
		var n := Node3D.new()
		w.add_child(n)
		n.global_position = _at(t[0], t[1])
		n.rotation_degrees.y = t[2]
		var cloth := Build.mat(t[3], 0.95, 0.0, 0.0, "canvas")
		var pole := Build.mat(Color(0.34, 0.3, 0.3), 0.5, 0.6)
		for x in [-2.1, 2.1]:
			Build.cyl(n, 0.07, 3.2, pole, Vector3(x, 1.6, -1.5), Vector3.ZERO, -1.0, 7)
			Build.cyl(n, 0.07, 2.5, pole, Vector3(x, 1.25, 1.5), Vector3.ZERO, -1.0, 7)
		for k in 4:
			# Four strips, each hanging a little lower than the frame
			var a := Vector3(0, 3.2 - 0.7 * k / 4.0 - 0.16 * sin(PI * k / 4.0), -1.5 + 3.0 * k / 4.0)
			var b := Vector3(0, 3.2 - 0.7 * (k + 1) / 4.0 - 0.16 * sin(PI * (k + 1) / 4.0), -1.5 + 3.0 * (k + 1) / 4.0)
			var d := b - a
			Build.box(n, Vector3(4.5, 0.05, d.length() + 0.03), cloth, (a + b) * 0.5, Vector3(rad_to_deg(-atan2(d.y, d.z)), 0, 0))
		Build.box(n, Vector3(4.5, 0.34, 0.04), cloth, Vector3(0, 2.34, 1.52))
		Models.place(n, "props/prop_crate_wood", Vector3(-1.4, 0, -0.9), 12.0, 0.8)
		Models.place(n, "props/prop_bench", Vector3(0.8, 0, -0.9), 0.0)
		Build.light(n, Vector3(0, 2.3, 0), Color(1.0, 0.72, 0.42), 1.3, 7.0)
