class_name SerenGarden
extends RefCounted
## The planting of Seren. On the Keepers' terrace: a paved court round the fountain, clipped hedges in a ring, beds of flowers in
## bands of colour, pergolas over the paths, and a lily pool with a Maker standing in it whose stream runs off the edge of the
## world. Borders and blossom on the other islands; and on the Yard, what the Board has done to the same thing.
## Places are metres from the middle of an island.

const PETALS := [Color(1.0, 0.32, 0.5), Color(1.0, 0.82, 0.25), Color(0.45, 0.6, 1.0), Color(1.0, 0.96, 0.9), Color(1.0, 0.48, 0.22), Color(0.66, 0.38, 1.0)]
const POOL := Vector2(-5.0, 22.5)
## Middle of each hedge in the ring, and how long it is of a whole one
const RING := [[97.0, 1.0], [171.5, 0.96], [239.0, 0.7], [351.0, 1.0]]

const GREEN := {"leaf_hedge": Color(0.15, 0.4, 0.22)}

## A heap of cloud, about a metre across: round on top, flat below.
static func cumulus() -> ArrayMesh:
	var st := SurfaceTool.new()
	for b in [[0.0, 0.1, 0.0, 0.62], [0.62, 0.0, 0.1, 0.46], [-0.6, 0.02, -0.08, 0.5], [0.22, 0.04, 0.46, 0.44], [-0.25, 0.0, 0.5, 0.36],
			[0.3, 0.02, -0.44, 0.42], [-0.3, 0.3, 0.05, 0.4], [0.95, -0.05, -0.1, 0.3], [-1.0, -0.05, 0.1, 0.32]]:
		var m := SphereMesh.new()
		m.radius = b[3]
		m.height = float(b[3]) * 2.0
		m.radial_segments = 16
		m.rings = 9
		st.append_from(m, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.72, 1)), Vector3(b[0], b[1], b[2])))
	return st.commit()

static func _c(id: String) -> Vector2:
	return Garden.isle_centre(id)

static func _at(id: String, x: float, z: float, lift := 0.0) -> Vector3:
	var c := _c(id)
	return Garden.point(c.x + x, c.y + z, lift)

static func bare(p: Vector2) -> float:
	var best := Garden.path_distance(p)
	best = minf(best, maxf(0.0, p.distance_to(_c("terrace")) - 7.4))
	best = minf(best, maxf(0.0, p.distance_to(_c("terrace") + POOL) - 3.8))
	return minf(best, maxf(0.0, p.distance_to(_c("heart")) - 21.0))

## Places the scattered trees and boulders leave alone.
static func kept(p: Vector2) -> bool:
	if p.distance_to(_c("terrace") + POOL) < 7.0 or p.distance_to(_c("terrace") + Vector2(-9.0, 30.0)) < 4.0:
		return true
	return p.distance_to(_c("landing")) < 24.0 or (p.distance_to(_c("heart")) > 27.0 and p.distance_to(_c("heart")) < 36.0)

static func _solid(w: Node3D, id: String, at: Vector3, block: Vector3, s := 1.0, yaw := 0.0, palette := {}) -> StaticBody3D:
	return Structures.stand(w, id, at, block, s, palette, yaw)

## Flowers of one colour in a band: from `a0` to `a1` degrees round (x, z), between two radii.
static func _band(w: Node3D, id: String, mid: Vector2, a0: float, a1: float, r0: float, r1: float, colour: Color,
		rng: RandomNumberGenerator, thick := 1.7, tall := 0.62) -> void:
	var at := []
	var area := deg_to_rad(absf(a1 - a0)) * (r1 * r1 - r0 * r0) * 0.5
	for i in int(area * thick * 2.0):
		var a := deg_to_rad(rng.randf_range(a0, a1))
		var r := sqrt(rng.randf_range(r0 * r0, r1 * r1))
		var x := mid.x + sin(a) * r
		var z := mid.y + cos(a) * r
		var p := _at(id, x, z, -0.03)
		if p.y < Garden.isle_height(id) - 4.0 or Garden.path_distance(Vector2(p.x, p.z)) < 1.9:
			continue
		var s := tall * rng.randf_range(0.6, 1.05)
		at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	if at.is_empty():
		return
	Foliage.scatter(w, Foliage.plant("flower", colour), at, Foliage.make_material(0.12, 0.3), [], false, 95.0)

