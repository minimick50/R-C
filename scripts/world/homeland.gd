class_name Homeland
extends RefCounted
## Layout, ground height and builders for Haven Falls, the highland valley on Verdance where Jax grew up
## (Episode 10). Haven is a river town under a waterfall: the Vega Courier depot, a square with lanterns,
## and a stone bridge over the Haven river. North of the river a long rock shelf, the Ridge, cuts the
## valley in two; the only way through is a gap the Board has closed with a lien field. Beyond it lie the
## Board's Repossession Yard and the Old Launch Field, where the first Verdance colonists landed, and
## where the Receiver has parked to repossess the planet.

const HALF := 200.0
const RES := 170
const WATER_H := 0.0

const LANDING := Vector2(-130, 150)
const HAVEN := Vector2(-56, 104)
const DEPOT := Vector2(-40, 114)
const BRIDGE_X := -60.0
const FALLS := Vector2(-176, 52)
const TOWERS := [Vector2(-138, 24), Vector2(-6, 70), Vector2(78, 34)]
const GATE_X := -20.0
const YARD := Vector2(64, -70)
const LOCKS := [Vector2(48, -58), Vector2(82, -60), Vector2(66, -88)]
const LAUNCH := Vector2(-86, -122)
const BLUFF := Vector2(152, -36)
const PARCELS := [Vector2(-174, 122), Vector2(34, 152), Vector2(128, 84), Vector2(150, -128), Vector2(-20, -84)]

const LOW_H := 3.0
const NORTH_H := 7.0
const RIDGE_H := 26.0
const ARENA_R := 32.0

const ZONES := [
	[Vector2(-130, 150), 16.0, 4.0, 12.0],
	[Vector2(-56, 104), 30.0, 4.0, 12.0],
	[Vector2(-138, 24), 7.0, 3.5, 8.0],
	[Vector2(-6, 70), 7.0, 3.5, 8.0],
	[Vector2(78, 34), 7.0, 3.5, 8.0],
	[Vector2(64, -70), 30.0, 7.0, 10.0],
	[Vector2(152, -36), 14.0, 13.0, 8.0],
]

