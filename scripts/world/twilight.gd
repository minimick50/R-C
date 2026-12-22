class_name Twilight
extends RefCounted
## Layout, ground height and builders for Meridian, the world at the end of the Builders' map (Episode 8).
## Meridian is tidally locked: one face always in sun, one always in night. Life clings to the twilight
## band between. The south of the map leans to the day side: gold grass, sun-glass and the Wayfarers'
## camp, where pilgrims have walked the Long Road for generations. A great ridge, the Dusk Wall, runs
## across the map; the only way through is the Dusk Gate, a Builder hardlight seal in a narrow canyon,
## which opens when the three waystones along the road are rung. North of it lies the night side: violet
## frost moss, the Krell Board's tollhouse and survey beacons, and the Lantern, the Builders' tower at
## the end of the road, where Crane waits in the Executor.

const HALF := 200.0
const RES := 170

const LANDING := Vector2(-130, 140)
const CAMP := Vector2(-60, 100)
const CAMP_GATE := Vector2(-92, 118)
const WAYSTONES := [Vector2(-140, 42), Vector2(-8, 74), Vector2(104, 110)]
const LOST_LANTERNS := [Vector2(126, 52), Vector2(156, 84), Vector2(-162, 92), Vector2(30, 152), Vector2(-96, 30)]
const GATE_X := 20.0
const TOLLHOUSE := Vector2(70, -84)
const BEACONS := [Vector2(112, -58), Vector2(28, -124), Vector2(130, -132)]
const COLLECTOR := Vector2(152, -28)
const LANTERN := Vector2(-64, -126)

const LOW_H := 2.0
const NORTH_H := 6.0
const RIDGE_H := 34.0
const ARENA_R := 30.0

const ZONES := [
	[Vector2(-130, 140), 18.0, 2.0, 12.0],
	[Vector2(-60, 100), 30.0, 2.4, 14.0],
	[Vector2(-140, 42), 8.0, 2.2, 8.0],
	[Vector2(-8, 74), 8.0, 2.2, 8.0],
	[Vector2(104, 110), 8.0, 2.2, 8.0],
	[Vector2(70, -84), 26.0, 6.0, 10.0],
	[Vector2(112, -58), 6.0, 6.0, 6.0],
	[Vector2(28, -124), 6.0, 6.0, 6.0],
	[Vector2(130, -132), 6.0, 6.0, 6.0],
	[Vector2(152, -28), 14.0, 6.0, 8.0],
]

const PATHS := [
	[Vector2(-130, 126), Vector2(-112, 120), Vector2(-92, 116), Vector2(-80, 108)],
	[Vector2(-80, 84), Vector2(-118, 62), Vector2(-140, 50)],
	[Vector2(-44, 84), Vector2(-14, 76)],
	[Vector2(-34, 96), Vector2(20, 100), Vector2(64, 106), Vector2(96, 110)],
	[Vector2(-8, 66), Vector2(10, 36), Vector2(20, 14)],
	[Vector2(20, 14), Vector2(20, -34)],
	[Vector2(20, -34), Vector2(44, -60), Vector2(62, -76)],
	[Vector2(84, -76), Vector2(106, -62)],
	[Vector2(62, -98), Vector2(36, -118)],
	[Vector2(84, -96), Vector2(124, -126)],
	[Vector2(20, -34), Vector2(-20, -60), Vector2(-50, -88), Vector2(-62, -94)],
	[Vector2(92, -66), Vector2(130, -40), Vector2(148, -30)],
	[Vector2(104, 104), Vector2(124, 70), Vector2(128, 54)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 8181
	_noise.frequency = 0.008
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 8383
	_detail.frequency = 0.07

## The spine of the Dusk Wall: south of it is the day side, north is the night side.
static func ridge_z(x: float) -> float:
	return -10.0 + sin(x * 0.018) * 7.0 + sin(x * 0.045 + 0.7) * 3.0

static func north_side(p: Vector2) -> bool:
	return p.y < ridge_z(p.x)

## The Dusk Gate: the hardlight seal across the canyon through the ridge.
static func gate_point() -> Vector3:
	return Vector3(GATE_X, height_at(GATE_X, ridge_z(GATE_X)), ridge_z(GATE_X))

static func height_at(x: float, z: float) -> float:
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var pd := path_distance(p)
	var rz := ridge_z(x)
	var base := LOW_H + n * 5.0 + _detail.get_noise_2d(x, z) * 0.3
	var north := NORTH_H + n * 3.0 + _detail.get_noise_2d(x * 0.6, z * 0.6) * 0.4
	var h := lerpf(north, base, smoothstep(rz - 16.0, rz + 16.0, z))
	if pd < 6.0:
		var flat := lerpf(NORTH_H + n * 0.6, LOW_H + n * 0.8, smoothstep(rz - 16.0, rz + 16.0, z))
		h = lerpf(h, flat, (1.0 - smoothstep(1.5, 6.0, pd)) * 0.85)
	elif pd > 9.0:
		h += pow(maxf(0.0, _noise.get_noise_2d(x * 1.6 + 30.0, z * 1.6)), 2.0) * 22.0 * smoothstep(9.0, 16.0, pd)
	# The Dusk Wall, cut through by one canyon at the gate
	var across := absf(z - rz)
	var wall := (1.0 - smoothstep(6.0, 16.0, across)) * (RIDGE_H + _noise.get_noise_2d(x * 2.0, 5.0) * 8.0)
	var gx := absf(x - GATE_X)
	wall *= smoothstep(6.0, 13.0, gx)
	h = maxf(h, h + wall)
	# Cliffs round the edge of the map
	var side := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, side - 160.0) / 40.0, 1.4) * 50.0
	# The Lantern plaza: a flat round floor with a low stone rim, open to the south
	var ld := p.distance_to(LANTERN)
	if ld < 62.0:
		var rim := smoothstep(ARENA_R + 1.0, ARENA_R + 5.0, ld) * (1.0 - smoothstep(36.0, 58.0, ld)) * 12.0
		var ax := absf(p.x - LANTERN.x)
		if p.y > LANTERN.y and ax < 7.0:
			rim *= smoothstep(4.0, 7.0, ax)
		h = lerpf(h, NORTH_H, 1.0 - smoothstep(ARENA_R, ARENA_R + 8.0, ld)) + rim
	for zone in ZONES:
		var d := p.distance_to(zone[0])
		var w := 1.0 - smoothstep(zone[1], zone[1] + zone[3], d)
		h = lerpf(h, zone[2], w)
	return h