static func dress(w: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9595
	_terrace(w, rng)
	_landing(w, rng)
	for s in Garden.SPIRES:
		_band(w, s, Vector2.ZERO, 0.0, 360.0, 6.6, 7.8, PETALS[rng.randi() % 6], rng, 1.5)
		_band(w, s, Vector2.ZERO, 0.0, 360.0, 8.0, 9.2, PETALS[rng.randi() % 6], rng, 1.3)
	_heart(w, rng)
	_yard(w, rng)

# ------------------------------------------------------------------ the Keepers' terrace
static func _terrace(w: Node3D, rng: RandomNumberGenerator) -> void:
	var stone := Build.mat(Color(0.93, 0.91, 0.87), 0.7, 0.0, 0.0, "paving")
	var gold := Garden.m_gold()
	Build.cyl(w, 7.4, 0.24, stone, _at("terrace", 0, 0, -0.02), Vector3.ZERO, -1.0, 48).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(w, 7.2, 7.5, gold, _at("terrace", 0, 0, 0.08))
	Build.torus(w, 4.3, 4.45, gold, _at("terrace", 0, 0, 0.09))
	for k in 12:
		var a := k * TAU / 12.0
		var petal := Build.sphere(w, 1.0, Build.mat([Color(0.62, 0.86, 0.82), Color(0.98, 0.83, 0.86)][k % 2], 0.6, 0.0, 0.0, "paving"),
			_at("terrace", sin(a) * 5.85, cos(a) * 5.85, 0.1), Vector3(0.62, 0.02, 1.2), 18)
		petal.rotation.y = a
		petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for path in Garden.PATHS:
		_pave(w, path, 3.0, stone, gold)
	for h in RING:
		var a := deg_to_rad(h[0])
		var body := StaticBody3D.new()
		w.add_child(body)
		body.position = _at("terrace", sin(a) * 10.0, cos(a) * 10.0, -0.05)
		body.rotation.y = a
		var m := Models.place(body, "outlands/hedge_arc", Vector3.ZERO, 0.0, 1.0, GREEN)
		m.scale.x = h[1]
		for q in [-1, 0, 1]:
			var b: float = q * 0.235 * float(h[1])
			Build.collider_box(body, Vector3(2.7 * float(h[1]), 1.0, 0.9), Vector3(sin(b) * 10.0, 0.5, cos(b) * 10.0 - 10.0), Vector3(0, rad_to_deg(b), 0))
		var half: float = 19.0 * float(h[1])
		_band(w, "terrace", Vector2.ZERO, float(h[0]) - half, float(h[0]) + half, 8.3, 9.3, PETALS[rng.randi() % 6], rng, 2.6, 0.5)
		_band(w, "terrace", Vector2.ZERO, float(h[0]) - half - 2.0, float(h[0]) + half + 2.0, 10.7, 11.9, PETALS[rng.randi() % 6], rng, 2.4, 0.6)
		_band(w, "terrace", Vector2.ZERO, float(h[0]) - half - 2.0, float(h[0]) + half + 2.0, 12.1, 13.5, PETALS[rng.randi() % 6], rng, 2.0, 0.72)
	# Arches of roses over the paths
	for p in [[-15.0, 0.4, 90.0], [-19.5, 0.8, 90.0], [-24.0, 1.2, 90.0], [8.8, -8.8, 135.0], [15.4, 9.0, 60.0], [-6.2, -11.6, 28.0], [-8.4, -15.6, 28.0]]:
		var b := StaticBody3D.new()
		w.add_child(b)
		b.position = _at("terrace", p[0], p[1], -0.05)
		b.rotation_degrees.y = p[2]
		Models.place(b, "outlands/pergola", Vector3.ZERO, 0.0, 1.0, GREEN)
		for sx in [-1.0, 1.0]:
			Build.collider_box(b, Vector3(0.45, 2.8, 1.5), Vector3(1.8 * sx, 1.4, 0))
	for t in [[-6.8, 3.4, 110.0], [-6.8, -3.2, 70.0], [7.2, 1.4, 270.0], [3.2, -7.0, 0.0]]:
		_solid(w, "outlands/topiary", _at("terrace", t[0], t[1], 0.05), Vector3(1.2, 2.2, 1.2), 0.9, t[2], GREEN)
	for a in [25.0, 150.0, 300.0]:
		_solid(w, "props/prop_bench", _at("terrace", sin(deg_to_rad(a)) * 6.5, cos(deg_to_rad(a)) * 6.5, 0.08), Vector3(1.9, 0.9, 0.8), 1.0,
			a + 180.0, {"planks_wood": Color(0.95, 0.94, 0.9)})
	_pool(w, rng)
	# Blossom round the rim
	var body2 := StaticBody3D.new()
	w.add_child(body2)
	for t in [[-28.0, 9.0, 1.05], [-25.0, 18.0, 1.2], [-14.0, 27.0, 1.1], [3.5, 29.5, 1.15], [18.5, 24.0, 1.25], [28.5, 5.0, 1.0],
			[28.0, -8.0, 1.2], [9.0, -28.5, 1.1], [-9.0, -29.5, 1.05], [-24.0, -19.0, 1.25], [-30.0, -6.0, 1.0]]:
		var at := _at("terrace", t[0], t[1], -0.15)
		if Garden.path_distance(Vector2(at.x, at.z)) < 3.4 or at.y < 8.0:
			continue
		Foliage.single(w, "blossom", at, t[2], rng.randf() * TAU, [Color(1, 1, 1), Color(1.0, 0.86, 0.95), Color(0.85, 0.98, 1.05)][rng.randi() % 3])
		Build.collider_cyl(body2, 0.4, 5.0, at + Vector3.UP * 2.5)
		_band(w, "terrace", Vector2(t[0], t[1]), 0.0, 360.0, 0.7, 1.7, PETALS[rng.randi() % 6], rng, 2.0, 0.55)
	_petals(w, _at("terrace", 0, 0, 7.0))

## A path in white stone, following the ground, with a gold thread down each side.
static func _pave(w: Node3D, path: Array, wide: float, stone: Material, gold: Material) -> void:
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		if Garden.isle_at(a) == "yard" or Garden.isle_at(b) == "yard" or Garden.isle_at(a) == "landing":
			continue
		var n := maxi(1, int(a.distance_to(b) / 2.6))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			if Garden.isle_at(p) == "" or Garden.isle_at(q) == "":
				continue
			var u := Garden.point(p.x, p.y, 0.03)
			var v := Garden.point(q.x, q.y, 0.03)
			var d := v - u
			var turn := Vector3(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0)
			Build.box(w, Vector3(wide, 0.14, d.length() + 0.06), stone, (u + v) * 0.5, turn).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for s in [-1.0, 1.0]:
				var side := d.cross(Vector3.UP).normalized() * (wide * 0.5 - 0.12) * float(s)
				Build.box(w, Vector3(0.09, 0.17, d.length() + 0.06), gold, (u + v) * 0.5 + side,
					turn).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The lily pool, the Maker who stands in it, and the stream that runs from it to the edge.
static func _pool(w: Node3D, rng: RandomNumberGenerator) -> void:
	var water := Build.mat(Color(0.42, 0.8, 0.88, 0.78), 0.04, 0.2)
	var at := _at("terrace", POOL.x, POOL.y)
	Build.torus(w, 3.45, 3.95, Garden.m_stone(), at + Vector3(0, 0.1, 0))
	Build.cyl(w, 3.6, 0.1, water, at + Vector3(0, 0.12, 0), Vector3.ZERO, -1.0, 32).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid(w, "outlands/maker_statue", at + Vector3(0, 0.02, 0), Vector3(2.2, 5.0, 2.2), 0.95, rad_to_deg(atan2(-POOL.x, -POOL.y)),
		{"glow_cool": Color(0.6, 1.0, 0.85), "glow_cool:energy": 3.0})
	Build.light(w, at + Vector3(0, 4.0, -2.0), Color(0.6, 1.0, 0.85), 1.6, 8.0)
	for i in 13:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.7, 3.1)
		var p := at + Vector3(sin(a) * r, 0.18, cos(a) * r)
		var pad := Build.cyl(w, rng.randf_range(0.24, 0.42), 0.03, Build.mat(Color(0.2, 0.5, 0.3), 0.6, 0.0, 0.0, "leaf"), p, Vector3.ZERO, -1.0, 14)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 3 == 0:
			Foliage.single(w, "flower", p + Vector3(0, -0.42, 0), 0.42, a).mesh = Foliage.plant("flower", PETALS[i % 6])
	var from := POOL + Vector2(-1.0, 3.3)
	var lip := Vector2(-0.3, 1.0).normalized() * (Garden.isle_radius("terrace") - 2.0)
	for k in 5:
		var p := from.lerp(lip, k / 5.0)
		var q := from.lerp(lip, (k + 1) / 5.0)
		var u := _at("terrace", p.x, p.y, 0.05)
		var v := _at("terrace", q.x, q.y, 0.05)
		var d := v - u
		var turn := Vector3(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0)
		Build.box(w, Vector3(1.3, 0.08, d.length() + 0.1), water, (u + v) * 0.5, turn).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in [-1.0, 1.0]:
			var side := d.cross(Vector3.UP).normalized() * 0.8 * float(s)
			for e in 3:
				Build.sphere(w, 0.26, Garden.m_stone(), u.lerp(v, (e + 0.5) / 3.0) + side + Vector3(0, 0.02, 0), Vector3(1.2, 0.6, 1.5), 10)
	_band(w, "terrace", POOL, 0.0, 360.0, 4.3, 5.4, PETALS[2], rng, 2.2, 0.55)