const PATHS := [
	[Vector2(-130, 138), Vector2(-108, 126), Vector2(-84, 114), Vector2(-66, 108)],
	[Vector2(-60, 82), Vector2(-60, 70), Vector2(-60, 40), Vector2(-60, 28)],
	[Vector2(-60, 28), Vector2(-96, 24), Vector2(-130, 24)],
	[Vector2(-60, 28), Vector2(-38, 22), Vector2(-20, 14)],
	[Vector2(-34, 96), Vector2(-14, 80), Vector2(-6, 74)],
	[Vector2(-20, 14), Vector2(-20, -30)],
	[Vector2(-20, -30), Vector2(10, -46), Vector2(40, -60)],
	[Vector2(-20, -30), Vector2(-40, -60), Vector2(-60, -92), Vector2(-70, -100)],
	[Vector2(90, -62), Vector2(120, -48), Vector2(144, -38)],
	[Vector2(-6, 66), Vector2(15, 70), Vector2(15, 42), Vector2(40, 36), Vector2(70, 36)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 1010
	_noise.frequency = 0.008
	_noise.fractal_octaves = 4
	_detail = FastNoiseLite.new()
	_detail.seed = 1313
	_detail.frequency = 0.06

## The Haven river runs east to west across the south of the valley, from under the falls.
static func river_z(x: float) -> float:
	return 52.0 + sin(x * 0.02) * 7.0 + sin(x * 0.055 + 1.0) * 2.5

static func river_factor(x: float, z: float) -> float:
	if x < FALLS.x - 6.0:
		return 0.0
	var d := absf(z - river_z(x))
	return 1.0 - smoothstep(6.0, 10.0, d)

## The Ridge: south of it is Haven's side of the valley, north of it the Board's.
static func ridge_z(x: float) -> float:
	return -8.0 + sin(x * 0.02) * 6.0 + sin(x * 0.05 + 0.4) * 2.0

static func north_side(p: Vector2) -> bool:
	return p.y < ridge_z(p.x)

static func gate_point() -> Vector3:
	return Vector3(GATE_X, height_at(GATE_X, ridge_z(GATE_X)), ridge_z(GATE_X))

static func height_at(x: float, z: float) -> float:
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var pd := path_distance(p)
	var rz := ridge_z(x)
	var south := LOW_H + n * 6.0 + _detail.get_noise_2d(x, z) * 0.35
	var north := NORTH_H + n * 4.0 + _detail.get_noise_2d(x * 0.6, z * 0.6) * 0.4
	var h := lerpf(north, south, smoothstep(rz - 14.0, rz + 14.0, z))
	if pd < 6.0:
		var flat := lerpf(NORTH_H + n * 0.8, LOW_H + n * 1.0, smoothstep(rz - 14.0, rz + 14.0, z))
		h = lerpf(h, flat, (1.0 - smoothstep(1.5, 6.0, pd)) * 0.85)
	elif pd > 9.0:
		h += pow(maxf(0.0, _noise.get_noise_2d(x * 1.5 + 20.0, z * 1.5)), 2.0) * 18.0 * smoothstep(9.0, 16.0, pd)
	# The Ridge, cut by one gap at the Lien Gate
	var across := absf(z - rz)
	var wall := (1.0 - smoothstep(5.0, 14.0, across)) * (RIDGE_H + _noise.get_noise_2d(x * 2.0, 9.0) * 6.0)
	wall *= smoothstep(5.5, 12.0, absf(x - GATE_X))
	h = maxf(h, h + wall)
	# Cliffs round the map, highest in the west where the falls come over
	var side := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, side - 165.0) / 35.0, 1.4) * 44.0
	if x < -150.0:
		h += pow((-150.0 - x) / 50.0, 1.6) * 30.0 * (1.0 - smoothstep(20.0, 60.0, absf(z - FALLS.y)) * 0.4)
	# The river channel
	var rf := river_factor(x, z)
	if rf > 0.0:
		h = lerpf(h, WATER_H - 2.6, rf)
	# The Old Launch Field: flat, ringed by a low bank, open to the east where the road comes in
	var ld := p.distance_to(LAUNCH)
	if ld < 64.0:
		var rim := smoothstep(ARENA_R + 1.0, ARENA_R + 5.0, ld) * (1.0 - smoothstep(38.0, 60.0, ld)) * 10.0
		var into := Vector2(-60, -92) - LAUNCH
		var ang := absf(wrapf(atan2(p.y - LAUNCH.y, p.x - LAUNCH.x) - atan2(into.y, into.x), -PI, PI))
		rim *= smoothstep(0.12, 0.22, ang)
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
	return p.distance_to(LAUNCH) < ARENA_R + 8.0 + margin

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var p := Vector2(x, z)
	var grass := Color(0.2, 0.46, 0.16).lerp(Color(0.32, 0.58, 0.18), n)
	var c := grass.lerp(Color(0.12, 0.34, 0.18), clampf(_noise.get_noise_2d(x * 3.0, z * 3.0) + 0.3, 0.0, 1.0) * 0.5)
	var dirt := Color(0.48, 0.36, 0.22).lerp(Color(0.4, 0.3, 0.19), n)
	if north_side(p):
		c = c.lerp(Color(0.36, 0.42, 0.22), 0.25)
	if pd < 3.5:
		c = c.lerp(dirt, 1.0 - smoothstep(1.8, 3.5, pd))
	if p.distance_to(HAVEN) < 26.0 or p.distance_to(LANDING) < 11.0:
		c = c.lerp(dirt, 0.3)
	if p.distance_to(YARD) < 30.0:
		c = c.lerp(Color(0.42, 0.4, 0.36).lerp(Color(0.5, 0.47, 0.42), n), 0.75)
	var ld := p.distance_to(LAUNCH)
	if ld < ARENA_R + 0.5:
		c = c.lerp(Color(0.5, 0.5, 0.46).lerp(Color(0.56, 0.55, 0.5), n), 0.7)
		if absf(fmod(ld, 8.0) - 4.0) < 0.3:
			c = c.lerp(Color(0.95, 0.75, 0.3), 0.5)
	if h < WATER_H + 0.6:
		c = c.lerp(Color(0.52, 0.46, 0.33), clampf((WATER_H + 0.6 - h) / 1.5, 0.0, 1.0))
	if h > 16.0:
		c = c.lerp(Color(0.46, 0.44, 0.4), clampf((h - 16.0) / 8.0, 0.0, 1.0))
	return c

