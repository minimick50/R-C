class_name QuarterSets
extends RefCounted
## What stands about in each new quarter: the landmark in the middle of it, and all the things people leave outside.

static var bulb: SphereMesh
static var _cloths := {}

static func furnish(q: Quarter) -> void:
	match q.world:
		"verdance": _verdance(q)
		"halcyon": _halcyon(q)
		"tessaly": _tessaly(q)
		"solenne": _solenne(q)
		"embrys": _embrys(q)
		"oriel": _oriel(q)
		"kaldra": _kaldra(q)
		"meridian": _meridian(q)
		"haven": _haven(q)
		"vesper": _vesper(q)
		"farthing": _farthing(q)
		"jubilee": _jubilee(q)

static func cloth(c: Variant) -> ShaderMaterial:
	var one: Color = c[0] if c is Array else c
	var two: Color = c[1] if c is Array else Color(1, 1, 1, 0)
	var key := one.to_html() + two.to_html()
	if not _cloths.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/washing.gdshader")
		m.set_shader_parameter("tint", one)
		m.set_shader_parameter("stripe", Color(two, 1.0 if c is Array else 0.0))
		_cloths[key] = m
	return _cloths[key]

static func _tree(q: Quarter, id: String, x: float, z: float, s: float) -> void:
	Foliage.single(q, id, Vector3(x, -0.1, z), s, fposmod(x * 1.7 + z, TAU))
	var b := StaticBody3D.new()
	q.add_child(b)
	Build.collider_cyl(b, 0.45, 5.0, Vector3(x, 2.4, z))

