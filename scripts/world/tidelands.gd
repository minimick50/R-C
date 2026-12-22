class_name Tidelands
extends RefCounted
## Layout, ground height and builders for Oriel, the tidal world at the end of the deep lane (Episode 6).
## Bright shallows and white coral islands. The Sounding, a bottomless rift, splits the map east to west:
## the Keepers' village of Lumen Reach and the landing site are on the south side; Vance's docks, the fuel
## conduits and the Cradle (a Veil-builder colossus, seated, marked "Waiting") are to the north. The only
## way across is a causeway of hard light, which comes back once the three light beacons are lit.

const HALF := 200.0
const RES := 170

const LANDING := Vector2(-118, 148)
const HAMLET := Vector2(-58, 100)
const HAMLET_GATE := Vector2(-84, 116)
const BEACONS := [Vector2(-146, 44), Vector2(-40, 36), Vector2(86, 62)]
const PEARL_BAY := Vector2(128, 140)
const PEARLS := [Vector2(112, 130), Vector2(140, 112), Vector2(152, 146), Vector2(104, 156), Vector2(130, 160)]
const CAUSEWAY_X := 20.0
const DOCKS := Vector2(66, -60)
const LAGOON := Vector2(108, -86)
const CONDUITS := [Vector2(60, -92), Vector2(36, -106), Vector2(10, -96)]
const BATTERY := Vector2(140, -40)
const CRADLE := Vector2(-30, -140)
const CRADLE_GATE := Vector2(-30, -110)
const COLOSSUS := Vector2(-30, -180)

const LAND_H := 1.8
const SEA_FLOOR := -0.6
const LEDGE_H := 2.4
const RIFT_HALF := 10.0
const RIFT_FLOOR := -80.0
const ARENA_H := 6.0
const ARENA_R := 26.0

const ZONES := [
	[Vector2(-118, 148), 18.0, 1.8, 12.0],
	[Vector2(-58, 100), 30.0, 2.2, 14.0],
	[Vector2(66, -60), 22.0, 1.8, 12.0],
	[Vector2(-30, -110), 8.0, 5.6, 12.0],
	[Vector2(140, -40), 16.0, 3.0, 12.0],
	[Vector2(-146, 44), 7.0, 2.0, 8.0],
	[Vector2(-40, 36), 7.0, 2.0, 8.0],
	[Vector2(86, 62), 7.0, 2.0, 8.0],
	[Vector2(60, -92), 6.0, 1.8, 8.0],
	[Vector2(36, -106), 6.0, 1.8, 8.0],
	[Vector2(10, -96), 6.0, 1.8, 8.0],
	[Vector2(-30, -180), 22.0, 6.0, 10.0],
]