# ================================================================== materials
static func m_plaster() -> Material:
	return Build.mat(Color(0.9, 0.84, 0.72), 0.85)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_steel() -> Material:
	return Build.mat(Color(0.4, 0.42, 0.45), 0.4, 0.75)

# ================================================================== builders
## A Haven house: whitewashed walls on a stone footing, a coloured roof and warm windows. Faces +Z.
## Returns the door point.
static func house(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, roof: Color, sign_text := "") -> Vector3:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.global_position = pos
	b.rotation.y = yaw
	Build.box(b, Vector3(size.x + 0.6, 1.4, size.z + 0.6), Structures.m_stone_dark(), Vector3(0, -0.3, 0))
	Build.box(b, Vector3(size.x, size.y, size.z), m_plaster(), Vector3(0, size.y * 0.5 + 0.3, 0))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Build.box(b, Vector3(0.3, size.y + 0.2, 0.3), Structures.m_wood_dark(), Vector3(sx * size.x * 0.5, size.y * 0.5 + 0.3, sz * size.z * 0.5))
	var r := Build.prism(b, Vector3(size.x + 1.2, 2.2, size.z + 1.2), Build.mat(roof, 0.7), Vector3(0, size.y + 1.4, 0))
	r.rotation_degrees.y = 90 if size.z > size.x else 0
	Build.box(b, Vector3(1.4, 2.4, 0.15), Structures.m_wood_dark(), Vector3(0, 1.5, size.z * 0.5 + 0.02))
	for sx in [-1, 1]:
		var w := Build.box(b, Vector3(1.1, 1.0, 0.1), Build.glow(Color(1.0, 0.8, 0.5), 1.2), Vector3(sx * size.x * 0.3, size.y * 0.6 + 0.3, size.z * 0.5 + 0.02))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.box(b, Vector3(1.3, 0.12, 0.3), Structures.m_wood_dark(), Vector3(sx * size.x * 0.3, size.y * 0.6 - 0.25, size.z * 0.5 + 0.1))
		Build.box(b, Vector3(1.1, 0.35, 0.35), Build.mat(Color(0.3, 0.5, 0.2), 0.9), Vector3(sx * size.x * 0.3, size.y * 0.6 - 0.05, size.z * 0.5 + 0.22))
	Build.collider_box(b, Vector3(size.x + 0.6, size.y + 1.4, size.z + 0.6), Vector3(0, size.y * 0.5 - 0.1, 0))
	if sign_text != "":
		Build.label(b, sign_text, Vector3(0, size.y + 0.1, size.z * 0.5 + 0.15), Color(1.0, 0.85, 0.5), 64, false)
	return b.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, size.z * 0.5 + 1.6)

## The Vega Courier depot: a big hangar-house with an orange roof, a landing pad and a parcel rack.
static func depot(parent: Node3D, pos: Vector3, yaw: float) -> Vector3:
	var door := house(parent, pos, yaw, Vector3(12, 5.5, 9), Color(0.95, 0.5, 0.15), "VEGA COURIER CO.")
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var b := StaticBody3D.new()
	root.add_child(b)
	# The courier sign: a big wing-and-parcel badge on a post
	Build.cyl(root, 0.12, 6.5, Structures.m_metal(), Vector3(7.6, 3.25, 5.2))
	Build.box(root, Vector3(3.2, 1.4, 0.2), Structures.m_orange(), Vector3(7.6, 6.3, 5.2))
	Build.box(root, Vector3(1.0, 0.7, 0.24), Structures.m_hull(), Vector3(7.6, 6.3, 5.2))
	# Parcel racks and crates by the door
	for k in 3:
		Build.solid_box(root, Vector3(1.0, 0.8, 1.0), Structures.m_wood(), Vector3(-5.4 + k * 1.1, 0.4, 6.4))
	Build.solid_box(root, Vector3(1.0, 0.8, 1.0), Structures.m_wood(), Vector3(-4.85, 1.2, 6.4))
	Build.light(root, Vector3(0, 4.0, 6.4), Color(1.0, 0.8, 0.55), 1.8, 10.0)
	return door