static func _petals(w: Node3D, at: Vector3) -> void:
	var m := CPUParticles3D.new()
	m.amount = 70
	m.lifetime = 9.0
	m.preprocess = 9.0
	m.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(28, 2, 28)
	m.direction = Vector3(1, -0.4, 0.3)
	m.spread = 30.0
	m.gravity = Vector3(0.05, -0.12, 0.02)
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 0.9
	m.angular_velocity_min = -120.0
	m.angular_velocity_max = 120.0
	m.scale_amount_min = 0.6
	m.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.08)
	m.mesh = q
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(1.0, 0.72, 0.82)
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.roughness = 0.8
	m.material_override = pm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(m)
	m.global_position = at

# ------------------------------------------------------------------ where the Tuppence comes down
static func _landing(w: Node3D, rng: RandomNumberGenerator) -> void:
	Build.cyl(w, 9.6, 0.2, Build.mat(Color(0.9, 0.88, 0.84), 0.7, 0.0, 0.0, "paving"), _at("landing", 0, 1.0, -0.04), Vector3.ZERO, -1.0,
		48).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(w, 9.4, 9.75, Garden.m_gold(), _at("landing", 0, 1.0, 0.05))
	for g in [[150.0, 185.0], [190.0, 232.0], [330.0, 380.0]]:
		_band(w, "landing", Vector2.ZERO, g[0], g[1], 13.0, 14.4, PETALS[rng.randi() % 6], rng, 1.9)
		_band(w, "landing", Vector2.ZERO, g[0], g[1], 14.6, 16.2, PETALS[rng.randi() % 6], rng, 1.7, 0.72)
	for t in [[13.4, 2.6, 270.0], [13.0, -6.6, 270.0]]:
		_solid(w, "outlands/topiary", _at("landing", t[0], t[1], -0.03), Vector3(1.2, 2.2, 1.2), 0.95, t[2], GREEN)
	_solid(w, "outlands/maker_statue", _at("landing", -13.4, -9.6, -0.05), Vector3(2.3, 5.2, 2.3), 1.0, 55.0,
		{"glow_cool": Color(0.6, 1.0, 0.85), "glow_cool:energy": 3.0})
	var body := StaticBody3D.new()
	w.add_child(body)
	for t in [[-17.0, 3.0, 1.1], [-12.5, 13.5, 1.0], [12.0, 15.0, 1.15], [8.0, -17.5, 1.0]]:
		var at := _at("landing", t[0], t[1], -0.15)
		if w.has_method("_near_route") and w.call("_near_route", Vector2(at.x, at.z)):
			continue
		Foliage.single(w, "blossom", at, t[2], rng.randf() * TAU, [Color(1, 1, 1), Color(1.0, 0.86, 0.95)][rng.randi() % 2])
		Build.collider_cyl(body, 0.4, 5.0, at + Vector3.UP * 2.5)
		_band(w, "landing", Vector2(t[0], t[1]), 0.0, 360.0, 0.7, 1.7, PETALS[rng.randi() % 6], rng, 2.0, 0.55)

