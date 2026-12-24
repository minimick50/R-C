class_name Saltreach
extends RefCounted
## Saltreach, the oasis town on Solenne: the well house with the Wayfarer's bell over it, a paved square, two covered markets
## to walk in through, lanes to the doors, gardens fed from the well, and shade wherever somebody has managed to hang any.
## Places are metres from the well.

const LANES := [
	[Vector2(3.6, 9.4), Vector2(8.6, 12.0), 3.4], [Vector2(8.6, 12.0), Vector2(11.8, 21.0), 3.4],
	[Vector2(-9.0, 0.7), Vector2(-17.8, 1.5), 3.4], [Vector2(-5.6, -7.6), Vector2(-9.5, -12.2), 2.6],
	[Vector2(9.4, -2.7), Vector2(15.3, -4.4), 2.2], [Vector2(-6.6, 7.4), Vector2(-12.3, 15.4), 2.0],
	[Vector2(9.0, 4.4), Vector2(19.8, 11.5), 1.7], [Vector2(2.0, -9.4), Vector2(4.6, -20.8), 2.4],
	[Vector2(4.6, -20.8), Vector2(5.0, -31.0), 1.8], [Vector2(-9.5, -12.6), Vector2(-22.7, -11.7), 1.7],
	[Vector2(9.8, 1.0), Vector2(31.0, 0.2), 2.4],
]

