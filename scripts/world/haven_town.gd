class_name HavenTown
extends RefCounted
## Everything in Haven Falls that is only there because people live in it: the cobbled square, the lanes to the doors, more
## cottages, a market, gardens, a clock tower and washing on the line. Places are metres from the well.

const SQUARE := 10.6
## [where, size, roof]: neighbours. Nobody needs to go in, but somebody is always home
const COTTAGES := [
	[Vector2(31, 0), Vector3(7, 4.2, 6), Color(0.5, 0.34, 0.24)], [Vector2(27, -21), Vector3(6.5, 4.0, 6), Color(0.42, 0.5, 0.36)],
	[Vector2(-33, -11), Vector3(7, 4.4, 6), Color(0.36, 0.42, 0.55)], [Vector2(-28, 25), Vector3(6.5, 4.0, 6), Color(0.62, 0.42, 0.22)],
	[Vector2(17, 29), Vector3(7, 4.2, 6), Color(0.55, 0.28, 0.32)],
]
## [from, to]: cobbled lanes, square to doorstep
const LANES := [
	[Vector2(-9, -5.5), Vector2(-16.5, -9.8)], [Vector2(7, -8.5), Vector2(11.4, -14.4)], [Vector2(-6, 9), Vector2(-11.0, 16.0)],
	[Vector2(1, 10), Vector2(1.6, 17.8)],
	[Vector2(-10, 2), Vector2(-19.6, 3.2)], [Vector2(9, 5.6), Vector2(11.4, 7.2)], [Vector2(-10, 4), Vector2(-28, 10)], [Vector2(-3, -10), Vector2(-4, -23)],
	[Vector2(9.5, -3.6), Vector2(24, -9)], [Vector2(24, -5.4), Vector2(26.8, -0.6)], [Vector2(23, -9), Vector2(24.2, -18.0)],
]

