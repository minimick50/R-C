class_name LumenReach
extends RefCounted
## The Keepers' village by the lagoon: a shell-paved square round the pearl, white lanes to the doors, coral gardens, boats
## drawn up between tides, nets, lanterns and a shell big enough to play in. Places are metres from the fountain.

const LANES := [
	[Vector2(-5.4, -5.4), Vector2(-8.8, -8.8)], [Vector2(6.8, -4.2), Vector2(11.0, -6.8)], [Vector2(-7.2, 3.6), Vector2(-14.8, 7.4)],
	[Vector2(5.2, 6.0), Vector2(10.6, 12.2)], [Vector2(-0.8, 8.0), Vector2(-1.7, 17.4)], [Vector2(8.0, 0.8), Vector2(17.4, 1.6)],
]

static func bare(p: Vector2) -> float:
	var best := Tidelands.path_distance(p)
	var q := p - Tidelands.HAMLET
	if q.length() > 40.0:
		return best
	best = minf(best, maxf(0.0, q.length() - 8.4))
	for l in LANES:
		var ab: Vector2 = l[1] - l[0]
		best = minf(best, maxf(0.0, q.distance_to(l[0] + ab * clampf((q - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - 0.7))
	return best

static func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Tidelands.point(Tidelands.HAMLET.x + x, Tidelands.HAMLET.y + z, lift)

static func _thing(w: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, block := Vector3.ZERO, palette := {}) -> void:
	if Tidelands.path_distance(Tidelands.HAMLET + Vector2(x, z)) < 2.2:
		return
	if block == Vector3.ZERO:
		Models.place(w, id, _at(x, z), yaw, s, palette)
	else:
		Structures.stand(w, id, _at(x, z), block, s, palette, yaw)

static func dress(w: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var shell := Build.mat(Color(0.94, 0.89, 0.84), 0.6, 0.0, 0.0, "cobble")
	var gold := Build.mat(Color(0.9, 0.72, 0.4), 0.35, 0.8)
	Build.cyl(w, 8.4, 0.12, shell, _at(0, 0, 0.0), Vector3.ZERO, -1.0, 48)
	Build.torus(w, 8.25, 8.55, gold, _at(0, 0, 0.05))
	for l in LANES:
		var a := _at(l[0].x, l[0].y, 0.02)
		var b := _at(l[1].x, l[1].y, 0.02)
		var d := b - a
		Build.box(w, Vector3(1.8, 0.1, d.length()), shell, (a + b) * 0.5,
			Vector3(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0))
	for k in 4:
		var a := deg_to_rad(45.0 + k * 90.0)
		Props.bench(w, _at(sin(a) * 7.2, cos(a) * 7.2, 0.05), rad_to_deg(a) + 180.0)
	for k in 6:
		var a := deg_to_rad(20.0 + k * 60.0)
		Models.place(w, "props/lamp_coral", _at(sin(a) * 9.4, cos(a) * 9.4), rad_to_deg(a), 1.1)
		Build.light(w, _at(sin(a) * 9.4, cos(a) * 9.4, 3.2), Color(1.0, 0.86, 0.8), 1.0, 8.0)
	# Coral gardens, a different colour for every house
	for g in [[-8.0, -17.6, Color(0.75, 0.6, 1.0)], [22.4, -7.4, Color(0.45, 0.9, 0.95)], [-23.4, 15.6, Color(1.0, 0.6, 0.55)],
			[8.2, 20.0, Color(1.0, 0.85, 0.5)], [-8.4, 24.4, Color(0.6, 0.95, 0.65)], [25.2, 7.6, Color(1.0, 0.72, 0.88)]]:
		for k in 6:
			var a := k * 2.4
			var r := 0.5 + k * 0.36
			Foliage.single(w, "coral", _at(g[0] + sin(a) * r, g[1] + cos(a) * r, -0.1), rng.randf_range(0.6, 1.25), a, g[2])
		for k in 9:
			var a := k * TAU / 9.0
			Models.place(w, "ruins/block", _at(g[0] + sin(a) * 2.9, g[1] + cos(a) * 2.9, 0.0), rng.randf() * 360.0, 0.2,
				{"glyph_stone": Color(0.95, 0.9, 0.84)})
	# Things of the sea
	_thing(w, "outlands/giant_shell", -26.0, -9.0, 60.0, 0.85, Vector3(3.8, 2.8, 3.8), {"plaster_cream": Color(1.0, 0.86, 0.84)})
	for t in [["dress/rowboat", -14.4, 0.4, 35.0, 1.1, Vector3(1.8, 0.8, 3.4)],
		["dress/rowboat", 19.6, 11.6, 130.0, 1.1, Vector3(1.8, 0.8, 3.4)], ["dress/anchor", 3.8, -16.6, 30.0, 1.1, Vector3(1.8, 0.7, 1.0)],
		["dress/fish_traps", -16.6, -3.8, 80.0, 1.0, Vector3(1.8, 1.0, 1.2)],
		["dress/fish_traps", 6.6, 15.6, 200.0, 1.0, Vector3(1.8, 1.0, 1.2)],
		["dress/buoy", 12.4, -15.6, 0.0, 1.0, Vector3(1.0, 1.6, 1.0)], ["dress/buoy", 13.8, -16.4, 50.0, 0.8, Vector3(0.8, 1.3, 0.8)],
		["props/prop_stall", 9.6, -10.4, 316.0, 1.05, Vector3(3.8, 2.6, 1.8)],
		["props/prop_stall", -10.6, 8.6, 128.0, 1.05, Vector3(3.8, 2.6, 1.8)], ["dress/pots", 7.0, -11.8, 40.0, 1.0, Vector3.ZERO],
		["dress/pots", -12.6, 6.8, 200.0, 1.0, Vector3.ZERO],
		["props/prop_barrel", 12.8, -9.0, 0.0, 0.9, Vector3(0.8, 1.1, 0.8)], ["dress/postbox", 4.8, 10.6, 200.0, 1.1, Vector3.ZERO]]:
		_thing(w, t[0], t[1], t[2], t[3], t[4], t[5])
	for t in [[-17.6, 16.4, 1.1], [20.4, -15.4, 1.2], [-6.0, -21.4, 1.0], [17.6, 21.0, 1.15], [27.4, -2.6, 1.0], [-27.6, 4.6, 1.2], [3.4, 27.4, 1.1]]:
		if Tidelands.path_distance(Tidelands.HAMLET + Vector2(t[0], t[1])) > 3.0:
			Foliage.single(w, "palm", _at(t[0], t[1], -0.1), t[2], rng.randf() * TAU)
	for f in [[-4.6, -11.6, 20.0], [12.6, 5.6, 70.0], [-6.4, 13.8, 10.0]]:
		_thing(w, "dress/flag_line", f[0], f[1], f[2], 1.1)
