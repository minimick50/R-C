class_name Mossgate
extends RefCounted
## What makes Mossgate the town everybody remembers setting out from: cobbles, lanes to the doors, gardens, strings of lanterns
## from the mast, woodpiles, blossom, and four old stone gates with the moss still on them. Places are metres from the mast.

## [from, to, width]
const LANES := [
	[Vector2(0, 10.6), Vector2(0, 33), 2.6], [Vector2(0, -10.6), Vector2(0, -33), 2.6], [Vector2(10.6, 0), Vector2(33, 0), 2.6],
	[Vector2(-10.6, 0), Vector2(-33, 0), 2.6],
	[Vector2(-9.0, -5.6), Vector2(-18, -11.6), 1.5], [Vector2(10.4, -2.4), Vector2(12.6, -4.2), 1.8],
	[Vector2(-10.0, 3.4), Vector2(-16.4, 6), 1.5], [Vector2(-7.6, 7.6), Vector2(-15.6, 18.4), 1.5],
	[Vector2(1.0, 18.4), Vector2(15.4, 18.0), 1.5], [Vector2(1.0, -21.0), Vector2(14.4, -21.0), 1.5],
	[Vector2(-1.0, -19.6), Vector2(-6, -20.0), 1.5], [Vector2(0.8, 18.4), Vector2(6.6, 18.4), 1.5],
	[Vector2(-0.8, 19.6), Vector2(-6.6, 19.4), 1.5], [Vector2(20, 0.8), Vector2(20.4, 4.9), 1.5],
]

const MOSS := Color(0.2, 0.36, 0.13)

