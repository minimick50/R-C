class_name Fairground
extends RefCounted
## Layout, ground height and builders for Jubilee, the funfair moon (Episode 13). It is always ten past eight in the evening:
## a teal sky, mown lawns, and ten thousand light bulbs. Places: the Main Gate (where Rina is), the Comet coaster in the
## south, the Shooting Gallery in the east, the Helter-Skelter in the middle, the Juggler's pitch in the north-west, and the
## Big Top in the north-east.

const HALF := 200.0
const RES := 170
const WATER_H := -30.0

const LANDING := Vector2(-134, 134)
const GATE := Vector2(-92, 98)
const PRACTICE := Vector2(-62, 128)
const COMET := Vector2(10, 128)
const GALLERY := Vector2(128, 40)
const HELTER := Vector2(14, -16)
const BIGTOP := Vector2(104, -112)
const BIGTOP_ENTRY := Vector2(66, -80)
const ARENA_R := 34.0
const CAMP := Vector2(-62, -142)
const LAWN := Vector2(-128, -36)

## [centre, flat radius, height]
const FLATS := [[LANDING, 16.0, 2.0], [GATE, 24.0, 2.0], [PRACTICE, 14.0, 2.0], [Vector2(-62, 143), 10.0, 2.0], [COMET, 20.0, 2.0],
	[GALLERY, 24.0, 3.0], [HELTER, 24.0, 2.0], [LAWN, 20.0, 4.0], [BIGTOP, 44.0, 1.0], [CAMP, 17.0, 5.0]]

const PATHS := [
	[Vector2(-134, 134), Vector2(-112, 114), Vector2(-92, 98), Vector2(-52, 100), Vector2(-12, 122), Vector2(4, 126)],
	[Vector2(-92, 98), Vector2(-62, 50), Vector2(-30, 10), Vector2(-6, -10)],
	[Vector2(-52, 100), Vector2(-26, 60), Vector2(-62, 50)],
	[Vector2(-26, 60), Vector2(30, 50), Vector2(74, 40), Vector2(108, 40)],
	[Vector2(-30, 10), Vector2(-80, -20), Vector2(-112, -34)],
	[Vector2(108, 40), Vector2(84, -10), Vector2(62, -50), Vector2(66, -80), Vector2(84, -96)],
	[Vector2(-6, -10), Vector2(-10, -50), Vector2(30, -70), Vector2(66, -80)],
	[Vector2(-80, -20), Vector2(-76, -80), Vector2(-64, -126)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 1313
	_noise.frequency = 0.009
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 810
	_detail.frequency = 0.06

static func entry_dir() -> Vector2:
	return (BIGTOP_ENTRY - BIGTOP).normalized()

static func height_at(x: float, z: float) -> float:
	var there := Frontier.whole("jubilee", x, z)
	if not is_nan(there):
		return there
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var h := 3.5 + n * 8.0 + _detail.get_noise_2d(x, z) * 0.2
	h += maxf(0.0, n - 0.15) * 18.0
	h = lerpf(h, 2.0 + n * 5.0, 1.0 - smoothstep(3.0, 15.0, path_distance(p)))
	for f in FLATS:
		var d := p.distance_to(f[0])
		if d < f[1] + 16.0:
			h = lerpf(f[2], h, smoothstep(f[1], f[1] + 16.0, d))
	var side := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, side - 170.0) / 30.0, 1.5) * 40.0
	return Frontier.blend("jubilee", x, z, h)

static func path_distance(p: Vector2) -> float:
	var best := 1e9
	for path in PATHS:
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var ab: Vector2 = path[i + 1] - a
			var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * t))
	return Frontier.near_road("jubilee", p, best)

static func bare_distance(p: Vector2) -> float:
	if p.distance_to(BIGTOP) < ARENA_R + 3.0 or p.distance_to(GATE) < 17.0 or p.distance_to(COMET) < 11.0 or p.distance_to(GALLERY) < 14.0 or p.distance_to(HELTER) < 17.0 or p.distance_to(PRACTICE) < 4.0:
		return 0.0
	return path_distance(p)

static func in_zone(p: Vector2, margin := 0.0) -> bool:
	for f in FLATS:
		if p.distance_to(f[0]) < f[1] + margin:
			return true
	return false

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	# Mown in stripes, as a proper fairground lawn should be
	var stripe := smoothstep(-0.25, 0.25, sin((x * 0.8 + z * 0.6) * 0.52))
	var c := Color(0.13, 0.4, 0.27).lerp(Color(0.2, 0.52, 0.32), stripe * 0.75 + n * 0.25)
	c = c.lerp(Color(0.1, 0.34, 0.36), clampf(_noise.get_noise_2d(x * 2.0 + 40.0, z * 2.0) + 0.1, 0.0, 1.0) * 0.5)
	var stone := Color(0.68, 0.56, 0.6).lerp(Color(0.6, 0.5, 0.57), n)
	if pd < 3.8:
		c = c.lerp(stone, 1.0 - smoothstep(2.2, 3.4, pd))
	var p := Vector2(x, z)
	if bare_distance(p) <= 0.0 or p.distance_to(LANDING) < 9.0:
		c = c.lerp(stone, 0.95)
	# The ring in the Big Top is sawdust
	if p.distance_to(BIGTOP) < ARENA_R - 1.0:
		c = Color(0.74, 0.55, 0.36).lerp(Color(0.66, 0.47, 0.3), n)
	if h > 14.0:
		c = c.lerp(Color(0.4, 0.42, 0.52), clampf((h - 14.0) / 9.0, 0.0, 1.0) * 0.8)
	return c