static func path_distance(p: Vector2) -> float:
	var best := 1e9
	for path in PATHS:
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var ab := b - a
			var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * t))
	return best

static func in_zone(p: Vector2, margin := 0.0) -> bool:
	for zone in ZONES:
		if p.distance_to(zone[0]) < zone[1] + margin:
			return true
	return p.distance_to(LANTERN) < ARENA_R + 28.0 + margin

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var p := Vector2(x, z)
	var rz := ridge_z(x)
	# Day side: gold grass; night side: violet frost moss; blended across the twilight
	var day := Color(0.62, 0.5, 0.24).lerp(Color(0.72, 0.6, 0.3), n)
	var night := Color(0.26, 0.24, 0.4).lerp(Color(0.34, 0.32, 0.5), n)
	var c := night.lerp(day, smoothstep(rz - 10.0, rz + 40.0, z))
	if p.distance_to(CAMP) < 32.0:
		c = c.lerp(Color(0.55, 0.44, 0.28), 0.5)
	if pd < 4.0:
		var road := Color(0.7, 0.66, 0.6) if z > rz else Color(0.5, 0.5, 0.58)
		c = c.lerp(road, (1.0 - smoothstep(2.0, 4.0, pd)) * 0.8)
	var across := absf(z - rz)
	if across < 14.0 and h > LOW_H + 8.0:
		c = Color(0.3, 0.26, 0.32).lerp(Color(0.4, 0.33, 0.36), n)
	var high := (LOW_H + 10.0) if z > rz else (NORTH_H + 10.0)
	if h > high:
		c = c.lerp(Color(0.32, 0.28, 0.36), clampf((h - high) / 12.0, 0.0, 0.8))
	if p.distance_to(LANTERN) < ARENA_R + 1.0:
		c = Color(0.36, 0.34, 0.42).lerp(Color(0.44, 0.4, 0.46), n)
	if p.distance_to(TOLLHOUSE) < 24.0:
		c = Color(0.3, 0.31, 0.35).lerp(Color(0.36, 0.36, 0.4), n)
	return c

# ================================================================== materials
static func m_stone() -> Material:
	return Build.mat(Color(0.5, 0.47, 0.5), 0.85, 0.05)

static func m_basalt() -> Material:
	return Build.mat(Color(0.18, 0.16, 0.22), 0.8, 0.1)

static func m_brass() -> Material:
	return Build.mat(Color(0.82, 0.6, 0.3), 0.3, 0.85)

static func m_canvas(c: Color) -> Material:
	return Build.mat(c, 0.9)

static func m_wood() -> Material:
	return Build.mat(Color(0.36, 0.24, 0.16), 0.9)

static func m_steel() -> Material:
	return Build.mat(Color(0.42, 0.43, 0.46), 0.4, 0.75)

static func m_dark() -> Material:
	return Build.mat(Color(0.12, 0.12, 0.14), 0.5, 0.6)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_lamp() -> Material:
	return Build.glow(Color(1.0, 0.78, 0.42), 3.0)