static func bare(p: Vector2) -> float:
	var best := maxf(0.0, p.length() - 11.4) if p.length() < 60.0 else 99.0
	if p.length() < 44.0:
		for l in LANES:
			var ab: Vector2 = l[1] - l[0]
			best = minf(best, maxf(0.0, p.distance_to(l[0] + ab * clampf((p - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - float(l[2]) * 0.4))
	return minf(best, Terrain.path_distance(p))

## The square itself, under everybody's feet. `root` stands at its middle.
static func square(root: Node3D) -> void:
	var cobble := Build.mat(Color(0.63, 0.58, 0.5), 0.88, 0.0, 0.0, "cobble")
	var kerb := Build.mat(Color(0.56, 0.56, 0.49), 0.88, 0.0, 0.0, "masonry")
	var plaza := Build.cyl(root, 11.0, 0.3, cobble, Vector3(0, 0.05, 0), Vector3.ZERO, -1.0, 56)
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(root, 10.7, 11.25, kerb, Vector3(0, 0.14, 0))
	Build.torus(root, 5.3, 5.6, kerb, Vector3(0, 0.14, 0))
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		Build.box(root, Vector3(0.28, 0.06, 5.0), kerb, Vector3(sin(a) * 8.15, 0.19, cos(a) * 8.15), Vector3(0, rad_to_deg(a), 0))
	for l in LANES:
		var d: Vector2 = l[1] - l[0]
		var m: Vector2 = (l[0] + l[1]) * 0.5
		Build.box(root, Vector3(l[2], 0.16, d.length()), cobble, Vector3(m.x, 0.02, m.y), Vector3(0, rad_to_deg(atan2(d.x, d.y)), 0))

## One of the four gates; `yaw` 0 for those that are walked through north and south. The name hangs under the beam.
static func gate(wall: StaticBody3D, pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	wall.add_child(n)
	n.position = pos
	n.rotation_degrees.y = yaw
	Models.place(n, "outlands/moss_gate", Vector3(0, -0.2, 0), 0.0, 1.0,
		{"glyph_stone": Color(0.62, 0.62, 0.56), "glow_cool": Color(0.45, 0.95, 0.85), "moss_green": MOSS})
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for s in [-1.0, 1.0]:
		Build.collider_box(wall, Vector3(2.4, 7.6, 2.2), pos + b * Vector3(5.0 * s, 3.0, 0), Vector3(0, yaw, 0))
		for h in [-1.4, 1.4]:
			Build.cyl(n, 0.03, 0.6, Structures.m_metal(), Vector3(h, 6.05, 0), Vector3.ZERO, -1.0, 5)
	Build.box(n, Vector3(4.6, 0.86, 0.16), Structures.m_wood_dark(), Vector3(0, 5.36, 0))
	for s in [-1.0, 1.0]:
		var l := Build.label(n, "MOSSGATE", Vector3(0, 5.36, 0.1 * s), Color(1.0, 0.86, 0.5), 100, false)
		l.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	Build.light(n, Vector3(0, 4.6, 0), Color(1.0, 0.72, 0.42), 1.8, 10.0)

static func _thing(root: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, block := Vector3.ZERO, palette := {}) -> void:
	if block == Vector3.ZERO:
		Models.place(root, id, Vector3(x, 0, z), yaw, s, palette)
	else:
		Structures.stand(root, id, Vector3(x, 0, z), block, s, palette, yaw)

static func dress(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for g in [[-24.6, -10.0, 90.0, "flower"], [-25.0, 12.8, 90.0, "bush"], [24.6, 12.4, 90.0, "flower"], [24.4, -15.0, 90.0, "bush"],
			[-12.6, -25.8, 0.0, "flower"], [12.0, 27.8, 0.0, "flower"], [25.6, 24.4, 0.0, "bush"]]:
		_garden(root, g[0], g[1], g[2], g[3], rng)
	for t in [["dress/log_pile", -26.4, 21.6, 90.0, 1.1, Vector3(1.6, 1.3, 2.4)],
		["dress/log_pile", 12.8, -25.4, 0.0, 1.0, Vector3(2.2, 1.2, 1.5)], ["dress/stump", -25.6, 23.8, 0.0, 0.7, Vector3.ZERO],
		["dress/cart", 5.4, -15.8, 65.0, 1.15, Vector3(1.8, 1.3, 3.0)],
		["dress/hay_bale", 7.4, -15.0, 20.0, 1.0, Vector3(1.6, 1.1, 1.6)],
		["dress/hay_bale", 8.8, -16.2, 70.0, 1.0, Vector3(1.6, 1.1, 1.6)], ["dress/well", -14.6, 10.2, 0.0, 1.1, Vector3(2.0, 2.2, 2.0)],
		["dress/pots", 20.6, -9.6, 280.0, 1.1, Vector3.ZERO],
		["dress/pots", -22.4, -11.4, 20.0, 1.0, Vector3.ZERO], ["dress/hover_truck", 23.8, -9.6, 200.0, 1.15, Vector3(2.3, 1.7, 3.2)],
		["post_box", 4.6, -11.8, 180.0, 1.0, Vector3(0.9, 1.8, 0.9)], ["parcel_stack", 8.0, -12.2, 160.0, 0.62, Vector3(2.4, 1.8, 1.2)],
		["props/prop_barrel", 20.8, -1.4, 0.0, 0.9, Vector3(0.8, 1.1, 0.8)], ["dress/flag_line", 0.0, 13.6, 0.0, 1.1, Vector3.ZERO],
		["dress/flag_line", 0.0, -13.8, 0.0, 1.1, Vector3.ZERO], ["dress/flag_line", -14.0, 0.0, 90.0, 1.1, Vector3.ZERO]]:
		_thing(root, t[0], t[1], t[2], t[3], t[4], t[5])
	for k in 4:
		var a := deg_to_rad(22.5 + k * 90.0)
		_thing(root, "dress/planter", sin(a) * 9.6, cos(a) * 9.6, rad_to_deg(a), 0.95, Vector3(2.0, 0.8, 0.9))
	# Lanterns from the mast to whoever has a roof to tie them to
	for r in [[-18.0, -12.6, 6.0], [13.8, -5.0, 5.2], [-16.8, 6.0, 4.8], [15.8, 18.0, 4.8], [-6.0, -20.4, 4.6], [-7.0, 20.4, 3.6]]:
		for l in Homeland.lantern_string(root, Vector3(0, 9.0, 0), Vector3(r[0], r[2], r[1]), 8):
			(l as MeshInstance3D).visibility_range_end = 80.0
	for t in [[-13.4, -18.6, 0.62], [12.6, 23.6, 0.58], [-27.0, -20.0, 0.66], [26.4, -27.0, 0.6], [-13.0, 27.0, 0.6], [8.0, -27.4, 0.56], [27.4, 1.8, 0.55]]:
		Foliage.single(root, "blossom", Vector3(t[0], -0.1, t[1]), t[2], rng.randf() * TAU)
		var sb := StaticBody3D.new()
		root.add_child(sb)
		Build.collider_cyl(sb, 0.45, 5.0, Vector3(t[0], 2.4, t[1]))
	# Something green along every wall
	for i in 60:
		var side := i % 4
		var along := rng.randf_range(-29.0, 29.0)
		if absf(along) < 7.4:
			continue
		var p: Vector2 = [Vector2(along, -30.0), Vector2(along, 30.0), Vector2(-30.0, along), Vector2(30.0, along)][side]
		Foliage.single(root, ["fern", "bush", "flower"][i % 3], Vector3(p.x, -0.05, p.y),
			[rng.randf_range(0.9, 1.5), rng.randf_range(0.45, 0.8), rng.randf_range(0.8, 1.2)][i % 3], rng.randf() * TAU)

static func _garden(root: Node3D, x: float, z: float, yaw: float, what: String, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for e in [[-1.2, -1.7, 0.0], [1.2, -1.7, 0.0], [-1.2, 1.7, 0.0], [-2.45, -0.5, 90.0], [2.45, -0.5, 90.0], [2.45, 0.7, 90.0]]:
		var o := b * Vector3(e[0], 0, e[1])
		Models.place(root, "props/prop_fence", Vector3(x + o.x, 0, z + o.z), yaw + e[2], 0.92)
	Build.box(root, Vector3(4.3, 0.14, 2.9), Build.mat(Color(0.33, 0.24, 0.17), 0.95, 0.0, 0.0, "dirt"), Vector3(x, 0.02, z), Vector3(0, yaw, 0))
	for i in 3:
		for j in 4:
			var o := b * Vector3((j - 1.5) * 1.0, 0.06, (i - 1.0) * 0.88)
			Foliage.single(root, what, Vector3(x, 0, z) + o, (0.32 if what == "bush" else 0.8) * rng.randf_range(0.8, 1.2), rng.randf() * TAU)