## A Board lien-field gate: two pylons and a sheet of hardlight. Returns {"root", "field", "body"}.
static func lien_gate(parent: Node3D, pos: Vector3, yaw: float, width: float) -> Dictionary:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	for side in [-1, 1]:
		Build.solid_box(root, Vector3(1.4, 10.0, 1.4), m_steel(), Vector3(width * 0.5 * side, 5.0, 0))
		Build.box(root, Vector3(1.5, 0.4, 1.5), m_krell(), Vector3(width * 0.5 * side, 9.6, 0))
		var lamp := Build.sphere(root, 0.35, Build.glow(Color(1.0, 0.35, 0.2), 3.0), Vector3(width * 0.5 * side, 10.3, 0), Vector3.ONE, 8)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var field := Build.box(root, Vector3(width, 9.0, 0.25), Build.glow(Color(1.0, 0.45, 0.2, 0.35), 1.5), Vector3(0, 4.5, 0))
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.collider_box(body, Vector3(width, 12.0, 1.0), Vector3(0, 6.0, 0))
	Build.label(root, "LIEN FIELD  -  PROPERTY UNDER RECEIVERSHIP", Vector3(0, 11.4, 0), Color(1.0, 0.75, 0.3), 56)
	return {"root": root, "field": field, "body": body}

## A lost parcel: a battered courier box with an orange strap and a beacon light.
static func parcel(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var spin := Build.pivot(root, Vector3(0, 0.6, 0))
	spin.name = "Spin"
	Build.box(spin, Vector3(0.8, 0.6, 0.6), Structures.m_wood(), Vector3.ZERO)
	Build.box(spin, Vector3(0.82, 0.62, 0.12), Structures.m_orange(), Vector3.ZERO)
	Build.box(spin, Vector3(0.12, 0.62, 0.62), Structures.m_orange(), Vector3.ZERO)
	var beacon := Build.sphere(root, 0.12, Build.glow(Color(1.0, 0.6, 0.2), 4.0), Vector3(0, 1.25, 0), Vector3.ONE, 6)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(root, Vector3(0, 1.4, 0), Color(1.0, 0.6, 0.25), 1.2, 6.0)
	return root

## A string of festival lanterns between two points.
static func lantern_string(parent: Node3D, a: Vector3, b: Vector3, count: int) -> Array:
	var out := []
	for k in count:
		var t := (k + 0.5) / count
		var p := a.lerp(b, t) + Vector3.DOWN * sin(PI * t) * 0.9
		var c: Color = [Color(1.0, 0.6, 0.25), Color(0.5, 0.9, 1.0), Color(1.0, 0.85, 0.4), Color(0.6, 1.0, 0.6)][k % 4]
		var l := Build.sphere(parent, 0.22, Build.glow(c, 2.6), p, Vector3(1, 1.3, 1), 8)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(l)
	return out

## The Haven falls: a wide sheet of water pouring off the western cliffs into the river.
static func falls(parent: Node3D, top: Vector3, bottom_y: float, width: float) -> void:
	var water := Build.mat(Color(0.75, 0.9, 1.0, 0.6), 0.05, 0.2)
	var h := top.y - bottom_y
	var sheet := Build.box(parent, Vector3(0.6, h, width), water, Vector3(top.x + 1.0, bottom_y + h * 0.5, top.z), Vector3(0, 0, -6))
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		var foam := Build.sphere(parent, 3.0 + k, Build.mat(Color(0.95, 0.98, 1.0, 0.5), 0.3), Vector3(top.x + 4.0 + k * 2.0, bottom_y + 0.3, top.z + (k - 1) * 4.0), Vector3(1.4, 0.4, 1.2), 10)
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