static func m_dusk() -> Material:
	return Build.glow(Color(0.6, 0.5, 1.0, 0.9), 2.0)

# ================================================================== builders
## A Wayfarer tent: a patched canvas cone on poles, with a prayer-banner on top. Returns the door point.
static func tent(parent: Node3D, pos: Vector3, yaw: float, r: float, cloth: Color, sign_text := "") -> Vector3:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.cyl(root, r * 1.05, 0.3, m_wood(), Vector3(0, 0.15, 0), Vector3.ZERO, -1.0, 10)
	var cone := Build.cyl(root, r, r * 1.4, m_canvas(cloth), Vector3(0, r * 0.7 + 0.9, 0), Vector3.ZERO, 0.15, 10)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Build.cyl(root, r * 1.02, 0.4, m_canvas(cloth.darkened(0.3)), Vector3(0, 0.9, 0), Vector3.ZERO, r * 1.02, 10)
	Build.cyl(root, 0.06, 1.4, m_wood(), Vector3(0, r * 1.4 + 0.9, 0))
	Build.box(root, Vector3(0.05, 0.5, 0.8), m_canvas(cloth.lightened(0.3)), Vector3(0, r * 1.4 + 1.3, 0.4))
	Build.box(root, Vector3(1.2, 1.8, 0.1), m_dark(), Vector3(0, 1.2, r * 0.9), Vector3(-26, 0, 0))
	Build.collider_cyl(body, r * 0.9, r * 1.2, Vector3(0, r * 0.6, 0))
	Build.sphere(root, 0.22, m_lamp(), Vector3(0.9, 2.0, r * 0.95), Vector3.ONE, 8)
	Build.light(root, Vector3(0.9, 2.0, r + 0.6), Color(1.0, 0.75, 0.45), 1.0, 7.0)
	if sign_text != "":
		Build.label(root, sign_text, Vector3(0, r * 1.4 + 2.4, 0), cloth.lightened(0.4), 72)
	return root.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, r + 1.6)

## A Wayfarer paper lantern on a crooked pole.
static func lantern_post(parent: Node3D, pos: Vector3, color := Color(1.0, 0.75, 0.42)) -> void:
	Build.cyl(parent, 0.07, 3.2, m_wood(), pos + Vector3(0, 1.6, 0), Vector3(0, 0, 4), 0.05, 6)
	Build.box(parent, Vector3(0.8, 0.06, 0.06), m_wood(), pos + Vector3(0.35, 3.1, 0))
	Build.cyl(parent, 0.2, 0.5, Build.glow(color, 2.6), pos + Vector3(0.7, 2.7, 0), Vector3.ZERO, 0.24, 8)
	Build.light(parent, pos + Vector3(0.7, 2.7, 0), color, 1.0, 7.0)

## A Builder road pylon: a slim stone post with a brass cap and a gold light.
static func pylon(parent: Node3D, pos: Vector3) -> void:
	Build.solid_box(parent, Vector3(0.6, 3.6, 0.6), m_stone(), pos + Vector3(0, 1.8, 0))
	Build.box(parent, Vector3(0.75, 0.25, 0.75), m_brass(), pos + Vector3(0, 3.7, 0))
	Build.sphere(parent, 0.22, m_lamp(), pos + Vector3(0, 4.05, 0), Vector3.ONE, 8)
	Build.light(parent, pos + Vector3(0, 4.1, 0), Color(1.0, 0.8, 0.45), 1.0, 9.0)

## Twilight flora: a bundle of tall dark reeds tipped with glowing bulbs.
static func glowreed(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator, night: bool) -> void:
	var stem := Build.mat(Color(0.2, 0.18, 0.24) if night else Color(0.34, 0.3, 0.16), 0.9)
	var bulb_col: Color = [Color(0.6, 0.5, 1.0), Color(0.5, 0.9, 1.0), Color(1.0, 0.55, 0.8)][rng.randi() % 3] if night else [Color(1.0, 0.75, 0.35), Color(1.0, 0.55, 0.3), Color(0.95, 0.9, 0.5)][rng.randi() % 3]
	var bulb := Build.glow(bulb_col, 2.2)
	for k in rng.randi_range(3, 6):
		var h := rng.randf_range(2.0, 4.5) * s
		var off := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)) * s
		var tilt := Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10))
		var st := Build.cyl(parent, 0.06 * s, h, stem, pos + off + Vector3(0, h * 0.5, 0), tilt, 0.03 * s, 5)
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var top := pos + off + (Basis.from_euler(tilt * PI / 180.0) * Vector3(0, h, 0))
		var b := Build.sphere(parent, 0.18 * s, bulb, top, Vector3(1, 1.4, 1), 6)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A sun-glass shard: a tilted slab of natural glass, fused by the day side's heat.