const PATHS := [
	[Vector2(-118, 134), Vector2(-104, 124), Vector2(-88, 116), Vector2(-76, 110)],
	[Vector2(-40, 84), Vector2(-14, 62), Vector2(10, 40), Vector2(20, 22)],
	[Vector2(-80, 86), Vector2(-118, 62), Vector2(-146, 50)],
	[Vector2(-52, 74), Vector2(-40, 44)],
	[Vector2(22, 34), Vector2(54, 52), Vector2(80, 60)],
	[Vector2(92, 72), Vector2(110, 104), Vector2(122, 126)],
	[Vector2(20, -22), Vector2(38, -42), Vector2(56, -54)],
	[Vector2(62, -74), Vector2(56, -88), Vector2(36, -100), Vector2(12, -102), Vector2(-12, -106), Vector2(-30, -108)],
	[Vector2(36, -32), Vector2(90, -34), Vector2(128, -40)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 6161
	_noise.frequency = 0.008
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 4141
	_detail.frequency = 0.07

static func rift_z(x: float) -> float:
	return -6.0 + sin(x * 0.018) * 7.0 + sin(x * 0.045 + 0.7) * 3.0

static func rift_distance(p: Vector2) -> float:
	return absf(p.y - rift_z(p.x))

static func in_rift(p: Vector2) -> bool:
	return rift_distance(p) < RIFT_HALF

## Where the causeway meets solid ground on each side of the Sounding.
static func causeway_south() -> Vector2:
	return Vector2(CAUSEWAY_X, rift_z(CAUSEWAY_X) + RIFT_HALF + 4.0)

static func causeway_north() -> Vector2:
	return Vector2(CAUSEWAY_X, rift_z(CAUSEWAY_X) - RIFT_HALF - 4.0)

static func height_at(x: float, z: float) -> float:
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var land := LAND_H + n * 7.0 + _detail.get_noise_2d(x, z) * 0.3
	# The pearl bay and the dock lagoon are always shallows
	land -= (1.0 - smoothstep(18.0, 40.0, p.distance_to(PEARL_BAY))) * 6.0
	land -= (1.0 - smoothstep(14.0, 30.0, p.distance_to(LAGOON))) * 6.0
	var pd := path_distance(p)
	if pd < 6.0:
		land = lerpf(land, LAND_H + n * 1.0, (1.0 - smoothstep(1.5, 6.0, pd)) * 0.85)
	var h := land
	if land < 0.4:
		h = lerpf(SEA_FLOOR, 0.4, smoothstep(-2.5, 0.4, land))
	# Coral spires and ridges inland
	if pd > 8.0:
		var ridge := pow(maxf(0.0, _noise.get_noise_2d(x * 1.9 + 70.0, z * 1.9)), 2.0) * 34.0
		h += ridge * smoothstep(8.0, 16.0, pd) * smoothstep(0.0, 2.0, land)
	# Cliffs round the edge of the map
	var side := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, side - 160.0) / 40.0, 1.4) * 50.0
	# The Cradle: a raised round platform walled by a ring of white stone, open to the south gate
	var cd := p.distance_to(CRADLE)
	if cd < 62.0:
		var rim := smoothstep(ARENA_R + 1.0, ARENA_R + 6.0, cd) * (1.0 - smoothstep(36.0, 60.0, cd)) * 18.0
		var gx := absf(p.x - CRADLE_GATE.x)
		if p.y > CRADLE.y and gx < 6.0:
			rim *= smoothstep(3.0, 6.0, gx)
		h = lerpf(h, ARENA_H, 1.0 - smoothstep(ARENA_R, ARENA_R + 8.0, cd)) + rim
	for zone in ZONES:
		var d := p.distance_to(zone[0])
		var w := 1.0 - smoothstep(zone[1], zone[1] + zone[3], d)
		h = lerpf(h, zone[2], w)
	# The Sounding: raised ledges on both sides, then a sheer drop
	var rd := rift_distance(p)
	if rd < RIFT_HALF + 10.0:
		h = lerpf(h, maxf(h, LEDGE_H), 1.0 - smoothstep(RIFT_HALF + 4.0, RIFT_HALF + 10.0, rd))
		if rd < RIFT_HALF + 1.0:
			h = lerpf(RIFT_FLOOR, h, smoothstep(RIFT_HALF - 1.0, RIFT_HALF + 1.0, rd))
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
	return p.distance_to(CRADLE) < ARENA_R + 30.0 + margin

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var p := Vector2(x, z)
	var c := Color(0.24, 0.55, 0.36).lerp(Color(0.34, 0.64, 0.4), n)
	if h < 1.3:
		c = c.lerp(Color(0.84, 0.74, 0.52), clampf((1.3 - h) / 0.8, 0.0, 1.0))
	if h < 0.0:
		c = Color(0.76, 0.7, 0.52).lerp(Color(0.3, 0.62, 0.62), clampf(-h / 0.6, 0.0, 1.0) * 0.6 + n * 0.2)
	if pd < 3.5:
		c = c.lerp(Color(0.8, 0.74, 0.6), (1.0 - smoothstep(1.4, 3.5, pd)) * 0.8)
	if p.distance_to(HAMLET) < 30.0 and h > 0.5:
		c = c.lerp(Color(0.4, 0.68, 0.44), 0.4)
	var rd := rift_distance(p)
	if rd < RIFT_HALF + 6.0 and h > 0.0:
		c = c.lerp(Color(0.58, 0.56, 0.68), (1.0 - smoothstep(RIFT_HALF, RIFT_HALF + 6.0, rd)) * 0.8)
	if h < -5.0:
		c = Color(0.25, 0.3, 0.45).lerp(Color(0.4, 0.85, 1.0), clampf((-h - 5.0) / 70.0, 0.0, 1.0))
	if p.distance_to(CRADLE) < ARENA_R + 1.0 or (p.distance_to(COLOSSUS) < 22.0 and h > 4.0):
		c = Color(0.76, 0.7, 0.58).lerp(Color(0.66, 0.6, 0.48), n)
	if h > 9.0:
		c = c.lerp(Color(0.7, 0.46, 0.52), clampf((h - 9.0) / 10.0, 0.0, 0.8))
	return c