# ------------------------------------------------------------------ the Heartseed's lawn
static func _heart(w: Node3D, rng: RandomNumberGenerator) -> void:
	# A flower laid in stone, thirty paces across, and level with the grass
	var white := Build.mat(Color(0.93, 0.91, 0.87), 0.7, 0.0, 0.0, "paving")
	var tones := [Build.mat(Color(0.96, 0.8, 0.84), 0.7, 0.0, 0.0, "paving"), Build.mat(Color(0.6, 0.84, 0.8), 0.7, 0.0, 0.0, "paving"), white]
	for ring in [[14.5, 12, 3.1, 6.2, 0], [9.6, 12, 2.2, 4.4, 1], [5.6, 6, 1.9, 3.0, 2]]:
		for k in int(ring[1]):
			var a := (k + (0.5 if ring[4] == 1 else 0.0)) * TAU / float(ring[1])
			var p := Build.cyl(w, 1.0, 0.05, tones[ring[4]], _at("heart", sin(a) * float(ring[0]), cos(a) * float(ring[0]),
				0.02 + 0.008 * float(ring[4])), Vector3.ZERO, -1.0, 28)
			p.rotation.y = a
			p.scale = Vector3(ring[2], 1.0, ring[3])
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.cyl(w, 3.2, 0.05, white, _at("heart", 0, 0, 0.05), Vector3.ZERO, -1.0, 36).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in [3.0, 20.8]:
		Build.torus(w, r - 0.12, r + 0.12, Garden.m_gold(), _at("heart", 0, 0, 0.03))
	for k in 18:
		var a := k * 20.0
		if absf(a - 180.0) < 30.0:
			continue
		_band(w, "heart", Vector2.ZERO, a, a + 20.0, 31.6, 33.4, PETALS[k % 6], rng, 1.8, 0.7)
	for k in 9:
		var a := deg_to_rad(20.0 + k * 40.0)
		var at := _at("heart", sin(a) * 33.0, cos(a) * 33.0, -0.2)
		if absf(rad_to_deg(a) - 180.0) < 34.0 or at.y < 8.0 or (w.has_method("_near_route") and w.call("_near_route", Vector2(at.x, at.z))):
			continue
		Foliage.single(w, "blossom", at, rng.randf_range(0.8, 1.0), rng.randf() * TAU, [Color(1, 1, 1), Color(1.0, 0.86, 0.95), Color(0.85, 0.98, 1.05)][k % 3])