static func bare(p: Vector2) -> float:
	var best := Dunes.path_distance(p)
	var q := p - Dunes.TOWN
	if q.length() > 44.0:
		return best
	best = minf(best, maxf(0.0, q.length() - 9.8))
	for l in LANES:
		var ab: Vector2 = l[1] - l[0]
		best = minf(best, maxf(0.0, q.distance_to(l[0] + ab * clampf((q - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - float(l[2]) * 0.5))
	return best

static func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Dunes.point(Dunes.TOWN.x + x, Dunes.TOWN.y + z, lift)

static func _thing(w: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, block := Vector3.ZERO, palette := {}) -> void:
	if Dunes.path_distance(Dunes.TOWN + Vector2(x, z)) < 2.2:
		return
	if block == Vector3.ZERO:
		Models.place(w, id, _at(x, z), yaw, s, palette)
	else:
		Structures.stand(w, id, _at(x, z), block, s, palette, yaw)

## The well house. Its walls are low enough to hop, and the water is worth it.
static func well(w: Node3D) -> void:
	var b := StaticBody3D.new()
	w.add_child(b)
	b.global_position = _at(0, 0)
	b.rotation_degrees.y = 20.0
	var m := Models.place(b, "outlands/salt_belfry", Vector3.ZERO, 0.0, 1.0, {"glow_cool": Color(0.3, 0.8, 0.85), "glow_cool:energy": 0.7})
	Swaying.on(m.find_child("bell", true, false) as Node3D, 0.10, 1.3)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Build.collider_box(b, Vector3(1.45, 5.4, 1.45), Vector3(2.28 * sx, 2.7, 2.28 * sz))
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		Build.collider_box(b, Vector3(3.2, 0.9, 0.75), turn * Vector3(0, 0.45, 2.6), Vector3(0, k * 90.0, 0))
	Build.collider_box(b, Vector3(6.2, 0.4, 6.2), Vector3(0, 5.5, 0))
	Build.collider_box(b, Vector3(3.2, 3.6, 3.2), Vector3(0, 7.4, 0))
	Build.collider_cyl(b, 2.1, 0.6, Vector3(0, 0.3, 0))
	Build.light(b, Vector3(0, 3.4, 0), Color(1.0, 0.78, 0.48), 2.2, 11.0)
	Build.label(b, "SALTREACH", Vector3(0, 15.4, 0), Color(1.0, 0.85, 0.55), 64)

static func _souk(w: Node3D, x: float, z: float, yaw: float, cloth: Color, s := 1.0) -> void:
	var b := StaticBody3D.new()
	w.add_child(b)
	b.global_position = _at(x, z)
	b.rotation_degrees.y = yaw
	Models.place(b, "outlands/souk", Vector3.ZERO, 0.0, s, {"cloth_red": cloth, "canvas_sail": Color(0.95, 0.9, 0.78), "glow_warm": Color(1.0, 0.76, 0.4)})
	for sx in [-1.0, 1.0]:
		for pz in [-4.4, -1.47, 1.47, 4.4]:
			Build.collider_cyl(b, 0.14, 3.6, Vector3(2.88 * sx, 1.8, pz) * s)
	Build.light(b, Vector3(0, 2.7, 0), Color(1.0, 0.75, 0.42), 1.6, 8.0)
	# What is for sale, along both sides, with the middle left clear
	var hues := [Color(0.72, 0.26, 0.22), Color(0.2, 0.46, 0.56), Color(0.85, 0.6, 0.22), Color(0.42, 0.3, 0.5)]
	for k in 6:
		var side := -1.0 if k % 2 == 0 else 1.0
		var at := Vector3(2.35 * side, 0, -3.0 + (k / 2) * 3.0) * s
		if k in [1, 4]:
			Models.place(b, "dress/pots", at, 90.0 * side, 0.8)
		else:
			Build.box(b, Vector3(1.0, 0.5, 2.0), Structures.m_wood(), at + Vector3(0, 0.25, 0))
			Build.collider_box(b, Vector3(1.0, 0.9, 2.0), at + Vector3(0, 0.45, 0))
			for j in 4:
				var c: Color = hues[(k + j) % 4]
				Build.cyl(b, 0.17, 0.9, Build.mat(c, 0.95, 0.0, 0.0, "quilt"),
					at + Vector3(-0.24 + 0.16 * (j % 4), 0.66 + 0.02 * j, -0.6 + j * 0.4), Vector3(0, 0, 90), -1.0, 12)

static func dress(w: Node3D) -> void:
	var stone := Build.mat(Color(0.86, 0.68, 0.47), 0.88, 0.0, 0.0, "cobble")
	var blue := Build.mat(Color(0.2, 0.47, 0.6), 0.45, 0.0, 0.0, "masonry")
	Build.cyl(w, 9.8, 0.3, stone, _at(0, 0, -0.05), Vector3.ZERO, -1.0, 48).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(w, 9.6, 10.0, Build.mat(Color(0.76, 0.55, 0.36), 0.88, 0.0, 0.0, "masonry"), _at(0, 0, 0.06))
	Build.torus(w, 5.7, 6.05, blue, _at(0, 0, 0.055))
	for k in 16:
		var a := k * TAU / 16.0
		Build.box(w, Vector3(0.62, 0.05, 0.62), blue, _at(sin(a) * 7.8, cos(a) * 7.8, 0.1), Vector3(0, rad_to_deg(a) + 45.0, 0))
	for l in LANES:
		var a := _at(l[0].x, l[0].y, 0.02)
		var b := _at(l[1].x, l[1].y, 0.02)
		var d := b - a
		Build.box(w, Vector3(l[2], 0.16, d.length() + 0.3), stone, (a + b) * 0.5,
			Vector3(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0))
	well(w)
	_souk(w, 10.2, 16.5, 19.6, Color(0.75, 0.25, 0.2))
	_souk(w, -13.4, 1.1, 85.0, Color(0.2, 0.46, 0.62), 0.92)
	for g in [["dress/cart", 17.6, -15.4, 30.0, 1.15, Vector3(1.8, 1.3, 3.0)],
		["dress/cart", -21.0, 13.8, 250.0, 1.15, Vector3(1.8, 1.3, 3.0)], ["dress/pots", 14.6, -9.6, 200.0, 1.1, Vector3.ZERO],
		["dress/pots", -19.6, -3.4, 40.0, 1.1, Vector3.ZERO], ["dress/pots", -8.4, 18.0, 300.0, 1.1, Vector3.ZERO],
		["props/prop_barrel", 18.0, -10.8, 0.0, 0.95, Vector3(0.85, 1.1, 0.85)],
		["props/prop_barrel", -18.6, 8.2, 0.0, 0.95, Vector3(0.85, 1.1, 0.85)],
		["props/prop_crate_wood", 26.6, 7.8, 20.0, 0.9, Vector3(1.2, 1.1, 1.2)],
		["props/prop_crate_wood", 1.8, -23.6, 60.0, 0.9, Vector3(1.2, 1.1, 1.2)],
		["dress/hay_bale", -22.4, 24.0, 30.0, 1.0, Vector3(1.6, 1.1, 1.6)],
		["dress/hay_bale", -23.8, 22.6, 80.0, 1.0, Vector3(1.6, 1.1, 1.6)],
		["dress/telescope", 11.8, -13.0, 200.0, 1.1, Vector3.ZERO], ["dress/sat_dish", 28.0, -9.8, 220.0, 1.2, Vector3(1.6, 2.4, 1.6)],
		["dress/flag_line", 14.4, 5.4, 60.0, 1.1, Vector3.ZERO], ["dress/flag_line", -3.0, 14.8, 100.0, 1.1, Vector3.ZERO],
		["dress/flag_line", 0.0, -14.6, 80.0, 1.1, Vector3.ZERO]]:
		_thing(w, g[0], g[1], g[2], g[3], g[4], g[5])
	# Date gardens behind low walls
	for g in [[-3.4, 24.4, 0.0], [25.4, 22.0, 30.0], [-28.0, 9.4, 90.0], [14.4, -22.6, 0.0]]:
		_garden(w, g[0], g[1], g[2])
	for k in 5:
		var a := deg_to_rad(20.0 + k * 72.0)
		_thing(w, "dress/planter", sin(a) * 9.2, cos(a) * 9.2, rad_to_deg(a), 0.95, Vector3(2.0, 0.8, 0.9))
	for r in [[-14.0, -18.0, 6.8], [21.0, -6.0, 5.4], [-16.0, 20.0, 5.0], [24.0, 14.0, 4.4], [6.0, -26.0, 4.4], [10.2, 16.5, 4.6]]:
		for l in Homeland.lantern_string(w, _at(0, 0, 9.2), _at(r[0], r[1], r[2]), 8):
			(l as MeshInstance3D).visibility_range_end = 85.0

static func _garden(w: Node3D, x: float, z: float, yaw: float) -> void:
	if Dunes.path_distance(Dunes.TOWN + Vector2(x, z)) < 4.6:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 31.0 + z * 7.0)
	var body := StaticBody3D.new()
	w.add_child(body)
	body.global_position = _at(x, z)
	body.rotation_degrees.y = yaw
	var wall := Build.mat(Color(0.84, 0.64, 0.43), 0.9, 0.0, 0.0, "plaster")
	for e in [[0.0, -2.3, 6.4, 0.4], [-1.9, 2.3, 2.6, 0.4], [1.9, 2.3, 2.6, 0.4], [-3.2, 0.0, 0.4, 5.0], [3.2, 0.0, 0.4, 5.0]]:
		Build.box(body, Vector3(e[2], 0.8, e[3]), wall, Vector3(e[0], 0.3, e[1]))
		Build.collider_box(body, Vector3(e[2], 0.8, e[3]), Vector3(e[0], 0.3, e[1]))
	Build.box(body, Vector3(6.0, 0.12, 4.3), Build.mat(Color(0.34, 0.24, 0.16), 0.95, 0.0, 0.0, "dirt"), Vector3(0, 0.03, 0))
	for i in 14:
		var p := Vector3(rng.randf_range(-2.6, 2.6), 0.08, rng.randf_range(-1.7, 1.2))
		Foliage.single(body, ["flower", "fern", "bush"][i % 3], p, [0.8, 0.7, 0.3][i % 3] * rng.randf_range(0.8, 1.2), rng.randf() * TAU)