# ================================================================== builders
const STRIPE_A := Color(0.86, 0.17, 0.22)
const STRIPE_B := Color(0.96, 0.92, 0.82)
const TINTS := [Color(0.86, 0.2, 0.26), Color(0.12, 0.55, 0.62), Color(0.96, 0.7, 0.2), Color(0.5, 0.3, 0.74), Color(0.95, 0.45, 0.6)]

static func m_white() -> Material: return Build.mat(STRIPE_B, 0.5, 0.05, 0.0, "paint")
static func m_red() -> Material: return Build.mat(STRIPE_A, 0.4, 0.1, 0.0, "paint")
static func m_navy() -> Material: return Build.mat(Color(0.12, 0.14, 0.34), 0.45, 0.1, 0.0, "paint")
static func m_gold() -> Material: return Build.mat(Color(0.94, 0.7, 0.28), 0.3, 0.6)
static func m_bulb() -> Material: return Build.glow(Color(1.0, 0.82, 0.45), 3.4)

static func solid(parent: Node3D, id: String, pos: Vector3, yaw: float, scale: float, box: Vector3, palette := {}) -> Node3D:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.position = pos
	b.rotation.y = deg_to_rad(yaw)
	Build.collider_box(b, box * scale, Vector3(0, box.y * scale * 0.5, 0))
	Models.place(b, "fair/" + id, Vector3.ZERO, 0.0, scale, palette)
	return b

static func tent(parent: Node3D, pos: Vector3, scale: float, palette := {}) -> Node3D:
	var n := Models.place(parent, "fair/big_top", pos, randf() * 360.0, scale, palette)
	var b := StaticBody3D.new()
	parent.add_child(b)
	Build.collider_cyl(b, 4.9 * scale, 4.0 * scale, pos + Vector3(0, 2.0 * scale, 0))
	return n

## A string of bulbs hung between two points.
static func string_lights(parent: Node3D, spots: Array) -> void:
	var tints := [Color(1.0, 0.82, 0.45), Color(1.0, 0.4, 0.55), Color(0.4, 0.9, 1.0), Color(1.0, 0.82, 0.45), Color(0.6, 1.0, 0.55)]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.26
	sm.radial_segments = 8
	sm.rings = 4
	mm.mesh = sm
	var at := []
	for s in spots:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var n := int(a.distance_to(b) / 0.95)
		for i in n + 1:
			var k := float(i) / n
			at.append(a.lerp(b, k) - Vector3(0, 4.0 * k * (1.0 - k) * a.distance_to(b) * 0.09, 0))
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis(), at[i]))
		mm.set_instance_color(i, (tints[i % 5] as Color) * 2.6)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func bouncer(parent: Node3D, pos: Vector3, color: Color) -> void:
	Models.place(parent, "props/prop_jump_pad", pos, 0.0, 1.1, {"glow_pad": color, "paint_body": STRIPE_A})
	for k in 3:
		Build.prism(parent, Vector3(0.7, 0.4, 0.1), Build.glow(color, 2.0),
			pos + Vector3(0, 1.4 + k * 0.55, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The words over the entrance to a ride, picked out in bulbs.
static func sign_board(parent: Node3D, pos: Vector3, yaw: float, text: String, width: float, tint: Color) -> void:
	var size := int(minf(230.0, width * 330.0 / maxf(text.length(), 1.0)))
	var n := Build.pivot(parent, pos, Vector3(0, yaw, 0))
	Build.box(n, Vector3(width, 2.0, 0.35), m_navy(), Vector3.ZERO)
	Build.box(n, Vector3(width + 0.3, 0.22, 0.5), m_gold(), Vector3(0, 1.05, 0))
	Build.box(n, Vector3(width + 0.3, 0.22, 0.5), m_gold(), Vector3(0, -1.05, 0))
	Build.label(n, text, Vector3(0, -0.05, 0.22), tint.lightened(0.55), size, false)
	Build.label(n, text, Vector3(0, -0.05, -0.22), tint.lightened(0.55), size, false).rotation.y = PI
	var spots := []
	for y in [1.05, -1.05]:
		spots.append([n.transform * Vector3(-width * 0.5, y, 0.32), n.transform * Vector3(width * 0.5, y, 0.32)])
	string_lights(parent, spots)