static func bare(p: Vector2) -> float:
	var q := p - Homeland.HAVEN
	if q.length() > 40.0:
		return Homeland.path_distance(p)
	var best := minf(Homeland.path_distance(p), maxf(0.0, q.length() - SQUARE + 0.6))
	for l in LANES:
		var ab: Vector2 = l[1] - l[0]
		best = minf(best, maxf(0.0, q.distance_to(l[0] + ab * clampf((q - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - 0.7))
	return best

static func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Homeland.point(Homeland.HAVEN.x + x, Homeland.HAVEN.y + z, lift)

static func _thing(w: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, block := Vector3.ZERO, palette := {}) -> Node3D:
	if block == Vector3.ZERO:
		return Models.place(w, id, _at(x, z), yaw, s, palette)
	return Structures.stand(w, id, _at(x, z), block, s, palette, yaw)

static func dress(w: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	var cobble := Build.mat(Color(0.62, 0.58, 0.52), 0.85, 0.0, 0.0, "cobble")
	var kerb := Build.mat(Color(0.7, 0.67, 0.6), 0.85, 0.0, 0.0, "masonry")
	Build.cyl(w, SQUARE, 0.12, cobble, _at(0, 0, 0.0), Vector3.ZERO, -1.0, 56)
	Build.torus(w, SQUARE - 0.22, SQUARE + 0.22, kerb, _at(0, 0, 0.02))
	Build.torus(w, 3.0, 3.3, kerb, _at(0, 0, 0.03))
	for l in LANES:
		var a := _at(l[0].x, l[0].y)
		var b := _at(l[1].x, l[1].y)
		var d := b - a
		Build.box(w, Vector3(1.9, 0.1, d.length()), cobble, (a + b) * 0.5, Vector3(0, rad_to_deg(atan2(d.x, d.z)), 0))
	for h in COTTAGES:
		var o: Vector2 = h[0]
		var to := -o.normalized()
		Homeland.house(w, _at(o.x, o.y, -0.1), atan2(to.x, to.y), h[1], h[2])
	# The clock tower, where the road comes in from the bridge
	_thing(w, "clock_tower", 3.4, -19.0, 0.0, 0.6, Vector3(5.2, 13.0, 5.2))
	_market(w)
	_gardens(w, rng)
	_trees(w, rng)

static func _market(w: Node3D) -> void:
	for s in [[-7.4, -9.6, 38.0, Color(0.86, 0.3, 0.26)], [8.8, 1.2, 262.0, Color(0.95, 0.72, 0.3)], [-9.6, 7.8, 130.0, Color(0.3, 0.55, 0.7)]]:
		_thing(w, "props/prop_stall", s[0], s[1], s[2], 1.05, Vector3(3.8, 2.6, 1.8), {"cloth_stripe": s[3]})
	_thing(w, "dress/cart", 10.6, -8.6, 215.0, 1.15, Vector3(1.8, 1.3, 3.0))
	_thing(w, "dress/pots", -5.4, -11.4, 70.0, 1.0)
	_thing(w, "dress/pots", 9.8, 3.8, 200.0, 1.0)
	_thing(w, "props/prop_barrel", -9.4, -8.2, 0.0, 0.9, Vector3(0.8, 1.1, 0.8))
	_thing(w, "props/prop_barrel", -10.2, -7.4, 40.0, 0.9, Vector3(0.8, 1.1, 0.8))
	_thing(w, "props/prop_crate_wood", 10.4, -0.8, 12.0, 0.8, Vector3(1.1, 1.0, 1.1))
	_thing(w, "props/prop_crate_wood", -11.0, 6.0, 40.0, 0.8, Vector3(1.1, 1.0, 1.1))
	_thing(w, "dress/postbox", 11.6, 6.4, 235.0, 1.1)
	_thing(w, "parcel_stack", 24.0, 13.4, 190.0, 0.8, Vector3(3.2, 2.4, 1.6))
	_thing(w, "dress/hover_truck", 24.6, 6.0, 150.0, 1.15, Vector3(2.3, 1.7, 3.2))
	for k in 4:
		var a := deg_to_rad(45.0 + k * 90.0)
		_thing(w, "dress/planter", cos(a) * 6.6, sin(a) * 6.6, rad_to_deg(-a) + 90.0, 0.9)
	# Bunting over the lanes in
	for f in [[-13.4, 5.4, 70.0], [-3.6, -13.6, 0.0], [13.0, -5.0, 68.0]]:
		_thing(w, "dress/flag_line", f[0], f[1], f[2], 1.15)

## A little fenced garden by each house, with whatever that household grows.
static func _gardens(w: Node3D, rng: RandomNumberGenerator) -> void:
	for g in [[-27.0, -4.6, 20.0, "flower"], [-20.6, 13.0, -35.0, "bush"], [8.6, 24.6, 5.0, "flower"], [20.6, -12.6, 45.0, "flower"],
			[-20.0, 28.0, 45.0, "bush"], [25.6, 22.6, 30.0, "flower"], [34.0, -9.0, 5.0, "bush"], [-26.4, -19.0, 30.0, "flower"]]:
		var b := Basis(Vector3.UP, deg_to_rad(g[2]))
		for e in [[-1.2, -1.9, 0.0], [1.2, -1.9, 0.0], [-1.2, 1.9, 0.0], [1.2, 1.9, 0.0], [-2.45, -0.7, 90.0], [2.45, -0.7, 90.0], [2.45, 0.8, 90.0]]:
			var o := b * Vector3(e[0], 0, e[1])
			_thing(w, "props/prop_fence", g[0] + o.x, g[1] + o.z, g[2] + e[2], 0.92)
		var earth := Build.box(w, Vector3(4.3, 0.12, 3.2), Build.mat(Color(0.34, 0.25, 0.18), 0.95, 0.0, 0.0, "dirt"),
			_at(g[0], g[1], 0.02), Vector3(0, g[2], 0))
		earth.name = "Bed"
		for i in 3:
			for j in 4:
				var o := b * Vector3((j - 1.5) * 1.0, 0, (i - 1.0) * 0.95)
				var small := 0.34 if g[3] == "bush" else 0.8
				Foliage.single(w, g[3], _at(g[0] + o.x, g[1] + o.z, 0.04), small * rng.randf_range(0.8, 1.2), rng.randf() * TAU)

static func _trees(w: Node3D, rng: RandomNumberGenerator) -> void:
	for t in [[-13.6, -4.0, 0.62], [13.4, -9.4, 0.6], [-7.6, 14.4, 0.58], [20.4, -2.4, 0.66], [-30.0, 3.0, 0.62], [-14.0, -20.0, 0.7],
			[9.0, 34.0, 0.7], [36.0, 8.0, 0.66], [-22.0, 34.0, 0.7]]:
		Foliage.single(w, "blossom", _at(t[0], t[1], -0.1), t[2], rng.randf() * TAU)
		var b := StaticBody3D.new()
		w.add_child(b)
		Build.collider_cyl(b, 0.45, 5.0, _at(t[0], t[1], 2.4))
	for k in 12:
		var a := k * TAU / 12.0 + 0.26
		var r := rng.randf_range(11.6, 13.0)
		if bare(Homeland.HAVEN + Vector2(cos(a), sin(a)) * r) > 1.4:
			Foliage.single(w, "bush", _at(cos(a) * r, sin(a) * r, -0.05), rng.randf_range(0.45, 0.8), rng.randf() * TAU)

## The launch field: old concrete, scorched and cracked, with the Board's plant drawn up round the edge of it.
static func field(w: Node3D, c: Vector3, entry: float) -> void:
	Build.cyl(w, 15.0, 0.08, Build.mat(Color(0.6, 0.6, 0.58), 0.9, 0.0, 0.0, "concrete"), c + Vector3(0, 0.0, 0), Vector3.ZERO, -1.0, 48)
	var paint := Build.mat(Color(0.93, 0.9, 0.82), 0.8)
	Build.torus(w, 14.2, 14.7, paint, c + Vector3(0, 0.02, 0))
	Build.torus(w, 5.6, 6.0, paint, c + Vector3(0, 0.02, 0))
	for k in 4:
		var a := entry + k * PI * 0.5
		Build.box(w, Vector3(0.5, 0.05, 7.4), paint, c + Vector3(sin(a) * 10.0, 0.05, cos(a) * 10.0), Vector3(0, rad_to_deg(a), 0))
	for k in 12:
		var a := entry + PI / 12.0 + k * TAU / 12.0
		if absf(wrapf(a - entry, -PI, PI)) < 0.5:
			continue
		var out := Vector3(sin(a), 0, cos(a))
		var p := c + out * (Homeland.ARENA_R - 0.4)
		p.y = Homeland.height_at(p.x, p.z) - 0.1
		var yaw := rad_to_deg(a) + 180.0
		if k % 3 == 1:
			Models.place(w, "props/prop_floodlight", p, yaw, 1.3)
			Build.light(w, p + Vector3.UP * 6.4 - out * 1.5, Color(1.0, 0.85, 0.6), 1.8, 16.0)
		else:
			Structures.stand(w, "krell/yard_wall", p, Vector3(6.0, 4.2, 1.5), 0.88, {}, yaw)
	# Two cranes look over the wall
	for k in [-1.0, 1.0]:
		var a := entry + PI + 0.62 * float(k)
		var p := c + Vector3(sin(a), 0, cos(a)) * (Homeland.ARENA_R + 7.0)
		p.y = Homeland.height_at(p.x, p.z) - 0.6
		var crane := Models.place(w, "krell/gantry", p, rad_to_deg(a) + 180.0 + 24.0 * float(k), 1.05)
		Models.place(crane.find_child("load", true, false) as Node3D, "props/prop_container", Vector3(0, -7.9, 0), 90.0, 1.0,
			{"paint_body": Color(0.95, 0.72, 0.15)})