## A round bed of flowers with a stone edge.
static func _bed(q: Quarter, x: float, z: float, r: float, seed_: int, kinds := ["flower"]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	Build.cyl(q, r, 0.24, Build.mat(Color(0.32, 0.23, 0.16), 0.95, 0.0, 0.0, "dirt"), Vector3(x, 0.08, z), Vector3.ZERO, -1.0, 24)
	Build.torus(q, r - 0.08, r + 0.14, Structures.m_stone(), Vector3(x, 0.14, z))
	for i in int(r * r * 5.0):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (r - 0.3)
		Foliage.single(q, kinds[i % kinds.size()], Vector3(x + sin(a) * d, 0.16, z + cos(a) * d), rng.randf_range(0.55, 0.9), rng.randf() * TAU)

static func _lamp(q: Quarter, x: float, z: float) -> void:
	Props.lamp(q, "street", Vector3(x, 0, z), Color(1.0, 0.8, 0.5), Vector3(0, 3.6, 0), 1.2, 9.0, x * 31.0)

# ------------------------------------------------------------------ Haven Falls: Bakers' Row
static func _haven(q: Quarter) -> void:
	var cobble := Build.mat(Color(0.62, 0.58, 0.52), 0.85, 0.0, 0.0, "cobble")
	var kerb := Build.mat(Color(0.7, 0.67, 0.6), 0.85, 0.0, 0.0, "masonry")
	q.pave(cobble, kerb)
	_bandstand(q, Vector3(0, 0, -11))
	for p in [[-3.6, 25.2], [3.6, 14.8], [-3.6, 7.4], [3.6, 0.6], [-8.2, -17.4], [8.2, -17.4]]:
		_lamp(q, p[0], p[1])
	# Lamps to and fro over the street, from one upstairs window to the next
	q.lamps([Vector3(-5.6, 5.6, 21.6), Vector3(5.6, 5.4, 17.4), Vector3(-5.6, 6.2, 13.4), Vector3(5.6, 5.4, 9.4), Vector3(-5.6, 5.0, 4.8),
		Vector3(5.6, 6.2, 1.8)])
	q.lamps([Vector3(-13.2, 5.0, -7.0), Vector3(-4.0, 4.7, -8.6)])
	q.lamps([Vector3(13.2, 5.0, -7.0), Vector3(4.0, 4.7, -8.6)])
	for g in [["props/prop_barrel", -5.0, 21.6, 0.0, 0.8, Vector3(0.8, 1.0, 0.8)],
		["props/prop_crate_wood", -5.1, 15.4, 14.0, 0.7, Vector3(1.0, 0.9, 1.0)],
		["dress/planter", 5.0, 14.9, 90.0, 0.85, Vector3(0.8, 0.9, 1.9)],
		["dress/planter", -5.0, 7.5, 90.0, 0.85, Vector3(0.8, 0.9, 1.9)],
		["props/prop_bench", 5.0, 7.5, 270.0, 1.0, Vector3(1.9, 0.9, 0.6)], ["dress/cart", -4.6, 0.2, 20.0, 1.0, Vector3(1.6, 1.2, 2.6)],
		["dress/anchor", -11.6, -4.4, 30.0, 0.9, Vector3(1.4, 1.6, 0.6)],
		["dress/telescope", -6.6, -20.4, 160.0, 1.1, Vector3(0.9, 1.8, 0.9)],
		["dress/rowboat", -20.6, -14.6, 60.0, 1.0, Vector3(1.7, 0.8, 3.6)],
		["props/prop_bench", -7.6, -8.6, 100.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_bench", 7.6, -8.6, 260.0, 1.0, Vector3(1.9, 0.9, 0.6)], ["dress/pots", 6.2, 14.6, 90.0, 0.9, Vector3.ZERO],
		["dress/pots", 12.4, -4.2, 200.0, 0.9, Vector3.ZERO]]:
		q.put(g[0], g[1], g[2], g[3], g[4], g[5])
	# Somebody's ball
	for b in [[12.4, -12.0, Color(0.9, 0.3, 0.25), 0.34], [11.6, -13.4, Color(0.25, 0.6, 0.85), 0.2]]:
		Build.sphere(q, b[3], Build.mat(b[2], 0.4, 0.0, 0.0, "plastic"), Vector3(b[0], b[3], b[1]), Vector3.ONE, 20)
	q.washing(6.0, -25.4, 1.2, -26.2, [Color(0.94, 0.93, 0.9), [Color(0.9, 0.88, 0.8), Color(0.7, 0.24, 0.24)], Color(0.4, 0.56, 0.7)])
	q.washing(18.6, -16.4, 14.8, -20.4, [Color(0.92, 0.8, 0.4), Color(0.94, 0.93, 0.9), [Color(0.94, 0.93, 0.9), Color(0.3, 0.5, 0.66)]])
	for t in [[-6.4, -18.6, 0.5], [0.0, -21.6, 0.66], [13.6, -1.6, 0.52], [-13.6, -1.6, 0.52], [-5.6, 27.4, 0.56], [21.4, 2.0, 0.66], [-21.2, 3.0, 0.62]]:
		_tree(q, "blossom", t[0], t[1], t[2])
	_bed(q, 0.0, -17.6, 1.5, 5)
	# Back gardens
	for g in [[-15.6, 18.6], [-15.6, 11.0], [15.6, 18.6], [15.6, 11.0], [15.6, 3.6]]:
		_garden(q, g[0], g[1])

static func _garden(q: Quarter, x: float, z: float) -> void:
	var out := signf(x)
	for k in 3:
		q.put("props/prop_fence", x + out * 2.4, z - 2.3 + k * 2.3, 90.0, 0.92)
	for s in [-1.0, 1.0]:
		q.put("props/prop_fence", x + out * 1.1, z + s * 3.4, 0.0, 0.92)
	Build.box(q, Vector3(2.6, 0.14, 5.0), Build.mat(Color(0.34, 0.25, 0.18), 0.95, 0.0, 0.0, "dirt"), Vector3(x + out * 0.6, 0.02, z))
	var what: String = ["bush", "flower"][absi(int(x + z)) % 2]
	for i in 2:
		for j in 5:
			Foliage.single(q, what, Vector3(x + out * (0.1 + i * 1.0), 0.06, z - 2.0 + j),
				(0.32 if what == "bush" else 0.8) * (0.9 + 0.2 * ((i + j) % 2)), i * 2.0 + j)

## Eight posts, a hat of red and cream, and steps up. Somebody has left their drum.
static func _bandstand(q: Quarter, at: Vector3) -> void:
	var b := StaticBody3D.new()
	q.add_child(b)
	b.position = at
	var white := Build.mat(Color(0.94, 0.92, 0.86), 0.5, 0.05, 0.0, "paint")
	var red := Build.mat(Color(0.7, 0.2, 0.18), 0.5, 0.05, 0.0, "tiles")
	var cream := Build.mat(Color(0.9, 0.84, 0.7), 0.6, 0.0, 0.0, "tiles")
	var brass := Build.mat(Color(0.86, 0.64, 0.28), 0.3, 0.9)
	Build.cyl(b, 4.5, 0.9, Build.mat(Color(0.66, 0.6, 0.54), 0.85, 0.0, 0.0, "masonry"), Vector3(0, 0.45, 0), Vector3(0, 22.5, 0), -1.0, 8)
	Build.cyl(b, 4.7, 0.14, white, Vector3(0, 0.94, 0), Vector3(0, 22.5, 0), -1.0, 8)
	Build.cyl(b, 4.3, 0.06, Build.mat(Color(0.56, 0.4, 0.26), 0.7, 0.0, 0.0, "planks"), Vector3(0, 1.03, 0), Vector3(0, 22.5, 0), -1.0, 8)
	Build.collider_cyl(b, 4.45, 1.06, Vector3(0, 0.53, 0))
	for k in 8:
		var a := k * TAU / 8.0 + TAU / 16.0
		var p := Vector3(sin(a) * 4.1, 0, cos(a) * 4.1)
		Build.cyl(b, 0.12, 3.5, white, p + Vector3(0, 2.75, 0), Vector3.ZERO, 0.09, 12)
		Build.sphere(b, 0.17, brass, p + Vector3(0, 4.4, 0), Vector3(1, 0.7, 1), 12)
		Build.collider_cyl(b, 0.16, 3.5, p + Vector3(0, 2.7, 0))
		var c := a + TAU / 16.0
		var m := Vector3(sin(c), 0, cos(c)) * 3.8
		Build.box(b, Vector3(3.14, 0.3, 0.12), white, m + Vector3(0, 4.3, 0), Vector3(0, rad_to_deg(c), 0))
		for j in 5:
			var arch := absf(j - 2.0) / 2.0
			Build.box(b, Vector3(0.6, 0.16 + 0.34 * arch * arch, 0.06), white,
				m + Basis(Vector3.UP, c) * Vector3((j - 2) * 0.6, 4.1 - 0.17 * arch * arch, 0), Vector3(0, rad_to_deg(c), 0))
		if k == 7:
			continue
		for y in [1.36, 1.92]:
			Build.box(b, Vector3(2.96, 0.08, 0.08), white, m + Vector3(0, y, 0), Vector3(0, rad_to_deg(c), 0))
		for j in 7:
			Build.box(b, Vector3(0.06, 0.6, 0.05), white, m + Basis(Vector3.UP, c) * Vector3((j - 3) * 0.4, 1.64, 0), Vector3(0, rad_to_deg(c), 0))
		Build.collider_box(b, Vector3(2.96, 1.0, 0.16), m + Vector3(0, 1.5, 0), Vector3(0, rad_to_deg(c), 0))
	# The roof, in eight leaves
	for k in 8:
		var c := (k + 1) * TAU / 8.0
		for j in 6:
			var u := j / 6.0
			var r := lerpf(5.0, 0.5, u + 0.08)
			var wide := 2.0 * r * tan(TAU / 16.0) + 0.1
			Build.box(b, Vector3(wide, 0.1, 0.98), red if k % 2 == 0 else cream,
				Vector3(sin(c) * r * 0.92, 4.62 + u * 2.3 - sin(u * PI) * 0.26, cos(c) * r * 0.92), Vector3(28.0, rad_to_deg(c), 0))
	Build.cyl(b, 0.5, 0.5, white, Vector3(0, 6.95, 0), Vector3.ZERO, 0.4, 16)
	Build.sphere(b, 0.5, red, Vector3(0, 7.3, 0), Vector3(1, 0.7, 1), 16)
	Build.sphere(b, 0.18, brass, Vector3(0, 7.8, 0), Vector3.ONE, 12)
	# Steps, and a slope under them that anybody can walk up
	for j in 3:
		Build.box(b, Vector3(2.4, 0.3, 0.42), white, Vector3(0, 0.17 + j * 0.3, 5.45 - j * 0.42))
	Build.collider_box(b, Vector3(2.4, 0.3, 2.3), Vector3(0, 0.38, 5.05), Vector3(28.0, 0, 0))
	Build.light(b, Vector3(0, 3.9, 0), Color(1.0, 0.82, 0.55), 2.0, 12.0)
	Build.sphere(b, 0.2, Build.glow(Color(1.0, 0.84, 0.55), 3.0), Vector3(0, 4.2, 0), Vector3.ONE, 14)
	# What the band left behind
	Build.cyl(b, 0.62, 0.62, Build.mat(Color(0.74, 0.18, 0.16), 0.4, 0.1, 0.0, "paint"), Vector3(-1.5, 1.72, -1.5), Vector3(90, 30, 0), -1.0, 28)
	for s in [-1.0, 1.0]:
		var face := Basis.from_euler(Vector3(PI / 2, deg_to_rad(30), 0))
		Build.cyl(b, 0.56, 0.02, Build.mat(Color(0.93, 0.9, 0.82), 0.8), Vector3(-1.5, 1.72, -1.5) + face * Vector3(0, 0.33 * s, 0),
			Vector3(90, 30, 0), -1.0, 28)
		Build.torus(b, 0.58, 0.68, brass, Vector3(-1.5, 1.72, -1.5) + face * Vector3(0, 0.3 * s, 0), Vector3(90, 30, 0))
	for p in [[1.3, -1.8, 200.0], [2.2, -0.4, 250.0], [0.0, -2.4, 180.0], [-2.4, 0.3, 110.0]]:
		var n := Build.pivot(b, Vector3(p[0], 1.06, p[1]), Vector3(0, p[2], 0))
		var wood := Build.mat(Color(0.46, 0.3, 0.18), 0.7, 0.0, 0.0, "planks_dark")
		Build.box(n, Vector3(0.46, 0.06, 0.46), wood, Vector3(0, 0.48, 0))
		Build.box(n, Vector3(0.46, 0.5, 0.05), wood, Vector3(0, 0.82, -0.21))
		for x in [-0.2, 0.2]:
			for z in [-0.2, 0.2]:
				Build.box(n, Vector3(0.05, 0.46, 0.05), wood, Vector3(x, 0.23, z))
		Build.cyl(n, 0.02, 1.0, brass, Vector3(0, 0.5, 0.75), Vector3.ZERO, -1.0, 6)
		Build.box(n, Vector3(0.5, 0.34, 0.03), brass, Vector3(0, 1.08, 0.78), Vector3(-24, 0, 0))
		Build.box(n, Vector3(0.4, 0.28, 0.01), Build.mat(Color(0.96, 0.94, 0.88), 0.9), Vector3(0, 1.1, 0.8), Vector3(-24, 0, 0))

# ------------------------------------------------------------------ odds and ends
static func _lay(q: Quarter, list: Array) -> void:
	for g in list:
		q.put(g[0], g[1], g[2], g[3], g[4], g[5], g[6] if g.size() > 6 else {})

static func _solid(q: Quarter, at: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = yaw
	return b

static func _polar(a: float, r: float, y := 0.0) -> Vector3:
	return Vector3(sin(deg_to_rad(a)) * r, y, cos(deg_to_rad(a)) * r)

## A rod from one place to another.
static func _rod(p: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sides := 8, shade := false) -> MeshInstance3D:
	var m := Build.cyl(p, r, a.distance_to(b), mat, (a + b) * 0.5, Vector3.ZERO, -1.0, sides)
	var d := (b - a).normalized()
	m.basis = Basis(Quaternion(Vector3.UP, d)) if d.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	if not shade:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## Water, or anything else that lies flat in a round tub.
static func _pool(p: Node3D, at: Vector3, r: float, c: Color, glow := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.06
	m.metallic = 0.25
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	Build.cyl(p, r, 0.06, m, at, Vector3.ZERO, -1.0, 36).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ Mossgate: Honey Row
static func _verdance(q: Quarter) -> void:
	var cobble := Build.mat(Color(0.63, 0.58, 0.5), 0.88, 0.0, 0.0, "cobble")
	var kerb := Build.mat(Color(0.56, 0.56, 0.49), 0.88, 0.0, 0.0, "masonry")
	q.pave(cobble, kerb)
	# The bee tree, with straw skeps hung all round it
	Build.torus(q, 3.0, 3.5, kerb, Vector3(0, 0.3, 0)).scale = Vector3(1, 2.2, 1)
	Build.cyl(q, 3.1, 0.5, Build.mat(Color(0.3, 0.24, 0.15), 0.95, 0.0, 0.0, "dirt"), Vector3(0, 0.22, 0), Vector3.ZERO, -1.0, 32)
	Build.collider_cyl(_solid(q, Vector3.ZERO), 3.45, 0.8, Vector3(0, 0.4, 0))
	_tree(q, "canopy", 0.0, 0.0, 1.12)
	for k in 14:
		Foliage.single(q, "flower", _polar(k * 26.0, 2.3 + 0.4 * (k % 2), 0.45), 0.8, k * 1.3)
	var straw := Build.mat(Color(0.86, 0.66, 0.3), 0.95, 0.0, 0.0, "thatch")
	for k in 7:
		var at := _polar(20.0 + k * 51.4, 3.1 + 0.7 * (k % 2), 3.5 + 0.55 * (k % 3))
		var n := Build.pivot(q, at)
		_rod(n, Vector3(0, 0.5, 0), Vector3(0, 2.6, 0), 0.025, Build.mat(Color(0.7, 0.6, 0.42), 0.9), 5)
		for j in 6:
			var r: float = [0.36, 0.4, 0.38, 0.32, 0.23, 0.11][j]
			Build.torus(n, maxf(r - 0.13, 0.01), r, straw, Vector3(0, -0.4 + j * 0.16, 0))
		Build.cyl(n, 0.3, 0.7, straw, Vector3(0, -0.06, 0), Vector3.ZERO, 0.16, 14)
		Build.cyl(n, 0.09, 0.1, Build.mat(Color(0.12, 0.08, 0.05), 0.9), Vector3(0, -0.26, 0) + Vector3(at.x, 0, at.z).normalized() * 0.37,
			Vector3(90, rad_to_deg(atan2(at.x, at.z)), 0), -1.0, 10)
		Swaying.on(n, 0.05, 0.9 + 0.1 * k)
	# Painted hives between the houses, on legs, with little roofs
	var tints := [Color(0.95, 0.8, 0.4), Color(0.6, 0.8, 0.86), Color(0.94, 0.66, 0.62), Color(0.72, 0.86, 0.6), Color(0.86, 0.76, 0.92),
		Color(0.96, 0.94, 0.86)]
	var wood := Build.mat(Color(0.46, 0.32, 0.2), 0.85, 0.0, 0.0, "planks")
	for k in 12:
		var a: float = [62.0, 102.0, 142.0, 182.0, 222.0, 262.0, 302.0][k % 7] + (7.0 if k > 6 else -3.0)
		var at := _polar(a, 13.4 if k < 7 else 21.4)
		var b := _solid(q, at, a + 180.0)
		Build.collider_box(b, Vector3(0.9, 1.6, 0.8), Vector3(0, 0.8, 0))
		for x in [-0.3, 0.3]:
			for z in [-0.24, 0.24]:
				Build.box(b, Vector3(0.08, 0.4, 0.08), wood, Vector3(x, 0.2, z))
		for j in 2 + k % 2:
			Build.box(b, Vector3(0.82, 0.38, 0.7), Build.mat(tints[(k + j) % 6], 0.6, 0.0, 0.0, "planks"), Vector3(0, 0.6 + j * 0.4, 0))
		var top := 0.86 + (2 + k % 2) * 0.4 - 0.4
		for s in [-1.0, 1.0]:
			Build.box(b, Vector3(0.62, 0.06, 0.92), wood, Vector3(s * 0.24, top + 0.1, 0), Vector3(0, 0, -s * 26.0))
		Build.box(b, Vector3(0.4, 0.05, 0.2), wood, Vector3(0, 0.46, 0.44))
	for g in [Vector3(0, 3.6, 0), _polar(82.0, 13.0, 1.4), _polar(262.0, 13.0, 1.4)]:
		_bees(q, g)
	for a in [22.0, 62.0, 142.0, 222.0, 302.0, 338.0]:
		_bed(q, _polar(a, 7.6).x, _polar(a, 7.6).z, 1.15, int(a), ["flower", "flower", "bush"])
	for p in [[2.4, 24.6], [-2.4, 13.6], [9.8, 0.4], [-9.8, 0.4], [0.0, -9.8]]:
		_lamp(q, p[0], p[1])
	q.lamps([_polar(82.0, 13.8, 5.0), Vector3(1.6, 5.6, 0.6), _polar(322.0, 13.8, 5.0)])
	q.lamps([_polar(162.0, 13.8, 5.4), Vector3(0.4, 5.8, -1.4), _polar(242.0, 13.8, 5.0)])
	_lay(q, [["props/prop_stall", 11.0, 5.4, 262.0, 0.95, Vector3(3.6, 2.6, 1.8), {"canvas_main": Color(0.94, 0.72, 0.2)}],
		["props/prop_barrel", 12.4, 7.8, 0.0, 0.8, Vector3(0.8, 1.0, 0.8)],
		["props/prop_bench", -4.6, 5.2, 140.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_bench", 4.6, -5.0, 318.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["dress/stump", -12.6, -12.4, 30.0, 0.8, Vector3(1.4, 1.0, 1.4)], ["dress/log_pile", -19.6, 1.6, 90.0, 0.9, Vector3(2.2, 1.4, 2.2)],
		["dress/well", 6.6, 10.6, 200.0, 0.9, Vector3(2.0, 2.4, 1.8)],
		["dress/cart", -5.4, 15.8, 160.0, 1.0, Vector3(1.6, 1.2, 2.6)]])
	q.washing(-14.4, 16.4, -10.0, 19.6, [Color(0.94, 0.93, 0.9), [Color(0.94, 0.93, 0.9), Color(0.36, 0.54, 0.34)], Color(0.86, 0.6, 0.3)])

static var _bee: QuadMesh

static func _bees(q: Quarter, at: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.amount = 12
	c.lifetime = 4.0
	c.preprocess = 4.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 1.6
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = 0.6
	c.initial_velocity_max = 1.5
	c.spread = 180.0
	c.orbit_velocity_min = 0.1
	c.orbit_velocity_max = 0.35
	if _bee == null:
		_bee = QuadMesh.new()
		_bee.size = Vector2(0.075, 0.055)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.95, 0.68, 0.14)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_bee.material = m
	c.mesh = _bee
	c.position = at
	c.visibility_range_end = 32.0
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.add_child(c)

# ------------------------------------------------------------------ Frostline: Warmside
static func _tessaly(q: Quarter) -> void:
	var plank := Build.mat(Color(0.52, 0.38, 0.25), 0.85, 0.0, 0.0, "planks")
	var stone := Build.mat(Color(0.46, 0.5, 0.56), 0.9, 0.0, 0.0, "cobble")
	q.pave(stone, Build.mat(Color(0.74, 0.8, 0.88), 0.9, 0.0, 0.0, "masonry"))
	# The spring: a ring of boulders with warm blue water in it, and duckboards round the outside
	var b := _solid(q, Vector3.ZERO)
	Build.cyl(b, 5.4, 0.7, Build.mat(Color(0.3, 0.42, 0.46), 0.8, 0.0, 0.0, "rock"), Vector3(0, 0.1, 0), Vector3.ZERO, 5.1, 40)
	_pool(b, Vector3(0, 0.62, 0), 4.9, Color(0.16, 0.66, 0.74, 0.86), 0.35)
	Build.collider_cyl(b, 5.2, 0.62, Vector3(0, 0.1, 0))
	for k in 22:
		var a := k * 360.0 / 22.0
		if absf(wrapf(a, -180.0, 180.0)) < 12.0:
			continue
		var big := 0.62 + 0.3 * float((k * 7) % 5) / 4.0
		Foliage.single(q, "rock_bare", _polar(a, 5.3, 0.1), big, k * 2.1, Color(0.86, 0.94, 1.05))
		Build.collider_cyl(b, big * 0.8, 1.4, _polar(a, 5.3, 0.5))
	for k in 16:
		Build.box(q, Vector3(2.4, 0.1, 0.5), plank, _polar(k * 22.5 + 11.0, 7.4, 0.1),
			Vector3(0, k * 22.5 + 11.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for g in [Vector3(-2.2, 0.7, 1.4), Vector3(1.8, 0.7, -2.0), Vector3(2.6, 0.7, 1.8), Vector3(-1.4, 0.7, -2.6), Vector3(0.2, 0.7, 0.2)]:
		Cottage._smoke(q, g)
	Build.light(q, Vector3(0, 1.4, 0), Color(0.4, 0.9, 1.0), 2.2, 11.0)
	for k in 3:
		Build.box(b, Vector3(1.8, 0.24, 0.42), plank, Vector3(0, 0.12 + k * 0.24, 6.3 - k * 0.4))
	Build.collider_box(b, Vector3(1.8, 0.24, 1.6), Vector3(0, 0.3, 5.95), Vector3(27.0, 0, 0))
	# Two who never get out
	q.person("spring_1", "Old Sven", "In the spring since Tuesday", Vector3(-2.6, -0.36, -0.8), 40.0,
		{"skin": Color(0.9, 0.7, 0.6), "hair": Color(0.92, 0.92, 0.9), "hair_style": "short", "outfit": "vest",
		"top": Color(0.7, 0.24, 0.2), "beard": true},
		["Lovely in here. I've been in since Tuesday.", "What day is it? No. Don't tell me.", "You go ahead and save the station. I'll keep the water warm."])
	q.person("spring_2", "Mrs Lund", "Also in the spring", Vector3(2.4, -0.36, -1.6), 320.0,
		{"skin": Color(0.86, 0.66, 0.56), "hair": Color(0.6, 0.4, 0.24), "hair_style": "bun", "outfit": "vest",
		"top": Color(0.24, 0.44, 0.62)},
		["He snores. In WATER. It bubbles.", "The trick is never to stand up. The air's still out there.",
		"Pass me that towel. No, the dry one. There isn't a dry one."])
	for p in [[2.6, 24.2], [-2.6, 13.4], [9.6, 4.4], [-9.6, 4.4], [6.4, -8.4], [-6.4, -8.4]]:
		Glacier.lamp(q, Vector3(p[0], 0, p[1]), Color(1.0, 0.8, 0.5))
	q.lamps([_polar(46.0, 13.4, 4.4), Vector3(0, 4.6, 8.6), _polar(314.0, 13.4, 4.4)])
	q.lamps([_polar(136.0, 13.4, 4.4), Vector3(0, 4.4, -9.0), _polar(224.0, 13.4, 4.4)], Color(0.6, 0.9, 1.0))
	_lay(q, [["props/prop_bench", 7.2, 7.4, 225.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_bench", -7.2, 7.4, 135.0, 1.0, Vector3(1.9, 0.9, 0.6)], ["dress/sled", -13.4, 6.0, 20.0, 1.1, Vector3(1.0, 1.0, 3.2)],
		["dress/sled", 14.6, 5.4, 340.0, 1.1, Vector3(1.0, 1.0, 3.2)],
		["dress/log_pile", 5.4, 14.6, 90.0, 0.9, Vector3(2.2, 1.4, 2.2)], ["dress/stump", 6.6, 17.2, 0.0, 0.7, Vector3(1.3, 0.9, 1.3)],
		["props/prop_barrel", -4.6, 18.4, 0.0, 0.85, Vector3(0.8, 1.0, 0.8)],
		["dress/generator", -6.6, -14.6, 20.0, 1.0, Vector3(2.6, 1.5, 1.5)]])
	for t in [[-6.2, 22.6, 0.8], [7.4, 24.6, 0.9], [23.0, 6.4, 1.0], [-22.8, -8.6, 0.9], [6.0, -22.6, 0.9], [-7.4, -22.4, 0.8]]:
		_tree(q, "pine", t[0], t[1], t[2])
	q.washing(-6.6, 11.6, -3.4, 10.2, [[Color(0.94, 0.94, 0.92), Color(0.7, 0.24, 0.22)], [Color(0.94, 0.94, 0.92), Color(0.2, 0.42, 0.6)]], 2.2)
	# A snowman, dressed better than most
	var snow := Build.mat(Color(0.93, 0.96, 1.0), 0.9, 0.0, 0.0, "snow")
	for g in [[0.5, 0.75], [1.3, 0.54], [1.95, 0.36]]:
		Build.sphere(q, g[1], snow, Vector3(4.4, g[0], 12.2), Vector3.ONE, 20)
	Build.torus(q, 0.3, 0.48, Build.mat(Color(0.8, 0.26, 0.2), 0.95, 0.0, 0.0, "quilt"), Vector3(4.4, 1.68, 12.2))
	Build.cyl(q, 0.06, 0.4, Build.mat(Color(0.95, 0.5, 0.14), 0.8), Vector3(4.24, 1.96, 12.62), Vector3(90, -20, 0), 0.01, 8)
	for x in [-0.13, 0.13]:
		Build.sphere(q, 0.045, Build.mat(Color(0.05, 0.05, 0.06), 0.4), Vector3(4.28 + x, 2.08, 12.54), Vector3.ONE, 8)

# ------------------------------------------------------------------ Saltreach: Dyers' Court
static func _solenne(q: Quarter) -> void:
	var slab := Build.mat(Color(0.8, 0.68, 0.5), 0.9, 0.0, 0.0, "slabs")
	q.pave(slab, Build.mat(Color(0.66, 0.5, 0.36), 0.9, 0.0, 0.0, "masonry"))
	var dyes := [Color(0.72, 0.1, 0.12), Color(0.94, 0.62, 0.06), Color(0.1, 0.24, 0.66), Color(0.12, 0.46, 0.3), Color(0.46, 0.14, 0.52),
		Color(0.86, 0.3, 0.42)]
	var clay := Build.mat(Color(0.8, 0.6, 0.42), 0.9, 0.0, 0.0, "plaster")
	var rim := Build.mat(Color(0.56, 0.38, 0.26), 0.8, 0.0, 0.0, "tiles")
	var wood := Build.mat(Color(0.4, 0.26, 0.15), 0.85, 0.0, 0.0, "planks_dark")
	for k in 6:
		var at := Vector3(-3.9 + (k % 3) * 3.9, 0, 1.0 if k < 3 else -4.4)
		var b := _solid(q, at)
		Build.cyl(b, 1.62, 0.84, clay, Vector3(0, 0.42, 0), Vector3.ZERO, 1.52, 32)
		Build.torus(b, 1.3, 1.62, rim, Vector3(0, 0.92, 0))
		_pool(b, Vector3(0, 0.92, 0), 1.4, dyes[k], 0.16)
		Build.collider_cyl(b, 1.58, 1.05, Vector3(0, 0.52, 0))
		_rod(b, Vector3(0.5, 0.7, 0.3), Vector3(-0.9, 2.1, -0.7), 0.05, wood)
	# Long lengths of it hung overhead, roof to roof and pole to pole
	for k in 5:
		var z := -7.6 + k * 3.1
		q.washing(-9.4, z, 9.4, z + (0.8 if k % 2 == 0 else -0.8), [dyes[k], dyes[(k + 2) % 6], [dyes[(k + 4) % 6], Color(0.95, 0.88, 0.7)],
			dyes[(k + 1) % 6], dyes[(k + 3) % 6], [Color(0.95, 0.88, 0.7), dyes[k]], dyes[(k + 5) % 6], dyes[k]], 4.9)
		for x in [-9.4, 9.4]:
			Build.collider_cyl(_solid(q, Vector3(x, 0, z + (0.0 if x < 0.0 else (0.8 if k % 2 == 0 else -0.8)))), 0.14, 5.0, Vector3(0, 2.5, 0))
	# Baskets of colour, dry
	for k in 9:
		var at := Vector3(12.6 - 0.86 * (k % 3), 0.0, 11.6 + 0.86 * (k / 3))
		Build.cyl(q, 0.32, 0.4, Build.mat(Color(0.7, 0.52, 0.3), 0.95, 0.0, 0.0, "weave"), at + Vector3(0, 0.2, 0), Vector3.ZERO, 0.4, 16)
		Build.cyl(q, 0.36, 0.26, Build.mat(dyes[(k * 5) % 6].lightened(0.12), 0.95, 0.0, 0.0, "sand"), at + Vector3(0, 0.5, 0), Vector3.ZERO, 0.03, 18)
	for g in [[-6.6, 9.6, 0], [6.6, 9.2, 2], [-13.6, -13.0, 4]]:
		var n := Build.pivot(q, Vector3(g[0], 0, g[1]), Vector3(0, 30.0 * g[2], 0))
		Build.box(n, Vector3(2.4, 0.04, 1.5), Build.mat(dyes[g[2]], 0.95, 0.0, 0.0, "quilt"), Vector3(0, 0.1, 0))
		for x in [-0.6, 0.5]:
			Build.sphere(n, 0.34, Build.mat(dyes[(int(g[2]) + 3) % 6], 0.95, 0.0, 0.0, "canvas"), Vector3(x, 0.3, 0.2), Vector3(1.2, 0.6, 1), 14)
	for t in [[-6.4, 21.6, 0.8], [23.4, 11.0, 0.9], [-21.8, 13.0, 0.9], [22.6, -1.0, 0.85], [-15.0, -14.6, 0.8], [5.6, -13.0, 0.75]]:
		_tree(q, "palm", t[0], t[1], t[2])
	for p in [[2.8, 24.6], [-2.8, 14.4], [12.2, 1.0], [-12.2, 1.0], [6.0, -11.6], [-5.6, -11.8]]:
		Dunes.lamp(q, Vector3(p[0], 0, p[1]), Color(1.0, 0.78, 0.42))
	_lay(q, [["dress/pots", -12.4, 9.8, 60.0, 1.0, Vector3.ZERO], ["dress/pots", 6.2, -14.2, 200.0, 1.0, Vector3.ZERO],
		["dress/cart", 5.6, 14.8, 200.0, 1.0, Vector3(1.6, 1.2, 2.6)], ["props/prop_barrel", -5.6, 13.4, 0.0, 0.85,
		Vector3(0.8, 1.0, 0.8)]])
	q.person("dyer", "Samira Vat", "Up to the elbows in it", Vector3(-1.9, 0.0, -1.8), 20.0,
		{"skin": Color(0.62, 0.42, 0.3), "hair": Color(0.14, 0.1, 0.08), "hair_style": "bun", "outfit": "vest",
		"top": Color(0.72, 0.16, 0.2), "top2": Color(0.94, 0.66, 0.16), "gloves": Color(0.2, 0.3, 0.7)},
		["Don't fall in the red. We'd never see you again. We'd never see you at all, against that jacket.",
		"Six vats. Six colours. Two arms. You should see my bath.",
		"That sail on the ferry? Mine. That tent? Mine. That camel? ...That was an accident."])

# ------------------------------------------------------------------ Cinder Rest: Kiln Row
static func _embrys(q: Quarter) -> void:
	q.pave(Build.mat(Color(0.34, 0.31, 0.32), 0.88, 0.0, 0.0, "slabs"), Build.mat(Color(0.24, 0.22, 0.24), 0.8, 0.0, 0.0, "basalt"))
	var kiln := q.put("outlands/glass_furnace", 0.0, -14.2, 0.0, 0.6, Vector3(7.4, 7.0, 6.6))
	kiln.name = "Kiln"
	Build.light(q, Vector3(0, 2.4, -8.6), Color(1.0, 0.5, 0.16), 3.0, 14.0)
	var tints := [Color(0.2, 0.85, 0.6), Color(0.3, 0.6, 1.0), Color(1.0, 0.55, 0.16), Color(0.85, 0.3, 0.7), Color(0.95, 0.85, 0.3), Color(0.9, 0.24, 0.2)]
	# Racks of bottles with the light behind them
	var iron := Build.mat(Color(0.2, 0.2, 0.23), 0.55, 0.6)
	for g in [[-6.2, -8.6, 60.0], [6.2, -8.6, 300.0], [5.4, 10.8, 270.0]]:
		var b := _solid(q, Vector3(g[0], 0, g[1]), g[2])
		Build.collider_box(b, Vector3(2.8, 2.1, 0.6), Vector3(0, 1.05, 0))
		for x in [-1.35, 0.0, 1.35]:
			Build.box(b, Vector3(0.08, 2.1, 0.5), iron, Vector3(x, 1.05, 0))
		for j in 3:
			Build.box(b, Vector3(2.8, 0.06, 0.52), iron, Vector3(0, 0.4 + j * 0.66, 0))
			for i in 9:
				var c: Color = tints[(i * 5 + j * 2 + int(g[0])) % 6]
				var tall := 0.3 + 0.14 * float((i * 3 + j) % 3)
				var at := Vector3(-1.2 + i * 0.3, 0.43 + j * 0.66, 0.05 * ((i % 2) * 2 - 1))
				if i == 4:
					continue
				Build.cyl(b, 0.1, tall, Build.glow(c, 1.1), at + Vector3(0, tall * 0.5, 0), Vector3.ZERO, 0.09,
					10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				Build.cyl(b, 0.035, 0.16, Build.glow(c, 1.1), at + Vector3(0, tall + 0.07, 0), Vector3.ZERO, -1.0,
					8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Coloured glass lamps up and down the row, each a slightly different mistake
	for k in 5:
		var z := 20.6 - k * 5.0
		q.lamps([Vector3(-6.0, 4.6, z), Vector3(6.0, 4.6, z - 2.6)], tints[k], 1.7)
	for p in [[3.4, 25.0], [-3.4, 10.8], [3.4, 0.4], [-9.4, -14.6], [9.4, -14.6]]:
		Ashlands.lamp(q, Vector3(p[0], 0, p[1]), Color(1.0, 0.62, 0.3))
	_lay(q, [["outlands/ore_cart", -4.4, 0.0, 10.0, 0.7, Vector3(1.8, 1.6, 2.6)],
		["props/prop_barrel", 5.2, 13.4, 0.0, 0.85, Vector3(0.8, 1.0, 0.8)],
		["props/prop_barrel", 5.9, 12.6, 0.0, 0.85, Vector3(0.8, 1.0, 0.8)],
		["dress/pipe_stack", -5.4, 11.0, 90.0, 0.8, Vector3(1.6, 1.0, 2.4)],
		["props/prop_bench", -4.4, -5.4, 150.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_bench", 4.4, -5.4, 210.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_crate", -6.0, 22.8, 15.0, 0.6, Vector3(1.1, 1.0, 1.1)]])
	# A heap of broken glass, for melting down again
	for k in 14:
		var c: Color = tints[k % 6]
		Carve.crystal(q, 0.16 + 0.05 * (k % 3), 0.7 + 0.3 * (k % 2), Surf.crystal(c),
			Vector3(-9.6 + 0.5 * sin(k * 2.4), 0.12 + 0.03 * k, -18.0 + 0.5 * cos(k * 1.7)),
			Vector3(70.0 * sin(k * 3.1), k * 47.0, 70.0 * cos(k * 1.3)))
	q.washing(-13.4, -4.4, -9.6, -2.6, [Color(0.3, 0.3, 0.34), Color(0.4, 0.38, 0.4), [Color(0.5, 0.48, 0.5), Color(0.2, 0.5, 0.5)]], 2.6)
	q.person("blower", "Vetch Hollow", "Master glassblower", Vector3(2.6, 0.0, -9.4), 20.0,
		{"skin": Color(0.4, 0.27, 0.2), "hair": Color(0.7, 0.7, 0.72), "hair_style": "short", "hat": "goggles", "outfit": "vest",
		"top": Color(0.5, 0.26, 0.16), "gloves": Color(0.3, 0.2, 0.14)},
		["Breathe in, breathe out. Breathe in at the wrong moment and you'll never do it twice.",
		"Every lamp on this row was meant to be a vase.", "Sand goes in, light comes out. I've never got over it."])

# ------------------------------------------------------------------ Lumen Reach: Parasol Row
static func _oriel(q: Quarter) -> void:
	var tile := Build.mat(Color(0.93, 0.9, 0.86), 0.5, 0.0, 0.0, "tiles")
	q.pave(Build.mat(Color(0.92, 0.84, 0.74), 0.8, 0.0, 0.0, "slabs"), Build.mat(Color(0.96, 0.72, 0.66), 0.6, 0.0, 0.0, "tiles"))
	# The lido: raised a step, tiled blue, and nowhere deeper than a frog
	var b := _solid(q, Vector3(0, 0, -1.6))
	var blue := Build.mat(Color(0.16, 0.6, 0.76), 0.3, 0.0, 0.0, "tiles")
	Build.box(b, Vector3(13.4, 0.2, 6.6), blue, Vector3(0, 0.1, 0))
	for g in [[Vector3(14.2, 0.95, 0.5), Vector3(0, 0.47, 3.45)], [Vector3(14.2, 0.95, 0.5), Vector3(0, 0.47, -3.45)],
			[Vector3(0.5, 0.95, 6.6), Vector3(6.85, 0.47, 0)], [Vector3(0.5, 0.95, 6.6), Vector3(-6.85, 0.47, 0)]]:
		Build.box(b, g[0], tile, g[1])
		Build.collider_box(b, g[0], g[1])
		Build.box(b, g[0] * Vector3(1.0, 0.12, 1.0) + Vector3(0.16, 0, 0.16), blue, g[1] + Vector3(0, 0.5, 0))
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.2, 0.78, 0.9, 0.62)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.04
	water.metallic = 0.2
	Build.box(b, Vector3(13.3, 0.05, 6.5), water, Vector3(0, 0.78, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-2.2, 0.0, 2.2]:
		Build.box(b, Vector3(0.14, 0.02, 6.3), Build.mat(Color(0.95, 0.95, 0.95), 0.4), Vector3(x * 2.0, 0.215, 0))
	# Steps in and out, and the board
	for k in 3:
		Build.box(b, Vector3(2.2, 0.3, 0.4), tile, Vector3(-4.0, 0.16 + k * 0.3, 4.7 - k * 0.4))
	Build.collider_box(b, Vector3(2.2, 0.3, 1.9), Vector3(-4.0, 0.36, 4.4), Vector3(32.0, 0, 0))
	var steel := Build.mat(Color(0.8, 0.82, 0.86), 0.25, 0.9)
	Build.box(b, Vector3(1.2, 2.2, 1.0), tile, Vector3(8.0, 1.1, 0))
	Build.collider_box(b, Vector3(1.2, 2.2, 1.0), Vector3(8.0, 1.1, 0))
	Build.box(b, Vector3(3.6, 0.1, 0.8), Build.mat(Color(0.96, 0.8, 0.3), 0.6, 0.0, 0.0, "planks"), Vector3(6.6, 2.28, 0))
	Build.collider_box(b, Vector3(3.6, 0.1, 0.8), Vector3(6.6, 2.28, 0))
	for z in [-0.44, 0.44]:
		_rod(b, Vector3(7.5, 3.2, z), Vector3(8.6, 3.2, z), 0.04, steel)
		_rod(b, Vector3(8.6, 3.2, z), Vector3(9.4, 0.1, z), 0.04, steel)
		_rod(b, Vector3(7.5, 2.3, z), Vector3(7.5, 3.2, z), 0.04, steel)
	for k in 6:
		_rod(b, Vector3(8.75 + 0.1 * k, 2.5 - k * 0.42, -0.44), Vector3(8.75 + 0.1 * k, 2.5 - k * 0.42, 0.44), 0.035, steel)
	Build.collider_box(b, Vector3(0.3, 2.8, 1.2), Vector3(9.05, 1.15, 0), Vector3(0, 0, 38.0))
	# Parasols, all the colours Sunniva could mix, and somewhere to lie under each
	var tints := [Color(0.94, 0.4, 0.36), Color(0.98, 0.74, 0.26), Color(0.26, 0.66, 0.72), Color(0.96, 0.56, 0.68), Color(0.5, 0.74, 0.4),
		Color(0.98, 0.6, 0.24), Color(0.6, 0.5, 0.84)]
	var i := 0
	for g in [[-8.8, 4.6], [-9.6, -5.4], [-4.4, -8.6], [1.0, -9.0], [6.2, -8.2], [10.2, 4.2], [4.6, 6.6]]:
		_parasol(q, Vector3(g[0], 0, g[1]), tints[i])
		var c := Build.pivot(q, Vector3(g[0] + 1.0, 0, g[1] + 0.3), Vector3(0, rad_to_deg(atan2(-g[0], -g[1] - 1.6)), 0))
		_deckchair(c, tints[(i + 2) % 7])
		i += 1
	for g in [[2.6, 5.0, 0.32, 0], [-7.4, 2.4, 0.26, 2]]:
		Build.sphere(q, g[2], Build.mat(tints[g[3]], 0.4, 0.0, 0.0, "plastic"), Vector3(g[0], g[2], g[1]), Vector3.ONE, 20)
	Build.torus(q, 0.3, 0.62, Build.mat(Color(0.96, 0.5, 0.4), 0.4, 0.0, 0.0, "plastic"), Vector3(-2.4, 0.86, -2.8))
	for t in [[-6.6, 22.4, 0.9], [6.4, 25.6, 1.0], [22.8, 2.0, 0.95], [-22.4, -4.0, 0.9], [0.0, -23.6, 1.0]]:
		_tree(q, "palm", t[0], t[1], t[2])
	for p in [[2.8, 24.2], [-2.8, 14.2], [11.8, -3.6], [-11.8, -3.6], [0.0, -12.6]]:
		Tidelands.lamp(q, Vector3(p[0], 0, p[1]))
	q.lamps([_polar(40.0, 14.4, 4.4), Vector3(0.0, 4.2, 9.6), _polar(320.0, 14.4, 4.4)], Color(1.0, 0.76, 0.62))
	_lay(q, [["dress/fish_traps", -11.8, -14.4, 200.0, 1.0, Vector3(1.8, 1.0, 1.1)],
		["dress/rowboat", -14.6, -17.2, 40.0, 1.0, Vector3(1.7, 0.8, 3.6)],
		["props/prop_stall", 3.8, -13.6, 0.0, 0.9, Vector3(3.4, 2.4, 1.7), {"canvas_main": Color(0.96, 0.6, 0.66)}]])
	q.washing(14.0, 11.0, 10.6, 13.8, [[Color(0.96, 0.94, 0.9), Color(0.94, 0.4, 0.36)], [Color(0.96, 0.94, 0.9), Color(0.26, 0.6, 0.72)],
		Color(0.98, 0.8, 0.4)], 2.4)
	q.person("bather", "Uncle Pim", "Third length since breakfast", Vector3(-3.2, -0.1, -2.6), 60.0,
		{"skin": Color(0.72, 0.52, 0.4), "hair": Color(0.3, 0.2, 0.14), "hair_style": "short", "tash": true, "outfit": "vest",
		"top": Color(0.2, 0.36, 0.6), "hat": "goggles"},
		["It's not deep. It's CEREMONIAL.", "I dive at noon. People bring lunch. I've never actually jumped.",
		"Frogs swim free. It's on the sign. There isn't a sign."])

static func _parasol(q: Quarter, at: Vector3, c: Color) -> void:
	_rod(q, at, at + Vector3(0.0, 2.7, 0.0), 0.05, Build.mat(Color(0.93, 0.9, 0.84), 0.5), 10, true)
	Build.cyl(q, 0.36, 0.16, Build.mat(Color(0.8, 0.76, 0.7), 0.9, 0.0, 0.0, "stone"), at + Vector3(0, 0.08, 0), Vector3.ZERO, -1.0, 16)
	for k in 8:
		var a := k * 45.0
		var m := Build.prism(q, Vector3(1.32, 1.62, 0.05), Build.mat(c if k % 2 == 0 else Color(0.97, 0.94, 0.88), 0.85, 0.0, 0.0,
			"canvas"), at + _polar(a, 0.77, 2.52), Vector3(-68.0, a, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Build.sphere(q, 0.08, Build.mat(c, 0.4), at + Vector3(0, 2.86, 0), Vector3.ONE, 10)

static func _deckchair(p: Node3D, c: Color) -> void:
	var wood := Build.mat(Color(0.7, 0.52, 0.34), 0.7, 0.0, 0.0, "planks")
	for x in [-0.34, 0.34]:
		_rod(p, Vector3(x, 0.06, 0.62), Vector3(x, 0.98, -0.6), 0.035, wood)
		_rod(p, Vector3(x, 0.06, -0.5), Vector3(x, 0.52, 0.56), 0.035, wood)
	Build.box(p, Vector3(0.62, 0.04, 0.76), Build.mat(c, 0.9, 0.0, 0.0, "canvas"), Vector3(0, 0.36, 0.16), Vector3(12, 0, 0))
	Build.box(p, Vector3(0.62, 0.04, 0.86), Build.mat(c, 0.9, 0.0, 0.0, "canvas"), Vector3(0, 0.68, -0.4), Vector3(50, 0, 0))

# ------------------------------------------------------------------ Anvilhome: Hobnail Row
static func _gear(p: Node3D, at: Vector3, r: float, teeth: int, mat: Material, hub: Material, deep := 0.24) -> Node3D:
	var g := Build.pivot(p, at)
	Build.torus(g, r * 0.72, r * 0.94, mat, Vector3.ZERO, Vector3(90, 0, 0))
	Build.cyl(g, r * 0.86, deep * 0.7, mat, Vector3.ZERO, Vector3(90, 0, 0), -1.0, maxi(16, teeth * 2))
	for k in teeth:
		var a := k * TAU / teeth
		Build.box(g, Vector3(r * 0.2, r * 0.24, deep), mat, Vector3(cos(a) * r, sin(a) * r, 0), Vector3(0, 0, rad_to_deg(a) - 90.0))
	for k in 5:
		Build.box(g, Vector3(r * 0.12, r * 1.5, deep * 1.1), hub, Vector3.ZERO, Vector3(0, 0, k * 36.0))
	Build.cyl(g, r * 0.2, deep * 1.7, hub, Vector3.ZERO, Vector3(90, 0, 0), -1.0, 16)
	return g

static func _kaldra(q: Quarter) -> void:
	q.pave(Build.mat(Color(0.46, 0.4, 0.36), 0.85, 0.0, 0.0, "slabs"), Build.mat(Color(0.6, 0.42, 0.22), 0.4, 0.8))
	# The big clock: more cog than clock
	var brass := Build.mat(Color(0.82, 0.58, 0.26), 0.32, 0.9)
	var copper := Build.mat(Color(0.7, 0.36, 0.2), 0.38, 0.85)
	var iron := Build.mat(Color(0.24, 0.24, 0.27), 0.55, 0.7)
	var stone := Build.mat(Color(0.5, 0.45, 0.42), 0.9, 0.0, 0.0, "masonry")
	var b := _solid(q, Vector3(0, 0, -13.0))
	b.name = "Clock"
	Build.box(b, Vector3(6.4, 0.9, 4.0), stone, Vector3(0, 0.45, 0))
	Build.box(b, Vector3(5.6, 0.3, 3.4), brass, Vector3(0, 1.0, 0))
	Build.collider_box(b, Vector3(6.2, 9.0, 3.4), Vector3(0, 4.5, 0))
	for x in [-2.5, 2.5]:
		for z in [-1.1, 1.1]:
			Build.box(b, Vector3(0.44, 8.4, 0.44), iron, Vector3(x, 5.2, z))
			for y in [1.7, 4.3, 7.4]:
				Build.box(b, Vector3(0.62, 0.26, 0.62), brass, Vector3(x, y, z))
	for y in [4.3, 9.3]:
		Build.box(b, Vector3(5.6, 0.36, 2.9), iron, Vector3(0, y, 0))
	Build.prism(b, Vector3(6.4, 1.9, 3.4), copper, Vector3(0, 10.4, 0))
	Build.sphere(b, 0.34, brass, Vector3(0, 11.6, 0), Vector3.ONE, 14)
	Build.cyl(b, 2.45, 0.3, Build.mat(Color(0.95, 0.9, 0.78), 0.6, 0.0, 0.0, "enamel"), Vector3(0, 6.8, 1.2), Vector3(90, 0, 0), -1.0, 40)
	Build.torus(b, 2.3, 2.66, brass, Vector3(0, 6.8, 1.34), Vector3(90, 0, 0))
	for k in 12:
		var a := k * TAU / 12.0
		Build.box(b, Vector3(0.14, 0.5 if k % 3 == 0 else 0.28, 0.08), iron, Vector3(sin(a) * 1.94, 6.8 + cos(a) * 1.94, 1.38), Vector3(0, 0, -rad_to_deg(a)))
	for g in [[1.7, 0.16, 0.5], [1.15, 0.22, 0.045]]:
		var hand := Build.pivot(b, Vector3(0, 6.8, 1.46))
		Build.box(hand, Vector3(g[1], g[0], 0.06), iron, Vector3(0, g[0] * 0.42, 0))
		hand.rotation_degrees.z = -100.0 * float(g[0])
		Turning.on(hand, Vector3.BACK, -float(g[2]))
	Build.sphere(b, 0.16, brass, Vector3(0, 6.8, 1.52), Vector3.ONE, 12)
	# Gears below, all really in mesh: the more teeth, the slower
	for g in [[Vector3(-1.15, 2.72, 0.7), 1.12, 14, 1.0], [Vector3(0.95, 2.5, 0.7), 0.8, 10, -1.4], [Vector3(1.95, 3.5, 0.7), 0.48, 6, 2.33]]:
		Turning.on(_gear(b, g[0], g[1], g[2], brass if g[2] != 10 else copper, iron), Vector3.BACK, 0.5 * float(g[3]))
	var bob := Build.pivot(b, Vector3(0, 9.1, -0.7), Vector3(0, 90, 0))
	Build.box(bob, Vector3(0.09, 4.4, 0.09), brass, Vector3(0, -2.2, 0))
	Build.cyl(bob, 0.6, 0.16, copper, Vector3(0, -4.4, 0), Vector3(0, 0, 90), -1.0, 24)
	Swaying.on(bob, 0.26, 1.7)
	Build.light(b, Vector3(0, 6.8, 3.2), Color(1.0, 0.8, 0.5), 2.0, 12.0)
	# Pipes over the row with lamps hung from them
	for z in [19.6, 11.0, 2.0]:
		for x in [-5.0, 5.0]:
			Build.cyl(q, 0.16, 5.2, copper, Vector3(x, 2.6, z), Vector3.ZERO, -1.0, 12)
			Build.torus(q, 0.14, 0.26, brass, Vector3(x, 0.2, z))
			Build.torus(q, 0.14, 0.26, brass, Vector3(x, 4.6, z))
			Build.sphere(q, 0.2, copper, Vector3(x, 5.2, z), Vector3.ONE, 12)
			Build.collider_cyl(_solid(q, Vector3(x, 0, z)), 0.2, 5.0, Vector3(0, 2.5, 0))
		_rod(q, Vector3(-5.0, 5.2, z), Vector3(5.0, 5.2, z), 0.16, copper, 12, true)
		for x in [-2.6, 0.0, 2.6]:
			var lamp := Build.pivot(q, Vector3(x, 5.1, z))
			_rod(lamp, Vector3(0, 0, 0), Vector3(0, -0.6, 0), 0.02, iron, 5)
			Build.cyl(lamp, 0.34, 0.24, copper, Vector3(0, -0.68, 0), Vector3.ZERO, 0.08, 16)
			Build.sphere(lamp, 0.15, Build.glow(Color(1.0, 0.74, 0.4), 3.0), Vector3(0, -0.84, 0), Vector3.ONE, 12)
			Swaying.on(lamp, 0.06, 1.1)
		Build.light(q, Vector3(0, 4.0, z), Color(1.0, 0.74, 0.42), 1.4, 9.0)
	for p in [[-9.0, -14.8], [9.0, -14.8], [3.6, 25.6]]:
		Foundry.lamp(q, Vector3(p[0], 0, p[1]))
	_lay(q, [["dress/cable_reel", 5.8, 22.6, 20.0, 0.9, Vector3(1.6, 1.6, 1.2)],
		["dress/pipe_stack", -5.6, 11.6, 90.0, 0.8, Vector3(1.6, 1.0, 2.4)],
		["props/prop_barrel", 5.6, 10.6, 0.0, 0.85, Vector3(0.8, 1.0, 0.8)],
		["props/prop_crate_wood", -5.8, -1.4, 20.0, 0.8, Vector3(1.1, 1.0, 1.1)],
		["props/prop_bench", -5.4, -8.0, 120.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_bench", 5.4, -8.0, 240.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["dress/generator", 5.8, 0.2, 270.0, 1.0, Vector3(1.5, 1.5, 2.6)],
		["dress/ac_unit", -12.8, -15.6, 40.0, 1.0, Vector3(1.4, 1.4, 1.2)]])
	# Old gears leant against things, too good to melt
	for g in [[-13.0, -3.2, 1.0, 12, 24.0], [13.4, -3.6, 0.8, 10, -30.0], [-4.9, 16.0, 0.6, 8, 80.0]]:
		var n := _gear(q, Vector3(g[0], float(g[2]) * 1.02, g[1]), g[2], g[3], copper, iron)
		n.rotation_degrees = Vector3(-14, g[4], 0)
	q.washing(-13.6, -13.2, -9.6, -18.0, [Color(0.36, 0.4, 0.46), [Color(0.8, 0.76, 0.68), Color(0.6, 0.3, 0.2)], Color(0.5, 0.36, 0.26)], 2.8)

# ------------------------------------------------------------------ the Long Road: Winter Camp
static func _meridian(q: Quarter) -> void:
	q.pave(Build.mat(Color(0.5, 0.42, 0.38), 0.95, 0.0, 0.0, "dirt"), Build.mat(Color(0.56, 0.5, 0.52), 0.9, 0.0, 0.0, "cobble"))
	var hues := [Color(0.62, 0.24, 0.26), Color(0.24, 0.4, 0.5), Color(0.72, 0.5, 0.24), Color(0.44, 0.3, 0.52), Color(0.32, 0.46, 0.34)]
	var wood := Build.mat(Color(0.42, 0.29, 0.19), 0.85, 0.0, 0.0, "planks")
	var bark := Build.mat(Color(0.36, 0.26, 0.2), 0.9, 0.0, 0.0, "bark")
	# The long fire: a trench of it, with a pot over each end and a log to sit on down both sides
	var b := _solid(q, Vector3.ZERO)
	for x in [-1.5, 1.5]:
		var ring := Build.pivot(b, Vector3(x, 0, 0))
		Wayfarers.fire(ring)
		for k in 3:
			var a := k * TAU / 3.0
			_rod(b, Vector3(x + sin(a) * 1.3, 0, cos(a) * 1.3), Vector3(x, 2.7, 0), 0.05, wood, 8, true)
		_rod(b, Vector3(x, 2.6, 0), Vector3(x, 1.7, 0), 0.025, Structures.m_metal(), 6)
		var pot := Build.pivot(b, Vector3(x, 1.4, 0))
		Build.sphere(pot, 0.5, Build.mat(Color(0.13, 0.12, 0.13), 0.6, 0.6), Vector3.ZERO, Vector3(1, 0.78, 1), 20)
		Build.torus(pot, 0.36, 0.5, Build.mat(Color(0.2, 0.18, 0.18), 0.5, 0.7), Vector3(0, 0.26, 0))
		_pool(pot, Vector3(0, 0.27, 0), 0.38, Color(0.72, 0.4, 0.16))
		Cottage._smoke(b, Vector3(x, 2.2, 0))
	Build.collider_box(b, Vector3(5.0, 1.2, 2.2), Vector3(0, 0.6, 0))
	Build.light(b, Vector3(0, 1.8, 0), Color(1.0, 0.6, 0.28), 3.4, 16.0)
	for g in [[0.0, 3.6, 90.0, 4.6], [0.0, -3.6, 90.0, 4.6], [5.0, 0.0, 0.0, 2.4], [-5.0, 0.0, 0.0, 2.4]]:
		var l := _solid(q, Vector3(g[0], 0.3, g[1]), g[2])
		Build.cyl(l, 0.34, g[3], bark, Vector3.ZERO, Vector3(90, 0, 0), 0.3, 14)
		Build.collider_box(l, Vector3(0.6, 0.6, g[3]), Vector3.ZERO)
	for k in 8:
		var a := 22.0 + k * 45.0
		var p := _polar(a, 7.4, 0.09)
		var c: Color = hues[k % 5]
		Build.box(q, Vector3(2.5, 0.05, 1.6), Build.mat(c, 0.95, 0.0, 0.0, "quilt"), p, Vector3(0, a, 0))
		if k % 2 == 0:
			for e in [-0.6, 0.55]:
				Build.sphere(q, 0.36, Build.mat(hues[(k + 2) % 5], 0.95, 0.0, 0.0, "quilt"),
					p + Basis(Vector3.UP, deg_to_rad(a)) * Vector3(e, 0.16, 0.3), Vector3(1.1, 0.5, 0.8), 12)
	# Star banners on tall poles round the ring
	for k in 8:
		var at := _polar(k * 45.0 + 60.0, 11.2)
		_rod(q, at, at + Vector3(0, 5.6, 0), 0.06, wood, 8, true)
		var f := MeshInstance3D.new()
		var m := QuadMesh.new()
		m.size = Vector2(0.9, 2.6)
		m.subdivide_width = 4
		m.subdivide_depth = 8
		m.center_offset = Vector3(0, -1.3, 0)
		f.mesh = m
		f.material_override = cloth([hues[k % 5], Color(0.93, 0.84, 0.6)])
		f.position = at + Vector3(0, 5.4, 0)
		f.rotation_degrees.y = k * 45.0 + 60.0
		q.add_child(f)
		Build.sphere(q, 0.13, Build.glow(Color(1.0, 0.82, 0.5), 2.6), at + Vector3(0, 5.75, 0), Vector3.ONE, 10)
	for k in 4:
		q.lamps([_polar(k * 90.0 + 60.0, 11.2, 5.2), _polar(k * 90.0 + 105.0, 11.2, 5.2)], Color(1.0, 0.76, 0.44), 1.2)
	for p in [[2.4, 24.0], [-2.4, 13.6]]:
		Twilight.lantern_post(q, Vector3(p[0], 0, p[1]))
	# Woollies, parked
	for g in [[-7.2, 19.6, 40.0, 0.95], [-9.8, 21.4, 110.0, 0.8], [21.6, -9.6, 300.0, 1.0]]:
		q.put("outlands/woolly", g[0], g[1], g[2], g[3], Vector3(1.5, 1.8, 2.2))
	q.put("dress/hay_bale", -5.4, 21.8, 20.0, 0.9, Vector3(1.2, 1.0, 1.2))
	_lay(q, [["dress/pots", 5.6, 14.2, 40.0, 1.0, Vector3.ZERO], ["dress/log_pile", -13.6, -3.0, 70.0, 0.9, Vector3(2.2, 1.4, 2.2)],
		["dress/telescope", 3.4, -10.2, 180.0, 1.1, Vector3(0.9, 1.8, 0.9)],
		["props/prop_barrel", 12.6, 5.6, 0.0, 0.85, Vector3(0.8, 1.0, 0.8)],
		["props/prop_crate_wood", -11.4, 7.6, 20.0, 0.8, Vector3(1.1, 1.0, 1.1)], ["dress/shrine", 0.0, -20.6, 0.0, 0.9, Vector3(1.4, 2.0, 1.2)]])
	q.washing(13.0, 11.6, 9.4, 15.8, [hues[1], hues[2], Color(0.9, 0.86, 0.76), hues[3]], 2.6)
	q.person("teller", "Grandmother Lark", "Keeper of the long story", Vector3(0.0, 0.0, -5.0), 0.0,
		{"skin": Color(0.46, 0.31, 0.23), "hair": Color(0.9, 0.9, 0.92), "hair_style": "bun", "outfit": "coat",
		"top": Color(0.42, 0.26, 0.5), "top2": Color(0.86, 0.62, 0.3)},
		["I've been telling one story for forty winters. We're up to the bit with the boat.",
		"Sit. There's a part for a frog coming up. I've been saving it.", "It doesn't have an ending. That's what 'winter' is for."])

# ------------------------------------------------------------------ Stormwatch: The Lee
static func _vesper(q: Quarter) -> void:
	q.pave(Build.mat(Color(0.4, 0.4, 0.44), 0.85, 0.0, 0.0, "slabs"), Build.mat(Color(0.3, 0.32, 0.37), 0.7, 0.1, 0.0, "stone"))
	var wood := Build.mat(Color(0.42, 0.32, 0.26), 0.85, 0.0, 0.0, "planks_dark")
	var copper := Build.mat(Color(0.86, 0.5, 0.3), 0.3, 0.8)
	var rope := Build.mat(Color(0.8, 0.74, 0.6), 0.9)
	# The kite mast, a crow's nest, and every kite Eddy has ever finished
	var b := _solid(q, Vector3.ZERO)
	b.name = "Mast"
	Build.cyl(b, 2.4, 0.7, Build.mat(Color(0.44, 0.44, 0.5), 0.9, 0.0, 0.0, "masonry"), Vector3(0, 0.35, 0), Vector3.ZERO, 2.1, 24)
	Build.cyl(b, 0.32, 9.4, wood, Vector3(0, 5.2, 0), Vector3.ZERO, 0.18, 14)
	Build.collider_cyl(b, 2.2, 0.75, Vector3(0, 0.37, 0))
	Build.collider_cyl(b, 0.4, 9.0, Vector3(0, 5.0, 0))
	Build.cyl(b, 0.8, 0.16, wood, Vector3(0, 7.3, 0), Vector3.ZERO, -1.0, 16)
	Build.torus(b, 0.8, 0.9, copper, Vector3(0, 7.95, 0))
	for k in 8:
		_rod(b, _polar(k * 45.0, 0.8, 7.3), _polar(k * 45.0, 0.86, 7.95), 0.04, wood)
		if k % 2 == 0:
			_rod(b, _polar(k * 45.0, 0.3, 7.0), _polar(k * 45.0 + 8.0, 6.4, 0.1), 0.035, rope, 6)
			Build.sphere(b, 0.4, Build.mat(Color(0.5, 0.5, 0.54), 0.9, 0.0, 0.0, "stone"), _polar(k * 45.0 + 8.0, 6.4, 0.1), Vector3(1.2, 0.7, 1), 12)
	for k in 14:
		_rod(b, Vector3(-0.32, 1.0 + k * 0.44, 0.26), Vector3(0.32, 1.0 + k * 0.44, 0.26), 0.03, wood)
	Build.sphere(b, 0.24, copper, Vector3(0, 10.0, 0), Vector3.ONE, 14)
	Kites.fly(b, Vector3(0, 9.4, 0), [[Color(0.9, 0.26, 0.22), Color(0.96, 0.9, 0.78), 0.3, 13.0],
		[Color(0.98, 0.74, 0.2), Color(0.86, 0.36, 0.16), 0.9, 17.0], [Color(0.2, 0.56, 0.72), Color(0.95, 0.92, 0.84), 1.5, 12.0],
		[Color(0.6, 0.34, 0.66), Color(0.96, 0.7, 0.8), -0.35, 19.0], [Color(0.3, 0.66, 0.4), Color(0.96, 0.86, 0.4), -0.95, 14.0],
		[Color(0.95, 0.5, 0.2), Color(0.24, 0.3, 0.46), 2.1, 16.0]])
	# Every eave tied to the mast by a string of lamps: if the storm takes one it will have to take the lot
	for a in [42.0, 80.0, 120.0, 160.0, 200.0, 240.0, 280.0, 318.0]:
		q.lamps([Vector3(0, 6.9, 0) + _polar(a, 0.9), _polar(a, 15.0, 3.7)], Color(1.0, 0.76, 0.42), 1.35)
	for a in [60.0, 140.0, 220.0, 300.0]:
		Build.light(q, _polar(a, 9.0, 3.4), Color(1.0, 0.72, 0.4), 1.3, 9.0)
	# Wind bells in a row, for the sound of it
	for k in 5:
		var at := _polar(200.0 + k * 16.0, 8.4)
		_rod(q, at, at + Vector3(0, 2.6, 0), 0.06, wood, 8, true)
		var bell := Build.pivot(q, at + Vector3(0, 2.6, 0))
		for j in 4:
			_rod(bell, _polar(j * 90.0, 0.17, -0.2), _polar(j * 90.0, 0.17, -0.8 - 0.14 * j), 0.035, copper, 8)
		Build.cyl(bell, 0.24, 0.05, wood, Vector3(0, -0.16, 0), Vector3.ZERO, -1.0, 14)
		Swaying.on(bell, 0.22, 2.0 + k * 0.23)
	for p in [[2.6, 24.4], [-2.6, 13.6], [9.6, 1.0], [-9.6, 1.0], [0.0, -10.4]]:
		_lamp(q, p[0], p[1])
	var sack := Build.mat(Color(0.56, 0.5, 0.4), 0.95, 0.0, 0.0, "canvas")
	for g in [[12.0, 6.6, 60.0], [-13.8, 1.2, 270.0], [6.0, -14.6, 160.0], [-6.8, 14.8, 330.0]]:
		var n := _solid(q, Vector3(g[0], 0, g[1]), g[2])
		for j in 3:
			for i in 4 - j:
				Build.sphere(n, 0.36, sack, Vector3((i - (3 - j) * 0.5) * 0.66, 0.2 + j * 0.32, 0), Vector3(1.0, 0.56, 0.7), 12)
		Build.collider_box(n, Vector3(2.8, 1.0, 0.7), Vector3(0, 0.5, 0))
	_lay(q, [["props/prop_barrel", 8.4, 12.2, 0.0, 0.95, Vector3(0.9, 1.1, 0.9)],
		["props/prop_barrel", -13.6, 5.4, 0.0, 0.95, Vector3(0.9, 1.1, 0.9)],
		["dress/antenna", -5.2, -20.4, 0.0, 0.9, Vector3(1.0, 3.0, 1.0)], ["dress/rowboat", 14.4, -4.6, 30.0, 1.0, Vector3(1.7, 0.8, 3.6)],
		["props/prop_bench", 4.4, 8.0, 200.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["dress/cable_reel", -4.8, 9.4, 30.0, 0.8, Vector3(1.4, 1.4, 1.0)],
		["dress/generator", 14.6, 9.6, 60.0, 1.0, Vector3(2.6, 1.5, 1.5)]])
	q.washing(-14.2, 9.2, -10.6, 13.4, [Color(0.94, 0.76, 0.24), Color(0.94, 0.76, 0.24), [Color(0.9, 0.9, 0.88), Color(0.3, 0.42, 0.56)]], 2.4)

# ------------------------------------------------------------------ Farthing Halt: Penny Terrace
static func _farthing(q: Quarter) -> void:
	q.pave(Build.mat(Color(0.56, 0.54, 0.54), 0.85, 0.0, 0.0, "cobble"), Build.mat(Color(0.74, 0.72, 0.68), 0.85, 0.0, 0.0, "masonry"))
	# The largest pillar box in the world. It is in the book. Somebody posted them the book
	var b := _solid(q, Vector3(0, 0, -13.4))
	b.name = "PillarBox"
	var red := Build.mat(Color(0.74, 0.12, 0.12), 0.34, 0.12, 0.0, "paint")
	var black := Build.mat(Color(0.08, 0.08, 0.09), 0.5, 0.2, 0.0, "paint")
	var gold := Build.mat(Color(0.9, 0.68, 0.26), 0.3, 0.9)
	Build.cyl(b, 2.9, 0.9, black, Vector3(0, 0.45, 0), Vector3.ZERO, 2.8, 48)
	Build.cyl(b, 2.5, 7.4, red, Vector3(0, 4.6, 0), Vector3.ZERO, -1.0, 48)
	for y in [1.2, 7.7]:
		Build.torus(b, 2.4, 2.72, red, Vector3(0, y, 0))
	Build.cyl(b, 3.0, 0.7, red, Vector3(0, 8.6, 0), Vector3.ZERO, 2.86, 48)
	Build.sphere(b, 2.9, red, Vector3(0, 8.9, 0), Vector3(1, 0.42, 1), 32)
	Build.sphere(b, 0.34, gold, Vector3(0, 10.2, 0), Vector3.ONE, 14)
	Build.collider_cyl(b, 2.85, 9.6, Vector3(0, 4.8, 0))
	Build.box(b, Vector3(2.7, 0.5, 0.3), black, Vector3(0, 7.0, 2.36))
	Build.box(b, Vector3(3.0, 0.18, 0.6), red, Vector3(0, 7.36, 2.5), Vector3(14, 0, 0))
	Build.box(b, Vector3(1.8, 1.3, 0.14), Build.mat(Color(0.95, 0.93, 0.86), 0.6, 0.0, 0.0, "enamel"), Vector3(0, 5.6, 2.46))
	Build.label(b, "NEXT COLLECTION\nEVENTUALLY", Vector3(0, 5.6, 2.56), Color(0.12, 0.12, 0.14), 34, false)
	Build.torus(b, 0.5, 0.62, gold, Vector3(0, 4.2, 2.5), Vector3(90, 0, 0))
	# A door in the bottom for whoever empties it, with a letter stuck half out of the slot
	Build.box(b, Vector3(1.3, 2.1, 0.16), black, Vector3(0, 1.95, 2.46))
	Build.box(b, Vector3(1.1, 1.92, 0.16), red, Vector3(0, 1.94, 2.5))
	Build.sphere(b, 0.08, gold, Vector3(0.36, 1.9, 2.62), Vector3.ONE, 10)
	Build.box(b, Vector3(1.5, 0.05, 1.5), Build.mat(Color(0.96, 0.94, 0.86), 0.9), Vector3(0.3, 7.02, 2.9), Vector3(8, 12, 0))
	Build.light(b, Vector3(0, 6.0, 5.0), Color(1.0, 0.86, 0.66), 1.8, 11.0)
	# Ladder up to the slot
	for x in [-0.3, 0.3]:
		_rod(b, Vector3(-1.7 + x, 0.0, 4.4), Vector3(-1.2 + x, 6.9, 2.6), 0.05, Build.mat(Color(0.7, 0.54, 0.36), 0.8, 0.0, 0.0, "planks"), 8, true)
	for k in 13:
		var u := (k + 0.7) / 13.6
		var at := Vector3(-1.7, 0.0, 4.4).lerp(Vector3(-1.2, 6.9, 2.6), u)
		_rod(b, at - Vector3(0.3, 0, 0), at + Vector3(0.3, 0, 0), 0.03, Build.mat(Color(0.7, 0.54, 0.36), 0.8, 0.0, 0.0, "planks"))
	for p in [[3.4, 25.2], [-3.4, 16.0], [3.4, 9.2], [-3.4, 2.4], [-7.6, -17.0], [7.6, -17.0]]:
		_lamp(q, p[0], p[1])
	for g in [[-5.0, 16.0], [5.0, 16.0], [-5.0, 9.2], [5.0, 9.2]]:
		q.put("outlands/topiary", g[0], g[1], 90.0 if g[0] < 0 else 270.0, 0.62, Vector3(0.9, 1.9, 0.9))
	q.put("outlands/hedge_arc", -7.2, -6.4, 118.0, 0.7, Vector3(5.4, 1.1, 1.0))
	q.put("outlands/hedge_arc", 7.2, -6.4, 242.0, 0.7, Vector3(5.4, 1.1, 1.0))
	# Things left on steps: milk, a pair of boots, parcels nobody has had to carry far
	for g in [[-5.4, 21.2], [5.4, 14.2], [-5.4, 7.4], [5.4, 4.0]]:
		for i in 3:
			Build.cyl(q, 0.07, 0.3, Build.mat(Color(0.96, 0.96, 0.94), 0.2), Vector3(g[0], 0.18, g[1] + i * 0.18), Vector3.ZERO, 0.05, 10)
	_lay(q, [["dress/parcel_heap", -4.6, -3.4, 30.0, 0.7, Vector3(2.0, 1.2, 2.0)],
		["dress/cart", 5.0, -1.6, 190.0, 1.0, Vector3(1.6, 1.2, 2.6)], ["props/prop_bench", -5.6, -10.2, 90.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_bench", 5.6, -10.2, 270.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["dress/flag_line", 0.0, 21.0, 0.0, 1.2, Vector3.ZERO], ["dress/flag_line", 0.0, 12.6, 0.0, 1.2, Vector3.ZERO],
		["dress/flag_line", 0.0, 4.0, 0.0, 1.2, Vector3.ZERO]])
	for g in [[-15.0, 19.4], [-15.0, 12.6], [-15.0, 5.8], [15.0, 19.4], [15.0, 12.6], [15.0, 5.8]]:
		_garden(q, g[0], g[1])
	q.washing(-14.6, -17.6, -17.8, -14.2, [[Color(0.95, 0.94, 0.9), Color(0.7, 0.2, 0.2)], Color(0.3, 0.4, 0.56), Color(0.95, 0.94, 0.9)])
	q.person("collector", "Officer Crimp", "Keeper of the box", Vector3(2.2, 0.0, -8.6), 20.0,
		{"skin": Color(0.84, 0.62, 0.5), "hair": Color(0.3, 0.18, 0.1), "hair_style": "short", "hat": "cap", "outfit": "jacket",
		"top": Color(0.16, 0.24, 0.42), "top2": Color(0.72, 0.16, 0.14), "tash": true},
		["Ninety-one steps up, one letter down. That was Tuesday.", "It holds four million letters. We've had six. One was a sandwich.",
		"They wanted to paint it blue once. ONCE."])

# ------------------------------------------------------------------ the Jubilee: Backstage
static func _jubilee(q: Quarter) -> void:
	q.pave(Build.mat(Color(0.7, 0.58, 0.6), 0.85, 0.0, 0.0, "cobble"), Fairground.m_gold())
	var red := Fairground.m_red()
	var white := Fairground.m_white()
	var gold := Fairground.m_gold()
	# The practice ring: sawdust, a painted kerb, and a rig over it for falling off
	var b := _solid(q, Vector3.ZERO)
	Build.cyl(b, 6.6, 0.12, Build.mat(Color(0.76, 0.58, 0.36), 0.98, 0.0, 0.0, "sand"), Vector3(0, 0.08, 0), Vector3.ZERO, -1.0, 48)
	for k in 28:
		var a := k * 360.0 / 28.0
		if k == 0:
			continue
		var at := _polar(a, 6.7, 0.28)
		Build.box(b, Vector3(1.46, 0.5, 0.5), red if k % 2 == 0 else white, at, Vector3(0, a, 0))
		Build.collider_box(b, Vector3(1.46, 0.5, 0.5), at, Vector3(0, a, 0))
	for x in [-5.0, 5.0]:
		Build.cyl(b, 0.16, 7.6, white, Vector3(x, 3.8, 0), Vector3.ZERO, 0.12, 14)
		for k in 6:
			Build.torus(b, 0.13, 0.19, red, Vector3(x, 0.8 + k * 1.2, 0))
		Build.sphere(b, 0.28, gold, Vector3(x, 7.7, 0), Vector3.ONE, 14)
		Build.collider_cyl(b, 0.22, 7.6, Vector3(x, 3.8, 0))
		Build.box(b, Vector3(1.2, 0.12, 1.2), Build.mat(Color(0.5, 0.36, 0.24), 0.85, 0.0, 0.0, "planks"), Vector3(x * 0.9, 4.9, 0))
		for z in [-1.0, 1.0]:
			_rod(b, Vector3(x, 7.4, 0), Vector3(x * 1.24, 0.1, z * 3.4), 0.03, Build.mat(Color(0.9, 0.86, 0.76), 0.9), 6)
		for k in 11:
			_rod(b, Vector3(x * 1.05, 0.5 + k * 0.42, -0.24), Vector3(x * 1.05, 0.5 + k * 0.42, 0.24), 0.025, gold)
	_rod(b, Vector3(-5.0, 7.2, 0), Vector3(5.0, 7.2, 0), 0.06, gold, 10, true)
	_rod(b, Vector3(-4.6, 5.05, 0), Vector3(4.6, 5.05, 0), 0.03, Build.mat(Color(0.2, 0.2, 0.22), 0.4, 0.8), 6)
	for x in [-1.7, 1.7]:
		var swing := Build.pivot(b, Vector3(x, 7.1, 0), Vector3(0, 90, 0))
		for z in [-0.4, 0.4]:
			_rod(swing, Vector3(z, 0, 0), Vector3(z, -2.4, 0), 0.02, Build.mat(Color(0.92, 0.88, 0.8), 0.9), 5)
		_rod(swing, Vector3(-0.5, -2.4, 0), Vector3(0.5, -2.4, 0), 0.045, gold, 10)
		Swaying.on(swing, 0.5, 1.6 if x < 0.0 else 1.75)
	# The net, which has seen a lot
	var net := Build.mat(Color(0.95, 0.93, 0.86), 0.9)
	for k in 9:
		_rod(b, Vector3(-4.0 + k, 1.7 - 0.3 * sin(k / 8.0 * PI), -2.2), Vector3(-4.0 + k, 1.7 - 0.3 * sin(k / 8.0 * PI), 2.2), 0.015, net, 4)
	for k in 5:
		for j in 8:
			_rod(b, Vector3(-4.0 + j, 1.7 - 0.3 * sin(j / 8.0 * PI), -2.2 + k * 1.1),
				Vector3(-3.0 + j, 1.7 - 0.3 * sin((j + 1) / 8.0 * PI), -2.2 + k * 1.1), 0.015, net, 4)
	for x in [-4.0, 4.0]:
		for z in [-2.2, 2.2]:
			_rod(b, Vector3(x, 0, z), Vector3(x, 1.75, z), 0.05, red, 8, true)
	# Props waiting for their turn
	for k in 5:
		var c: Color = Fairground.TINTS[k % 5]
		Build.sphere(q, 0.34 if k > 0 else 0.7, Build.mat(c, 0.4, 0.0, 0.0, "plastic"),
			Vector3(-3.4 + k * 0.9, 0.36 if k > 0 else 0.72, 4.6 + 0.4 * (k % 2)), Vector3.ONE, 20)
	var tub := Build.pivot(q, Vector3(3.2, 0.12, -4.2))
	Build.cyl(tub, 0.9, 0.9, red, Vector3(0, 0.45, 0), Vector3.ZERO, 0.7, 24)
	Build.torus(tub, 0.62, 0.78, gold, Vector3(0, 0.9, 0))
	for k in 6:
		Build.sphere(tub, 0.12, gold, _polar(k * 60.0, 0.82, 0.46), Vector3.ONE, 10)
	for g in [["fair/popcorn", 9.4, 7.4, 230.0, 1.0, Vector3(1.4, 2.6, 1.2)],
		["fair/balloons", -9.4, 7.4, 120.0, 1.0, Vector3(1.0, 2.6, 1.0)], ["fair/teacup", -20.4, 6.4, 20.0, 0.8, Vector3(2.8, 1.0, 2.8)],
		["fair/ticket_booth", 7.4, 15.2, 250.0, 0.8, Vector3(2.8, 3.0, 2.3)],
		["props/prop_crate_wood", -6.0, 15.0, 20.0, 0.9, Vector3(1.2, 1.1, 1.2)],
		["props/prop_crate_wood", -7.2, 16.0, 50.0, 0.7, Vector3(1.0, 0.9, 1.0)],
		["props/prop_bench", 0.0, -9.0, 0.0, 1.0, Vector3(1.9, 0.9, 0.6)]]:
		q.put(g[0], g[1], g[2], g[3], g[4], g[5])
	for a in [60.0, 100.0, 140.0, 180.0, 220.0, 260.0, 300.0]:
		var p := _polar(a, 11.4)
		q.put("fair/fair_lamp", p.x, p.z, a + 180.0, 0.9, Vector3(0.4, 4.0, 0.4))
	var spots := []
	for k in 8:
		spots.append([q.position + q.basis * _polar(k * 45.0 + 22.0, 12.4, 4.6), q.position + q.basis * _polar(k * 45.0 + 67.0, 12.4, 4.6)])
	Fairground.string_lights(q.get_parent(), spots)
	# Costume day
	q.washing(-13.6, 12.6, -8.4, 17.4, [Color(0.86, 0.2, 0.3), [Color(0.96, 0.9, 0.7), Color(0.5, 0.3, 0.7)], Color(0.2, 0.6, 0.66),
		[Color(0.95, 0.72, 0.2), Color(0.86, 0.2, 0.26)], Color(0.94, 0.94, 0.92)], 2.8)
	q.washing(14.4, -12.6, 10.6, -17.4, [[Color(0.94, 0.94, 0.92), Color(0.86, 0.2, 0.26)], Color(0.96, 0.56, 0.7), Color(0.3, 0.3, 0.6)], 2.8)
	q.person("ringmaster", "Mrs Hoopla", "Ringmaster, mornings", Vector3(-2.0, 0.14, -2.0), 20.0,
		{"skin": Color(0.5, 0.34, 0.26), "hair": Color(0.2, 0.1, 0.1), "hair_style": "curly", "outfit": "coat",
		"top": Color(0.74, 0.14, 0.2), "top2": Color(0.94, 0.74, 0.3)},
		["And AGAIN! And this time, Kevin, through the MIDDLE of it!", "Out front it's magic. Back here it's Tuesday.",
		"You've good balance, for a frog. If the parcels ever dry up, come and see me."])

# ------------------------------------------------------------------ Port Halcyon: Lantern Terrace
static func _halcyon(q: Quarter) -> void:
	var white := Skyport.m_white()
	var gold := Skyport.m_gold()
	q.pave(Build.mat(Color(0.86, 0.78, 0.7), 0.6, 0.0, 0.0, "slabs"), gold)
	# The armillary: five rings inside one another over a pool, none of them quite agreeing about where everything is
	var b := _solid(q, Vector3.ZERO)
	b.name = "Armillary"
	Build.cyl(b, 4.3, 0.7, white, Vector3(0, 0.35, 0), Vector3.ZERO, 4.1, 48)
	Build.torus(b, 3.8, 4.3, gold, Vector3(0, 0.72, 0))
	_pool(b, Vector3(0, 0.66, 0), 3.9, Color(0.26, 0.58, 0.76), 0.1)
	Build.collider_cyl(b, 4.25, 0.8, Vector3(0, 0.4, 0))
	Build.cyl(b, 0.9, 1.6, white, Vector3(0, 1.2, 0), Vector3.ZERO, 0.5, 20)
	Build.collider_cyl(b, 0.8, 7.0, Vector3(0, 3.5, 0))
	Build.cyl(b, 0.14, 1.4, gold, Vector3(0, 2.6, 0), Vector3.ZERO, -1.0, 12)
	var heart := Build.pivot(b, Vector3(0, 6.0, 0))
	Build.sphere(heart, 0.62, Build.glow(Color(1.0, 0.8, 0.46), 3.0), Vector3.ZERO, Vector3.ONE, 20)
	for g in [[2.9, 0.16, Vector3(0, 0, 0), Vector3(0.2, 1.0, 0.0), 0.16], [2.5, 0.13, Vector3(66, 0, 0), Vector3(1.0, 0.1, 0.0), 0.23],
			[2.12, 0.11, Vector3(0, 0, 62), Vector3(0.0, 0.3, 1.0), -0.31], [1.74, 0.1, Vector3(40, 0, 40), Vector3(1.0, 0.0, 0.6), 0.4],
			[1.36, 0.08, Vector3(-50, 0, 20), Vector3(0.4, 1.0, 0.2), -0.52]]:
		var ring := Build.pivot(heart, Vector3.ZERO, g[2])
		Build.torus(ring, float(g[0]) - float(g[1]), g[0], gold)
		for k in 12 if g[0] > 2.4 else 0:
			Build.box(ring, Vector3(0.05, 0.3, 0.24), gold, _polar(k * 30.0, float(g[0]) - 0.04), Vector3(0, k * 30.0, 0))
		var bead := Build.sphere(ring, float(g[1]) * 1.7, Build.mat([Color(0.3, 0.7, 0.4), Color(0.35, 0.6, 0.95), Color(0.9, 0.5, 0.36),
			Color(0.8, 0.8, 0.9), Color(0.92, 0.76, 0.4)][int(float(g[0]) * 2.0) % 5], 0.4, 0.2), Vector3(float(g[0]) - 0.06, 0, 0),
			Vector3.ONE, 16)
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Turning.on(ring, (g[3] as Vector3).normalized(), g[4])
	Build.light(b, Vector3(0, 6.0, 0), Color(1.0, 0.8, 0.5), 3.2, 20.0)
	for k in 8:
		_rod(b, _polar(k * 45.0, 3.4, 0.7), _polar(k * 45.0, 2.3, 1.5), 0.04, Build.mat(Color(0.7, 0.88, 0.95, 0.6), 0.05, 0.1), 6)
	# Paper lanterns by the hundred, house to house
	var hues := [Color(1.0, 0.62, 0.36), Color(1.0, 0.8, 0.44), Color(0.98, 0.5, 0.56), Color(0.7, 0.6, 1.0), Color(0.5, 0.86, 0.9)]
	for k in 8:
		var a := 40.0 + k * 40.0
		if k < 7:
			q.lamps([_polar(a, 14.2, 6.0), _polar(a + 20.0, 12.6, 5.2), _polar(a + 40.0, 14.2, 6.0)], hues[k % 5], 1.1)
		q.lamps([_polar(a, 14.2, 6.2), _polar(a, 3.0, 7.4)], hues[(k + 2) % 5], 1.4)
	# Pavement tables
	for g in [[24.0, 8.6, 0], [100.0, 8.4, 1], [184.0, 8.6, 2], [262.0, 8.4, 3], [336.0, 8.6, 4]]:
		var at := _polar(g[0], g[1])
		_parasol(q, at, [Color(0.86, 0.32, 0.3), Color(0.2, 0.5, 0.62), Color(0.92, 0.66, 0.26), Color(0.56, 0.4, 0.72), Color(0.3, 0.58, 0.42)][g[2]])
		var t := _solid(q, at)
		Build.collider_cyl(t, 0.6, 1.0, Vector3(0, 0.5, 0))
		Build.cyl(t, 0.62, 0.07, white, Vector3(0, 0.82, 0), Vector3.ZERO, -1.0, 24)
		Build.torus(t, 0.58, 0.66, gold, Vector3(0, 0.82, 0))
		for j in 3:
			var st := _polar(j * 120.0 + float(g[0]), 1.12)
			Build.cyl(t, 0.26, 0.09, Build.mat(Color(0.62, 0.3, 0.3), 0.7, 0.0, 0.0, "leather"), st + Vector3(0, 0.52, 0), Vector3.ZERO, 0.24, 16)
			Build.cyl(t, 0.04, 0.5, gold, st + Vector3(0, 0.25, 0), Vector3.ZERO, -1.0, 8)
		for j in 2:
			Build.cyl(t, 0.07, 0.12, white, Vector3(0.28 * (1 - 2 * j), 0.92, 0.14), Vector3.ZERO, 0.09, 10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for a in [60.0, 100.0, 140.0, 180.0, 220.0, 260.0, 300.0]:
		Skyport.planter(q, _polar(a, 12.8), rng)
		var p := _polar(a, 21.6)
		_tree(q, "blossom", p.x, p.z, 0.5)
	for p in [[3.2, 22.6], [-3.2, 15.0], [10.6, 5.0], [-10.6, 5.0], [6.2, -10.4], [-6.2, -10.4]]:
		Skyport.lamp(q, Vector3(p[0], 0, p[1]))
	_lay(q, [["dress/telescope", -8.4, 21.6, 320.0, 1.1, Vector3(0.9, 1.8, 0.9)],
		["props/prop_bench", 5.6, 11.4, 30.0, 1.0, Vector3(1.9, 0.9, 0.6)],
		["props/prop_bench", -5.6, 11.4, 330.0, 1.0, Vector3(1.9, 0.9, 0.6)], ["dress/pots", 10.0, 16.6, 40.0, 0.9, Vector3.ZERO]])
	q.person("lamplighter", "Bice", "Lights the lanterns. All of them", Vector3(4.4, 0.0, 6.4), 40.0,
		{"skin": Color(0.36, 0.25, 0.19), "hair": Color(0.12, 0.09, 0.07), "hair_style": "curly", "hat": "", "outfit": "vest",
		"top": Color(0.24, 0.3, 0.52), "top2": Color(0.95, 0.72, 0.3)},
		["Four hundred and twelve lanterns. By the time I've lit the last one it's morning.",
		"The ring in the middle tells you where every world is. It's wrong about all of them. Beautifully wrong.",
		"Mind the edge. We put a rail up. Then we put up a sign about the rail."])