static func sunglass(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var m := Build.mat(Color(0.95, 0.8, 0.5, 0.6), 0.05, 0.3)
	for k in rng.randi_range(1, 3):
		var b := Build.box(parent, Vector3(rng.randf_range(0.4, 1.0), rng.randf_range(1.2, 3.0), rng.randf_range(0.2, 0.5)) * s, m, pos + Vector3(rng.randf_range(-0.8, 0.8), 0.6 * s, rng.randf_range(-0.8, 0.8)), Vector3(rng.randf_range(-25, 25), rng.randf() * 180.0, rng.randf_range(-25, 25)))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A lost Wayfarer lantern (the Episode 8 collectible): a small brass lamp left glowing on a cairn.
static func lost_lantern(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	for k in 3:
		Build.box(root, Vector3(0.9 - k * 0.2, 0.3, 0.8 - k * 0.2), m_stone(), Vector3(0, 0.15 + k * 0.3, 0), Vector3(0, k * 25.0, 0))
	var lamp := Build.pivot(root, Vector3(0, 1.2, 0))
	lamp.name = "Spin"
	Build.cyl(lamp, 0.18, 0.4, Build.glow(Color(1.0, 0.75, 0.4), 3.2), Vector3(0, 0.2, 0), Vector3.ZERO, 0.22, 8)
	Build.cyl(lamp, 0.24, 0.06, m_brass(), Vector3(0, 0.44, 0))
	Build.torus(lamp, 0.12, 0.15, m_brass(), Vector3(0, 0.56, 0), Vector3(90, 0, 0))
	Build.light(root, Vector3(0, 1.5, 0), Color(1.0, 0.75, 0.42), 1.4, 6.0)
	return root

## A Krell Board prefab: a grey box building with a yellow stripe and a glowing window band.
static func prefab(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, sign_text := "") -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, size, m_steel(), Vector3(0, size.y * 0.5, 0))
	Build.box(root, Vector3(size.x + 0.1, 0.5, size.z + 0.1), m_krell(), Vector3(0, size.y * 0.35, 0))
	Build.box(root, Vector3(size.x + 0.05, 0.6, size.z + 0.05), Build.glow(Color(0.5, 0.85, 1.0, 0.8), 1.2), Vector3(0, size.y * 0.7, 0))
	Build.box(root, Vector3(size.x + 0.4, 0.3, size.z + 0.4), m_dark(), Vector3(0, size.y + 0.15, 0))
	Build.box(root, Vector3(1.5, minf(2.4, size.y - 0.4), 0.16), m_dark(), Vector3(0, minf(1.2, size.y * 0.5 - 0.2) + 0.05, size.z * 0.5 + 0.06))
	Build.box(root, Vector3(1.8, 0.16, 0.5), m_krell(), Vector3(0, minf(2.6, size.y - 0.2), size.z * 0.5 + 0.2))
	Cottage.module(root, size, 0.0, Color(0.86, 0.62, 0.2))
	Build.collider_box(body, size, Vector3(0, size.y * 0.5, 0))
	if sign_text != "":
		Build.label(root, sign_text, Vector3(0, size.y + 1.6, 0), Color(1.0, 0.8, 0.3), 56)

## The Lantern: the Builders' tower at the end of the road, a tapering stone spire ringed in brass
## with a great glass lamp at the top. Returns the lamp node (dark until the end of the episode).
static func lantern_tower(parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.cyl(root, 11.0, 4.0, m_basalt(), Vector3(0, 2.0, 0), Vector3.ZERO, 12.0, 12)
	var t := Build.cyl(root, 4.0, 60.0, m_stone(), Vector3(0, 34.0, 0), Vector3.ZERO, 7.5, 12)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 5:
		Build.torus(root, 7.6 - k * 0.75, 8.4 - k * 0.75, m_brass(), Vector3(0, 8.0 + k * 11.0, 0))
	Build.cyl(root, 5.4, 1.2, m_brass(), Vector3(0, 64.6, 0))
	var lamp := Build.sphere(root, 4.6, Build.mat(Color(0.5, 0.48, 0.6, 0.7), 0.05, 0.4), Vector3(0, 69.0, 0), Vector3(1, 1.1, 1), 18)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.prism(root, Vector3(4.0, 6.0, 4.0), m_brass(), Vector3(0, 76.5, 0))
	Build.box(root, Vector3(5.0, 8.0, 0.6), m_dark(), Vector3(0, 6.0, 7.0))
	Build.collider_cyl(body, 11.0, 4.0, Vector3(0, 2.0, 0))
	Build.collider_cyl(body, 7.0, 60.0, Vector3(0, 34.0, 0))
	return lamp
