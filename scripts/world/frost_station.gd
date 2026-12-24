class_name FrostStation
extends RefCounted
## What makes Frostline Station a place to live rather than five huts in the snow: duckboards between the doors, greenhouses,
## a bunkhouse and a canteen, a snowcat, fuel, firewood, strings of lights, a tree with baubles on it and two snowmen. Out on
## the lake, people fish. Places are metres from the mast.

const WALKS := [
	[Vector2(0, -5), Vector2(0, -14.6)], [Vector2(-5, 0), Vector2(-15.4, 0)], [Vector2(5, -1), Vector2(16.2, -3)],
	[Vector2(-3.2, 4.4), Vector2(-10.8, 14.6)], [Vector2(3.6, 4.2), Vector2(11.8, 13.4)],
	[Vector2(2.0, 5.0), Vector2(9.2, 28.2)], [Vector2(5, 1), Vector2(23.4, 6.8)], [Vector2(-4, -4), Vector2(-15.8, -14.8)],
	[Vector2(3.6, -4.2), Vector2(21.6, -16.6)],
]

static func bare(p: Vector2) -> float:
	var best := Glacier.path_distance(p)
	var q := p - Glacier.STATION
	if q.length() > 40.0:
		return best
	best = minf(best, maxf(0.0, q.length() - 6.2))
	for l in WALKS:
		var ab: Vector2 = l[1] - l[0]
		best = minf(best, maxf(0.0, q.distance_to(l[0] + ab * clampf((q - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - 0.8))
	return best

static func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Glacier.point(Glacier.STATION.x + x, Glacier.STATION.y + z, lift)

static func _thing(w: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, block := Vector3.ZERO, palette := {}) -> Node3D:
	if block == Vector3.ZERO:
		return Models.place(w, id, _at(x, z), yaw, s, palette)
	return Structures.stand(w, id, _at(x, z), block, s, palette, yaw)

static func dress(w: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2212
	for m in [[-20.0, -19.0, Vector3(9, 4.2, 6), Color(0.45, 0.5, 0.62), "BUNKHOUSE"], [27.6, 8.4, Vector3(7, 4.0, 6), Color(0.85, 0.62, 0.25), "CANTEEN"]]:
		var d := Vector2(-m[0], -m[1])
		Glacier.module(w, _at(m[0], m[1]), atan2(d.x, d.y), m[2], m[3], m[4])
	_boards(w)
	greenhouse(w, _at(26, -20), rad_to_deg(atan2(-26.0, 20.0)), 1.0)
	greenhouse(w, _at(-27, 22), rad_to_deg(atan2(27.0, -22.0)), 0.82)
	_thing(w, "outlands/snowcat", 9.6, -25.4, 70.0, 1.1, Vector3(3.8, 3.2, 5.8))
	_thing(w, "outlands/snowcat", 24.0, 24.4, 215.0, 1.1, Vector3(3.8, 3.2, 5.8), {"paint_red": Color(0.95, 0.6, 0.2)})
	for t in [[-30.2, -7.6, 0.5], [-29.6, -12.4, 0.42]]:
		_thing(w, "krell/tank", t[0], t[1], 90.0, t[2], Vector3(6.2, 8.0, 6.2) * float(t[2]),
			{"plates_steel": Color(0.86, 0.88, 0.92), "paint_krell": Color(0.9, 0.4, 0.2)})
	for c in [[-6.4, -28.0, 84.0, Color(0.3, 0.5, 0.65)], [-12.4, -27.0, 70.0, Color(0.85, 0.45, 0.2)]]:
		_thing(w, "props/prop_container", c[0], c[1], c[2], 1.0, Vector3(2.4, 2.2, 5.0), {"paint_body": c[3]})
	for g in [["dress/log_pile", 22.8, 15.6, 40.0, 1.1, Vector3(2.4, 1.3, 1.6)], ["dress/sled", 10.0, 21.6, 120.0, 1.1, Vector3.ZERO],
		["dress/sled", -6.0, 22.6, 20.0, 1.0, Vector3.ZERO], ["dress/generator", -15.0, 7.0, 190.0, 1.1, Vector3(1.9, 1.2, 1.1)],
		["dress/cable_reel", -26.6, 7.0, 30.0, 1.0, Vector3(1.3, 1.3, 1.3)],
		["props/prop_barrel", 15.2, -8.4, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", 16.2, -9.2, 50.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", 22.0, 12.0, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)], ["dress/stump", 20.6, 14.4, 0.0, 0.8, Vector3.ZERO],
		["dress/sat_dish", -21.6, 14.6, 150.0, 1.2, Vector3(1.6, 2.4, 1.6)]]:
		_thing(w, g[0], g[1], g[2], g[3], g[4], g[5])
	# Round the mast: two fires, benches, and lights strung out to the roofs
	for k in 2:
		var a := deg_to_rad(28.0 + k * 180.0)
		var p := _at(sin(a) * 4.2, cos(a) * 4.2, 0.1)
		Models.place(w, "props/prop_campfire", p, 0.0, 0.9)
		Build.light(w, p + Vector3.UP * 1.2, Color(1.0, 0.6, 0.28), 2.4, 10.0)
		for e in [-1.0, 1.0]:
			var b := a + 0.55 * float(e)
			Props.bench(w, _at(sin(b) * 6.9, cos(b) * 6.9), rad_to_deg(b) + 180.0)
	for r in [[0.0, -15.8, 5.4], [-16.4, 0.0, 6.0], [16.8, -3.4, 5.0], [-11.6, 15.6, 5.0], [12.8, 14.6, 4.4]]:
		for l in Homeland.lantern_string(w, _at(0, 0, 8.6), _at(r[0], r[1], r[2]), 9):
			(l as MeshInstance3D).visibility_range_end = 90.0
	_tree(w, _at(-7.4, 9.6))
	_snowman(w, _at(9.8, 9.4), 215.0, Color(0.85, 0.25, 0.22))
	_snowman(w, _at(-13.0, -8.4), 60.0, Color(0.25, 0.5, 0.8))
	for t in [[-9.0, -13.0, 0.5], [11.4, -13.6, 0.62], [-22.0, 9.6, 0.55], [30.0, -4.0, 0.6], [4.0, 24.0, 0.5], [-3.0, 29.0, 0.7], [30.0, 17.0, 0.66]]:
		Foliage.single(w, "pine", _at(t[0], t[1], -0.1), t[2], rng.randf() * TAU)

static func _boards(w: Node3D) -> void:
	Build.cyl(w, 6.0, 0.16, Build.mat(Color(0.62, 0.5, 0.38), 0.9, 0.0, 0.0, "planks_pale"), _at(0, 0, 0.04), Vector3.ZERO, -1.0, 36)
	Timber._shapes()
	var spots := []
	for l in WALKS:
		var n := int((l[0] as Vector2).distance_to(l[1]) / 0.5)
		for i in n:
			var q := (l[0] as Vector2).lerp(l[1], (i + 0.5) / n)
			var d := (l[1] - l[0] as Vector2).normalized()
			spots.append(Transform3D(Basis(Vector3.UP,
				atan2(d.x, d.y) + sin(i * 12.9) * 0.04) * Basis.from_scale(Vector3(1.75 + sin(i * 7.1) * 0.1, 0.1, 0.4)),
				_at(q.x, q.y, 0.07)))
	Timber._batch(w, Timber._plank, spots, Build.mat(Color(0.55, 0.43, 0.32), 0.9), 110.0)

## Glass, warm lamps, and green things growing: the only garden for eleven light years.
static func greenhouse(w: Node3D, pos: Vector3, yaw: float, s: float) -> void:
	var b := StaticBody3D.new()
	w.add_child(b)
	b.global_position = pos
	b.rotation_degrees.y = yaw
	Models.place(b, "outlands/greenhouse", Vector3.ZERO, 0.0, s, {"iron_cast": Color(0.86, 0.9, 0.94)})
	Build.collider_cyl(b, 4.7 * s, 6.0 * s, Vector3(0, 2.6 * s, 0))
	Build.collider_box(b, Vector3(2.8, 3.0, 2.4) * s, Vector3(0, 1.5, 5.0) * s)
	var dome := SphereMesh.new()
	dome.radius = 4.5 * s
	dome.height = 4.5 * s
	dome.is_hemisphere = true
	dome.radial_segments = 28
	dome.rings = 10
	var glass := MeshInstance3D.new()
	glass.mesh = dome
	glass.material_override = Build.mat(Color(0.72, 0.95, 0.9, 0.22), 0.05, 0.4)
	glass.position.y = 0.9 * s
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(glass)
	Build.cyl(b, 4.4 * s, 0.3, Build.mat(Color(0.34, 0.25, 0.18), 0.95, 0.0, 0.0, "dirt"), Vector3(0, 0.55 * s, 0), Vector3.ZERO, -1.0, 28)
	for k in 13:
		var a := k * 2.4
		var r := (0.7 + 0.24 * k) * s
		Foliage.single(b, ["fern", "bush", "flower", "palm", "bush"][k % 5], Vector3(sin(a) * r, 0.65 * s, cos(a) * r),
			[1.0, 0.7, 1.1, 0.34, 0.55][k % 5] * s, a)
	Build.light(b, Vector3(0, 3.4 * s, 0), Color(1.0, 0.8, 0.5), 3.0, 11.0 * s)

## Somebody carried this pine down from the ridge. It has not been thrown away since midwinter.
static func _tree(w: Node3D, pos: Vector3) -> void:
	Foliage.single(w, "pine", pos - Vector3.UP * 0.1, 0.78, 0.4)
	# Its lowest branches are at the height of a face
	var skirt := StaticBody3D.new()
	w.add_child(skirt)
	Build.collider_cyl(skirt, 1.45, 3.0, pos + Vector3.UP * 1.5)
	for k in 26:
		var y := 1.3 + 4.1 * k / 26.0
		var a := k * 2.4
		var r := lerpf(1.75, 0.25, k / 26.0)
		var tint: Color = [Color(1.0, 0.35, 0.3), Color(1.0, 0.8, 0.35), Color(0.4, 0.8, 1.0), Color(0.5, 1.0, 0.55)][k % 4]
		var ball := Build.sphere(w, 0.13, Build.glow(tint, 2.6), pos + Vector3(sin(a) * r, y, cos(a) * r), Vector3.ONE, 8)
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball.visibility_range_end = 80.0
	for k in 5:
		Build.box(w, Vector3(0.16, 0.5, 0.1), Build.glow(Color(1.0, 0.88, 0.45), 3.0),
			pos + Vector3(sin(k * TAU / 5.0) * 0.18, 5.95 + cos(k * TAU / 5.0) * 0.18, 0), Vector3(0, 0, -72.0 * k))
	Build.light(w, pos + Vector3(0, 3.0, 0.8), Color(1.0, 0.8, 0.5), 1.6, 9.0)

static func _snowman(w: Node3D, pos: Vector3, yaw: float, scarf: Color) -> void:
	var n := Node3D.new()
	w.add_child(n)
	n.global_position = pos
	n.rotation_degrees.y = yaw
	var body := StaticBody3D.new()
	n.add_child(body)
	Build.collider_cyl(body, 0.62, 2.4, Vector3(0, 1.2, 0))
	var snow := Build.mat(Color(0.95, 0.97, 1.0), 0.9)
	for k in [[0.72, 0.55], [0.52, 1.45], [0.36, 2.12]]:
		Build.sphere(n, k[0], snow, Vector3(0, k[1], 0), Vector3(1, 0.92, 1), 14)
	Build.torus(n, 0.3, 0.46, Build.mat(scarf, 0.9), Vector3(0, 1.84, 0))
	Build.box(n, Vector3(0.18, 0.6, 0.08), Build.mat(scarf, 0.9), Vector3(0.24, 1.55, 0.42), Vector3(8, 0, 10))
	Build.cyl(n, 0.07, 0.42, Build.mat(Color(1.0, 0.5, 0.15), 0.8), Vector3(0, 2.12, 0.5), Vector3(90, 0, 0), 0.01, 8)
	for e in [-1.0, 1.0]:
		Build.sphere(n, 0.05, Build.mat(Color(0.05, 0.05, 0.06), 0.4), Vector3(0.13 * e, 2.22, 0.32), Vector3.ONE, 6)
		Build.cyl(n, 0.035, 1.0, Structures.m_wood_dark(), Vector3(0.78 * e, 1.62, 0), Vector3(0, 0, 62.0 * e), 0.02, 5)
	for k in 3:
		Build.sphere(n, 0.05, Build.mat(Color(0.05, 0.05, 0.06), 0.4), Vector3(0, 1.25 + k * 0.2, 0.5 - k * 0.02), Vector3.ONE, 6)
	Build.cyl(n, 0.34, 0.06, Build.mat(Color(0.12, 0.12, 0.15), 0.8), Vector3(0, 2.44, 0), Vector3.ZERO, -1.0, 14)
	Build.cyl(n, 0.23, 0.42, Build.mat(Color(0.12, 0.12, 0.15), 0.8), Vector3(0, 2.66, 0), Vector3.ZERO, 0.21, 14)

## The lake: holes in the ice, and people with a great deal of patience.
static func lake(w: Node3D, c: Vector2) -> void:
	for t in [[-17.0, 11.0, 30.0, Color(0.85, 0.35, 0.3)], [-20.0, 3.0, 70.0, Color(0.3, 0.55, 0.8)], [14.0, 18.0, 210.0, Color(0.95, 0.7, 0.3)]]:
		var p := Glacier.point(c.x + t[0], c.y + t[1], 0.05)
		Structures.stand(w, "props/prop_tent", p, Vector3(2.6, 1.8, 3.2), 1.05, {"cloth_tent": t[3], "canvas_tent": t[3]}, t[2])
		var f := Vector3(sin(deg_to_rad(t[2])), 0, cos(deg_to_rad(t[2])))
		var hole := p + f * 3.0
		Build.cyl(w, 0.62, 0.04, Build.mat(Color(0.05, 0.14, 0.24), 0.08, 0.4), hole + Vector3.UP * 0.05, Vector3.ZERO, -1.0, 18)
		Build.torus(w, 0.6, 0.86, Build.mat(Color(0.93, 0.96, 1.0), 0.9), hole + Vector3.UP * 0.05)
		Models.place(w, "dress/stump", hole + f.cross(Vector3.UP) * 1.2, 0.0, 0.5)
		Build.cyl(w, 0.025, 2.2, Structures.m_wood_dark(), hole + f.cross(Vector3.UP) * 0.7 + Vector3.UP * 0.7, Vector3(0, t[2], 38), 0.012, 5)
		Models.place(w, "dress/fish_traps", hole - f.cross(Vector3.UP) * 1.7, t[2], 0.7)