# ------------------------------------------------------------------ what the Board does with a garden
static func _yard(w: Node3D, rng: RandomNumberGenerator) -> void:
	var krell := {"plates_steel": Color(0.32, 0.34, 0.38)}
	for g in [["krell/yard_wall", 20.5, -21.0, 40.0, 0.8, Vector3(5.4, 3.8, 1.4)],
		["krell/yard_wall", 25.0, -15.6, 70.0, 0.8, Vector3(5.4, 3.8, 1.4)], ["krell/tank", -25.6, -4.4, 30.0, 0.5, Vector3(3.3, 4.2, 3.3)],
		["krell/tank", -26.4, 1.0, 80.0, 0.5, Vector3(3.3, 4.2, 3.3)], ["outlands/saw_rig", -8.0, 24.0, 200.0, 0.62,
		Vector3(4.0, 3.4, 4.6)],
		["dress/log_pile", -14.6, 21.0, 40.0, 1.3, Vector3(2.8, 1.5, 2.0)], ["dress/log_pile", -1.0, 28.6, 100.0, 1.2, Vector3(2.6, 1.4, 1.8)], ["dress/generator", 22.0, 9.6, 220.0, 1.2, Vector3(2.0, 1.4, 1.2)], ["dress/hover_truck", -6.4, -24.4, 80.0, 1.2, Vector3(2.4, 1.8, 3.3)], ["props/prop_barrel", 24.0, 11.2, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)], ["props/prop_barrel", 24.8, 10.4, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)]]:
		var at := _at("yard", g[1], g[2], -0.05)
		if Garden.path_distance(Vector2(at.x, at.z)) < 3.0 or at.distance_to(Garden.point(Garden.ARK.x,
				Garden.ARK.y)) < 11.0 or (w.has_method("_near_route") and w.call("_near_route", Vector2(at.x, at.z))):
			continue
		_solid(w, g[0], at, g[5], g[4], g[3], krell if String(g[0]).begins_with("krell") else {})
	for k in 11:
		var a := rng.randf() * TAU
		var r := rng.randf_range(17.0, 34.0)
		var at := _at("yard", sin(a) * r, cos(a) * r, -0.05)
		if Garden.path_distance(Vector2(at.x, at.z)) < 3.0 or Vector2(at.x, at.z).distance_to(Garden.ARK) < 12.0 or at.y < 7.0:
			continue
		Models.place(w, "dress/stump", at, rng.randf() * 360.0, rng.randf_range(0.7, 1.0))
	# What is left of the beds
	for b in [[-20.0, 22.0, 3], [14.0, 27.0, 0], [28.0, -2.0, 1], [-30.0, -12.0, 5]]:
		_band(w, "yard", Vector2(b[0], b[1]), 20.0, 250.0, 1.0, 3.6, PETALS[b[2]], rng, 1.0, 0.55)
	# Hoses from the pylons to the ark
	Timber._shapes()
	var hose := Build.mat(Color(0.12, 0.13, 0.15), 0.6, 0.0, 0.0, "rubber")
	for c in Garden.PYLONS:
		var from := Garden.point(c.x, c.y - 2.5, 0.35)
		var to := Garden.point(Garden.ARK.x, Garden.ARK.y, 0.35)
		var run := []
		var last := from
		var n := 12
		for i in range(1, n + 1):
			var t := float(i) / n
			var p := from.lerp(to, t)
			var side := (to - from).cross(Vector3.UP).normalized() * sin(t * PI * 2.0) * 2.6
			p = Garden.point(p.x + side.x, p.z + side.z, 0.16)
			if t > 0.86:
				break
			run.append(Timber._between(last, p, 0.34))
			last = p
		Timber._batch(w, Timber._stick, run, hose)