# ================================================================== materials
static func m_coral() -> Material:
	return Build.mat(Color(0.86, 0.82, 0.76), 0.6, 0.05)

static func m_pink() -> Material:
	return Build.mat(Color(0.93, 0.62, 0.68), 0.7)

static func m_gold() -> Material:
	return Build.mat(Color(0.88, 0.7, 0.32), 0.3, 0.8)

static func m_shell() -> Material:
	return Build.mat(Color(0.82, 0.88, 0.95), 0.25, 0.35)

static func m_steel() -> Material:
	return Build.mat(Color(0.45, 0.46, 0.48), 0.4, 0.75)

static func m_dark() -> Material:
	return Build.mat(Color(0.12, 0.12, 0.14), 0.5, 0.6)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_glass() -> Material:
	return Build.glow(Color(0.35, 0.9, 1.0, 0.85), 2.2)

static func m_pearl() -> Material:
	return Build.glow(Color(1.0, 0.92, 0.85), 2.5)

static func m_hardlight() -> Material:
	return Build.glow(Color(1.0, 0.82, 0.96, 0.7), 2.0)

static func m_abyss() -> Material:
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec2 w = UV * vec2(80.0, 3.0);
	float a = sin(w.x * 0.5 + TIME * 0.4 + sin(w.y * 2.0 + TIME * 0.2) * 2.0) * 0.5 + 0.5;
	float b = sin(w.x * 1.7 - TIME * 0.3 + w.y * 1.3) * 0.5 + 0.5;
	vec3 deep = vec3(0.05, 0.12, 0.3);
	vec3 bright = mix(vec3(0.3, 0.85, 1.0), vec3(0.85, 0.6, 1.0), b);
	ALBEDO = mix(deep, bright * 1.4, pow(a * b, 1.5));
}
"""
	m.shader = s
	return m

# ================================================================== builders
## A Lumen Reach home: a white coral dome on a low plinth, a gold band, a round glowing door.
## Returns the point just outside the door.
static func dome(parent: Node3D, pos: Vector3, yaw: float, r: float, accent: Color, sign_text := "") -> Vector3:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.cyl(root, r + 0.6, 0.6, m_shell(), Vector3(0, 0.3, 0), Vector3.ZERO, -1.0, 20)
	Build.sphere(root, r, m_coral(), Vector3(0, 0.6, 0), Vector3(1.0, 0.85, 1.0), 20)
	Build.torus(root, r * 0.98, r * 1.04, m_gold(), Vector3(0, r * 0.45 + 0.6, 0))
	Build.sphere(root, r * 0.22, Build.mat(accent, 0.4, 0.3), Vector3(0, r * 0.85 + 0.6, 0), Vector3(1, 0.6, 1), 10)
	Build.collider_cyl(body, r * 0.95, r * 0.85 + 0.6, Vector3(0, (r * 0.85 + 0.6) * 0.5, 0))
	var front := r * 0.95
	Build.torus(root, 0.75, 0.95, m_gold(), Vector3(0, 1.5, front), Vector3(90, 0, 0))
	Build.cyl(root, 0.78, 0.1, Build.glow(accent.lightened(0.3), 1.6), Vector3(0, 1.5, front - 0.02), Vector3(90, 0, 0), -1.0, 16)
	for side in [-1, 1]:
		Build.sphere(root, 0.35, Build.glow(Color(0.7, 0.95, 1.0), 1.5), Vector3(r * 0.55 * side, 2.0, r * 0.75), Vector3(1, 1, 0.4), 8)
	if sign_text != "":
		Build.label(root, sign_text, Vector3(0, r * 0.85 + 2.0, front * 0.4), accent.lightened(0.35), 84)
	Build.light(root, Vector3(0, 2.6, front + 1.4), Color(1.0, 0.85, 0.75), 1.0, 7.0)
	return root.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, front + 2.2)

## A pearl lamp: a slim coral post holding a glowing pearl in a gold cup.
static func lamp(parent: Node3D, pos: Vector3, color := Color(1.0, 0.9, 0.85)) -> void:
	Build.cyl(parent, 0.1, 3.0, m_coral(), pos + Vector3(0, 1.5, 0), Vector3.ZERO, 0.06, 8)
	Build.cyl(parent, 0.28, 0.2, m_gold(), pos + Vector3(0, 3.05, 0), Vector3.ZERO, 0.18, 10)
	Build.sphere(parent, 0.22, Build.glow(color, 3.0), pos + Vector3(0, 3.3, 0), Vector3.ONE, 10)
	Build.light(parent, pos + Vector3(0, 3.2, 0), color, 1.1, 8.0)

## A branching coral tree in white, pink or teal.
static func coral(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var col: Color = [Color(0.95, 0.6, 0.68), Color(0.96, 0.94, 0.9), Color(0.45, 0.85, 0.82), Color(1.0, 0.75, 0.45)][rng.randi() % 4]
	var m := Build.mat(col, 0.65)
	for k in rng.randi_range(4, 7):
		var h := rng.randf_range(1.2, 3.2) * s
		var tilt := Vector3(rng.randf_range(-30, 30), rng.randf() * 360.0, rng.randf_range(-30, 30))
		var b := Build.cyl(parent, 0.18 * s, h, m, pos + Vector3(rng.randf_range(-0.5, 0.5) * s, h * 0.45, rng.randf_range(-0.5, 0.5) * s), tilt, 0.08 * s, 6)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		Build.sphere(b, 0.16 * s, m, Vector3(0, h * 0.5, 0), Vector3.ONE, 6)

## A starglass crystal cluster: Vance's stockpiled fuel, spilled and growing.
static func crystal_cluster(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	for k in 5:
		var h := rng.randf_range(1.0, 2.6) * s
		var c := Build.cyl(parent, 0.28 * s, h, m_glass(), pos + Vector3(rng.randf_range(-0.6, 0.6) * s, h * 0.45, rng.randf_range(-0.6, 0.6) * s), Vector3(rng.randf_range(-25, 25), rng.randf() * 90.0, rng.randf_range(-25, 25)), 0.0, 6)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func crate(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var b := Build.solid_box(parent, Vector3(1.4, 1.2, 1.4), m_krell(), pos + Vector3(0, 0.6, 0), Vector3(0, yaw, 0))
	Build.box(b, Vector3(1.42, 0.15, 1.42), m_dark(), Vector3(0, 0.3, 0))

## A docked Krell frigate: a long armoured hull on landing struts, engines dark.
static func frigate(parent: Node3D, pos: Vector3, yaw: float, s := 1.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	root.scale = Vector3.ONE * s
	var hull := Build.mat(Color(0.32, 0.34, 0.38), 0.45, 0.6)
	Build.box(root, Vector3(9, 4, 30), hull, Vector3(0, 6, 0))
	Build.box(root, Vector3(7, 3, 10), hull, Vector3(0, 9, 4))
	Build.box(root, Vector3(9.2, 1.0, 30.2), m_krell(), Vector3(0, 6.5, 0))
	Build.box(root, Vector3(4, 1.2, 4), Build.glow(Color(0.5, 0.85, 1.0), 1.2), Vector3(0, 10.0, 8.5))
	for side in [-1, 1]:
		Build.box(root, Vector3(8, 0.8, 10), hull, Vector3(7.5 * side, 6, -6), Vector3(0, 0, -10 * side))
		Build.cyl(root, 1.6, 5.0, m_dark(), Vector3(3.0 * side, 6, -16), Vector3(90, 0, 0), -1.0, 12)
		for k in 2:
			Build.cyl(root, 0.3, 4.0, m_steel(), Vector3(3.5 * side, 2.0, -8.0 + k * 14.0))
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.collider_box(body, Vector3(9, 8, 30), Vector3(0, 6, 0))
	return root

## Oriel's Veil-builder colossus, seated and asleep, with gold seams and a dark chest-core.
## Returns the parts the level animates when it wakes.
static func colossus(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var stone := Build.mat(Color(0.9, 0.88, 0.84), 0.6, 0.05)
	var stone2 := Build.mat(Color(0.78, 0.76, 0.74), 0.7)
	var gold := m_gold()
	var dim := Build.mat(Color(0.3, 0.32, 0.42), 0.4, 0.2)
	var seams: Array[MeshInstance3D] = []
	var body := StaticBody3D.new()
	root.add_child(body)
	# The throne block it sits on
	Build.box(root, Vector3(36, 8, 22), stone2, Vector3(0, 4, -6))
	Build.box(root, Vector3(36.4, 0.8, 22.4), gold, Vector3(0, 8.2, -6))
	Build.collider_box(body, Vector3(36, 8, 22), Vector3(0, 4, -6))
	# Legs: thighs reaching forward, shins down to the floor
	for side in [-1, 1]:
		var x: float = 6.0 * side
		Build.box(root, Vector3(6, 6, 20), stone, Vector3(x, 12, 4))
		Build.box(root, Vector3(5.5, 16, 5.5), stone, Vector3(x, 8, 15))
		Build.box(root, Vector3(6.5, 3, 9), stone2, Vector3(x, 1.5, 17))
		Build.box(root, Vector3(6.2, 2.0, 6.2), gold, Vector3(x, 15.4, 15))
		Build.collider_box(body, Vector3(5.5, 16, 5.5), Vector3(x, 8, 15))
		Build.collider_box(body, Vector3(6.5, 3, 9), Vector3(x, 1.5, 17))
		Build.collider_box(body, Vector3(6, 6, 20), Vector3(x, 12, 4))
		var s1 := Build.box(root, Vector3(0.4, 14, 0.4), dim, Vector3(x, 8, 17.8))
		seams.append(s1)
	# Torso, shoulders and arms resting on the knees
	Build.box(root, Vector3(18, 22, 11), stone, Vector3(0, 26, -6))
	Build.box(root, Vector3(12, 10, 1.0), gold, Vector3(0, 28, -0.2))
	var core := Build.sphere(root, 2.6, dim, Vector3(0, 28, 0.6), Vector3(1, 1, 0.5), 18)
	for side in [-1, 1]:
		Build.sphere(root, 4.8, stone, Vector3(12.5 * side, 35, -6), Vector3.ONE, 14)
		Build.box(root, Vector3(4.8, 15, 4.8), stone, Vector3(13.5 * side, 26, -3), Vector3(20, 0, 8 * side))
		Build.box(root, Vector3(4.2, 4.2, 15), stone, Vector3(10.5 * side, 18.5, 8))
		Build.box(root, Vector3(5.2, 3.0, 6.0), stone2, Vector3(9.5 * side, 17.5, 17))
		var s2 := Build.box(root, Vector3(0.4, 0.4, 13), dim, Vector3(10.5 * side, 20.7, 8))
		seams.append(s2)
		var s3 := Build.box(root, Vector3(0.4, 18, 0.4), dim, Vector3(5.0 * side, 26, -0.4))
		seams.append(s3)
	# The head, bowed slightly, with a halo behind it
	var head := Build.pivot(root, Vector3(0, 42, -5))
	head.rotation_degrees.x = 14
	Build.box(head, Vector3(8, 10, 8), stone, Vector3(0, 0, 0))
	Build.box(head, Vector3(8.4, 2.0, 8.4), gold, Vector3(0, 4.2, 0))
	Build.box(head, Vector3(6.4, 6.0, 0.6), stone2, Vector3(0, -0.5, 4.1))
	var eyes: Array[MeshInstance3D] = []
	for side in [-1, 1]:
		eyes.append(Build.box(head, Vector3(2.0, 0.6, 0.3), dim, Vector3(1.7 * side, 0.6, 4.5)))
	var halo := Build.pivot(root, Vector3(0, 44, -11))
	Build.torus(halo, 7.2, 8.0, gold, Vector3.ZERO, Vector3(90, 0, 0))
	for k in 8:
		var a := k * TAU / 8.0
		Build.box(halo, Vector3(0.6, 2.2, 0.6), gold, Vector3(cos(a) * 9.0, sin(a) * 9.0, 0), Vector3(0, 0, rad_to_deg(a) - 90.0))
	var rings: Array[Node3D] = []
	for k in 3:
		var r := Build.pivot(root, Vector3(0, 28, 1.5))
		Build.torus(r, 3.6 + k * 0.9, 3.9 + k * 0.9, gold, Vector3.ZERO, Vector3(90, 0, 0))
		r.rotation = Vector3(k * 0.7, k * 1.1, 0)
		rings.append(r)
	Build.label(root, "THE CRADLE", Vector3(0, 58, 0), Color(1.0, 0.9, 0.7), 140)
	return {"root": root, "eyes": eyes, "core": core, "seams": seams, "halo": halo, "rings": rings, "head": head}
