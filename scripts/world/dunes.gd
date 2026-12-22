class_name Dunes
extends RefCounted
## Layout, ground height and builders for Solenne, the desert world past the Veil (Episode 4).
## Like Glacier does for Tessaly, every system that needs the ground height goes through height_at().

const HALF := 200.0
const RES := 170

const LANDING := Vector2(10, 150)
const TOWN := Vector2(-45, 72)
const OASIS := Vector2(32, 58)
const RUINS_GATE := Vector2(6, -58)
const CAMP := Vector2(46, -92)
const PLAZA := Vector2(0, -122)
const ENGINE := Vector2(0, -152)
const LOOKOUT := Vector2(-138, -82)
const JAMMERS := [Vector2(118, 78), Vector2(126, -16), Vector2(-122, -2)]
const PUMPS := [Vector2(-104, 124), Vector2(-142, 82), Vector2(-66, 140)]
const MIRRORS := [Vector2(-30, -86), Vector2(30, -78), Vector2(-32, -124)]
const RACE := [Vector2(-82, 66), Vector2(-104, 40), Vector2(-118, 8), Vector2(-112, -26), Vector2(-130, -52), Vector2(-138, -76)]
const RUINS_H := 6.0
const PLAZA_R := 20.0

# Flattened areas: [center, radius, height, falloff]
const ZONES := [
	[Vector2(10, 150), 18.0, 2.0, 14.0],
	[Vector2(-45, 72), 34.0, 3.0, 16.0],
	[Vector2(32, 58), 18.0, 1.5, 12.0],
	[Vector2(0, -100), 44.0, 6.0, 18.0],
	[Vector2(0, -122), 24.0, 6.0, 8.0],
	[Vector2(0, -150), 16.0, 6.0, 8.0],
	[Vector2(46, -92), 18.0, 6.0, 12.0],
	[Vector2(-138, -82), 10.0, 5.0, 10.0],
	[Vector2(118, 78), 8.0, 4.0, 10.0],
	[Vector2(126, -16), 8.0, 4.0, 10.0],
	[Vector2(-122, -2), 8.0, 5.0, 10.0],
	[Vector2(-104, 124), 7.0, 2.5, 8.0],
	[Vector2(-142, 82), 7.0, 3.0, 8.0],
	[Vector2(-66, 140), 7.0, 2.0, 8.0],
]

const PATHS := [
	[Vector2(8, 136), Vector2(-6, 118), Vector2(-22, 100), Vector2(-34, 92)],
	[Vector2(-40, 40), Vector2(-28, 14), Vector2(-10, -16), Vector2(2, -40), Vector2(6, -58)],
	[Vector2(-14, 72), Vector2(14, 62)],
	[Vector2(46, 64), Vector2(80, 72), Vector2(110, 76)],
	[Vector2(30, 44), Vector2(70, 18), Vector2(104, -6), Vector2(120, -14)],
	[Vector2(-76, 64), Vector2(-104, 40), Vector2(-118, 8), Vector2(-112, -26), Vector2(-130, -52), Vector2(-138, -74)],
	[Vector2(-72, 86), Vector2(-96, 110), Vector2(-104, 122)],
	[Vector2(-58, 98), Vector2(-64, 134)],
	[Vector2(-78, 74), Vector2(-120, 80), Vector2(-140, 82)],
	[Vector2(24, -80), Vector2(38, -86)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 4242
	_noise.frequency = 0.007
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 919
	_detail.frequency = 0.05

static func in_dune_sea(p: Vector2) -> bool:
	return p.x > 62.0 and p.y > -50.0 and p.y < 140.0

static func height_at(x: float, z: float) -> float:
	_init_noise()
	var n := _noise.get_noise_2d(x, z)
	# Long dune ridges running north-east, stronger out in the dune sea
	var ridge := sin(x * 0.07 + z * 0.045 + n * 3.0) * 0.5 + 0.5
	var p := Vector2(x, z)
	var dune_k := 1.0 if in_dune_sea(p) else 0.45
	var h := n * 7.0 + ridge * ridge * 4.0 * dune_k + _detail.get_noise_2d(x, z) * 0.35 + 2.5
	var pd := path_distance(p)
	if pd < 6.0:
		var w2 := (1.0 - smoothstep(1.5, 6.0, pd)) * 0.55
		h = lerp(h, min(h, n * 3.0 + 2.5), w2)
	# The canyon up to the ruins climbs gently toward the ruin shelf
	if z < -20.0 and abs(x) < 60.0:
		h += clamp((-20.0 - z) / 40.0, 0.0, 1.0) * 3.0
	for zone in ZONES:
		var d := p.distance_to(zone[0])
		var w := 1.0 - smoothstep(zone[1], zone[1] + zone[3], d)
		h = lerp(h, zone[2], w)
	# Oasis pool basin
	var od := p.distance_to(OASIS)
	if od < 16.0:
		h = lerp(h, 0.2, 1.0 - smoothstep(9.0, 16.0, od))
	# Red-rock cliffs ring the valley; the north rises into the ruin mesa
	var side: float = max(abs(x), z)
	h += pow(max(0.0, side - 150.0) / 50.0, 1.4) * 46.0
	if z < -165.0:
		h += pow((-165.0 - z) / 35.0, 1.2) * 40.0
	# Canyon walls either side of the trail north of town
	if z < 20.0 and z > -60.0:
		var cx: float = lerp(-28.0, 4.0, clamp((20.0 - z) / 80.0, 0.0, 1.0))
		var off: float = abs(x - cx)
		if off > 20.0 and off < 70.0 and p.distance_to(Vector2(126, -16)) > 30.0 and p.distance_to(Vector2(-122, -2)) > 30.0:
			h += smoothstep(20.0, 30.0, off) * (1.0 - smoothstep(55.0, 70.0, off)) * 14.0
	return h

static func path_distance(p: Vector2) -> float:
	var best := 1e9
	for path in PATHS:
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var ab := b - a
			var t: float = clamp((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = min(best, p.distance_to(a + ab * t))
	return best

static func in_zone(p: Vector2, margin := 0.0) -> bool:
	for zone in ZONES:
		if p.distance_to(zone[0]) < zone[1] + margin:
			return true
	return false

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var sand := Color(0.95, 0.78, 0.52).lerp(Color(0.9, 0.66, 0.42), n)
	var p := Vector2(x, z)
	var ridge := sin(x * 0.07 + z * 0.045 + _noise.get_noise_2d(x, z) * 3.0) * 0.5 + 0.5
	var c := sand.lerp(Color(0.98, 0.86, 0.62), ridge * 0.3)
	if pd < 3.5:
		c = c.lerp(Color(0.72, 0.52, 0.36), (1.0 - smoothstep(1.4, 3.5, pd)) * 0.65)
	if p.distance_to(TOWN) < 32.0:
		c = c.lerp(Color(0.8, 0.62, 0.45), 0.4)
	var od := p.distance_to(OASIS)
	if od < 22.0:
		c = c.lerp(Color(0.45, 0.62, 0.28), (1.0 - smoothstep(14.0, 22.0, od)) * 0.75)
	if z < -50.0 and abs(x) < 64.0:
		c = c.lerp(Color(0.85, 0.8, 0.7), clamp((-50.0 - z) / 20.0, 0.0, 0.6))
	if h > 14.0:
		c = c.lerp(Color(0.72, 0.38, 0.24), clamp((h - 14.0) / 8.0, 0.0, 0.85))
	return c

# ================================================================== materials
static func m_adobe() -> Material:
	return Build.mat(Color(0.92, 0.78, 0.6), 0.9)

static func m_adobe_dark() -> Material:
	return Build.mat(Color(0.7, 0.5, 0.36), 0.9)

static func m_sandstone() -> Material:
	return Build.mat(Color(0.88, 0.8, 0.66), 0.8)

static func m_redrock() -> Material:
	return Build.mat(Color(0.72, 0.38, 0.24), 0.9)

static func m_wood() -> Material:
	return Build.mat(Color(0.5, 0.35, 0.22), 0.85)

static func m_dark() -> Material:
	return Build.mat(Color(0.16, 0.15, 0.17), 0.5, 0.5)

static func m_metal() -> Material:
	return Build.mat(Color(0.5, 0.48, 0.45), 0.4, 0.7)

static func m_gold() -> Material:
	return Build.mat(Color(0.95, 0.75, 0.35), 0.25, 0.85)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_palm() -> Material:
	return Build.mat(Color(0.25, 0.55, 0.25), 0.85)

static func m_cloth(c: Color) -> Material:
	var m := Build.plain(c, 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# ================================================================== builders
## A Saltreach house: thick adobe walls, a domed roof, an awning and a lit doorway.
## Returns the point just outside the door.
static func house(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, accent: Color, sign_text := "") -> Vector3:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, size, m_adobe(), Vector3(0, size.y * 0.5, 0))
	Build.collider_box(body, size, Vector3(0, size.y * 0.5, 0))
	Build.box(root, Vector3(size.x + 0.3, 0.35, size.z + 0.3), m_adobe_dark(), Vector3(0, size.y, 0))
	var dome_r: float = min(size.x, size.z) * 0.38
	Build.sphere(root, dome_r, Build.mat(accent, 0.6, 0.15), Vector3(0, size.y + 0.15, 0), Vector3(1, 0.75, 1), 16)
	Build.sphere(root, dome_r * 0.22, m_gold(), Vector3(0, size.y + 0.15 + dome_r * 0.78, 0), Vector3.ONE, 8)
	var front := size.z * 0.5
	Build.box(root, Vector3(1.6, 2.4, 0.15), m_dark(), Vector3(0, 1.2, front + 0.04))
	Build.box(root, Vector3(2.0, 0.25, 0.3), m_adobe_dark(), Vector3(0, 2.5, front + 0.1))
	var awning := Build.box(root, Vector3(size.x * 0.8, 0.06, 1.8), m_cloth(accent), Vector3(0, 2.9, front + 0.9), Vector3(14, 0, 0))
	awning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for side in [-1, 1]:
		Build.cyl(root, 0.06, 2.8, m_wood(), Vector3(size.x * 0.38 * side, 1.4, front + 1.7))
		Build.box(root, Vector3(0.9, 0.9, 0.08), Build.glow(Color(1.0, 0.8, 0.5), 1.2), Vector3(size.x * 0.3 * side, 2.0, front + 0.03))
	if sign_text != "":
		Build.label(root, sign_text, Vector3(0, size.y + dome_r + 1.4, front * 0.5), accent.lightened(0.35), 84)
	Build.light(root, Vector3(0, 2.6, front + 1.4), Color(1.0, 0.75, 0.45), 1.0, 7.0)
	return root.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, front + 2.4)

static func palm(trunks: Array, fronds: Array, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var lean := Vector3(rng.randf_range(-0.25, 0.25), 1.0, rng.randf_range(-0.25, 0.25)).normalized()
	var top := pos
	for k in 6:
		var seg := pos + lean * (k * 0.9 * s) + Vector3(0, 0.45 * s, 0)
		trunks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.28 * s, 0.5 * s, 0.28 * s)), seg))
		top = seg
	top += Vector3(0, 0.5 * s, 0)
	for k in 7:
		var a := k * TAU / 7.0 + rng.randf() * 0.3
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.45)
		fronds.append(Transform3D(b.scaled(Vector3(0.7 * s, 0.08 * s, 2.6 * s)), top + Basis(Vector3.UP, a) * Vector3(0, -0.3 * s, 1.2 * s)))

static func multimesh(parent: Node3D, mesh: Mesh, xforms: Array, material: Material, shadows := true) -> MultiMeshInstance3D:
	return Glacier.multimesh(parent, mesh, xforms, material, shadows)

## A farm wind pump: lattice tower, a vaned rotor and a tank. Returns the root (child "Rotor").
static func pump(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	for i in 4:
		var a := i * TAU / 4.0 + PI * 0.25
		Build.box(root, Vector3(0.14, 7.0, 0.14), m_wood(), Vector3(cos(a) * 0.9, 3.3, sin(a) * 0.9), Vector3(sin(a) * 6.0, 0, -cos(a) * 6.0))
	for k in 3:
		Build.torus(root, 0.75 - k * 0.12, 0.82 - k * 0.12, m_dark(), Vector3(0, 1.5 + k * 2.0, 0))
	Build.box(root, Vector3(0.6, 0.6, 1.0), m_metal(), Vector3(0, 7.0, 0))
	Build.box(root, Vector3(0.04, 1.0, 1.4), m_metal(), Vector3(0, 7.0, -1.0))
	var rotor := Build.pivot(root, Vector3(0, 7.0, 0.6))
	rotor.name = "Rotor"
	for k in 8:
		Build.box(rotor, Vector3(0.28, 1.5, 0.03), Build.mat(Color(0.85, 0.85, 0.82), 0.6, 0.4), Vector3(0, 0.85, 0).rotated(Vector3.FORWARD, k * TAU / 8.0), Vector3(0, 0, -rad_to_deg(k * TAU / 8.0)))
	Build.cyl(root, 1.3, 1.6, m_metal(), Vector3(2.4, 0.8, 0), Vector3.ZERO, -1.0, 14)
	Build.cyl(root, 1.32, 0.1, m_dark(), Vector3(2.4, 1.6, 0), Vector3.ZERO, -1.0, 14)
	var lamp := Build.sphere(root, 0.15, Build.glow(Color(1.0, 0.3, 0.2), 3.0), Vector3(0, 7.6, 0), Vector3.ONE, 8)
	lamp.name = "Lamp"
	Build.collider_box(body, Vector3(2.0, 7.5, 2.0), Vector3(0, 3.7, 0))
	Build.collider_cyl(body, 1.3, 1.6, Vector3(2.4, 0.8, 0))
	return root

static func ruin_pillar(parent: Node3D, p: Vector3, h: float, broken := false) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.global_position = p
	var hh := h * (0.55 if broken else 1.0)
	Build.box(body, Vector3(1.8, 0.6, 1.8), m_sandstone(), Vector3(0, 0.3, 0))
	Build.cyl(body, 0.65, hh, m_sandstone(), Vector3(0, hh * 0.5 + 0.6, 0), Vector3.ZERO, -1.0, 10)
	Build.torus(body, 0.62, 0.74, m_gold(), Vector3(0, hh * 0.6 + 0.6, 0))
	if not broken:
		Build.box(body, Vector3(1.9, 0.5, 1.9), m_sandstone(), Vector3(0, hh + 0.85, 0))
	Build.collider_cyl(body, 0.7, hh + 0.6, Vector3(0, (hh + 0.6) * 0.5, 0))

## A Veil-builder sun mirror on a stepped dais. Returns [root, pivot]: the pivot turns the disc.
static func mirror(parent: Node3D, pos: Vector3) -> Array:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	for k in 3:
		var w := 8.0 - k * 2.2
		Build.box(root, Vector3(w, 1.0, w), m_sandstone(), Vector3(0, 0.5 + k * 1.0, 0))
		Build.collider_box(body, Vector3(w, 1.0, w), Vector3(0, 0.5 + k * 1.0, 0))
		Build.box(root, Vector3(w + 0.05, 0.12, w + 0.05), m_gold(), Vector3(0, 1.0 + k * 1.0, 0))
	Build.cyl(root, 0.5, 2.6, m_gold(), Vector3(0, 4.3, 0))
	var pivot := Build.pivot(root, Vector3(0, 5.6, 0))
	Build.torus(pivot, 1.7, 1.95, m_gold(), Vector3.ZERO, Vector3(90, 0, 0))
	var disc := Build.cyl(pivot, 1.7, 0.1, Build.mat(Color(0.85, 0.92, 1.0), 0.02, 1.0), Vector3.ZERO, Vector3(90, 0, 0), -1.0, 28)
	disc.name = "Disc"
	for side in [-1, 1]:
		Build.box(root, Vector3(0.25, 2.2, 0.4), m_gold(), Vector3(2.0 * side, 5.2, 0))
	return [root, pivot]

## The Sun Engine: a stepped pyramid crowned by a floating golden ring and a sun-core.
static func engine(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	for k in 4:
		var w := 22.0 - k * 4.5
		Build.box(root, Vector3(w, 2.0, w * 0.7), m_sandstone(), Vector3(0, 1.0 + k * 2.0, -2.0))
		Build.collider_box(body, Vector3(w, 2.0, w * 0.7), Vector3(0, 1.0 + k * 2.0, -2.0))
		Build.box(root, Vector3(w + 0.05, 0.15, w * 0.7 + 0.05), m_gold(), Vector3(0, 2.0 + k * 2.0, -2.0))
	# Stair up the front
	for k in 8:
		Build.box(root, Vector3(4.0, 1.0, 1.0), m_sandstone(), Vector3(0, 0.5 + k * 1.0, 6.2 - k * 1.0))
		Build.collider_box(body, Vector3(4.0, 1.0, 1.0), Vector3(0, 0.5 + k * 1.0, 6.2 - k * 1.0))
	var ring := Build.pivot(root, Vector3(0, 16.0, -2.0))
	Build.torus(ring, 5.0, 5.6, m_gold(), Vector3.ZERO, Vector3(90, 0, 0))
	Build.torus(ring, 3.6, 3.9, m_gold(), Vector3.ZERO, Vector3(0, 0, 0))
	var core := Build.sphere(root, 2.2, Build.mat(Color(0.55, 0.45, 0.3), 0.3, 0.6), Vector3(0, 16.0, -2.0), Vector3.ONE, 20)
	var beam := Build.cyl(root, 1.2, 200.0, Build.glow(Color(1.0, 0.85, 0.45, 0.45), 2.5), Vector3(0, 116.0, -2.0), Vector3.ZERO, -1.0, 16)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	var light := Build.light(root, Vector3(0, 14.0, 2.0), Color(1.0, 0.8, 0.45), 0.6, 30.0)
	Build.label(root, "THE SUN ENGINE", Vector3(0, 11.0, 6.0), Color(1.0, 0.85, 0.5), 60)
	return {"root": root, "ring": ring, "core": core, "beam": beam, "light": light, "top": pos + Vector3(0, 8.2, -2.0)}

static func krell_hut(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, Vector3(6.0, 3.0, 4.0), Build.mat(Color(0.42, 0.42, 0.45), 0.6, 0.4), Vector3(0, 1.5, 0))
	Build.collider_box(body, Vector3(6.0, 3.0, 4.0), Vector3(0, 1.5, 0))
	Build.box(root, Vector3(6.2, 0.3, 4.2), m_krell(), Vector3(0, 3.1, 0))
	Build.box(root, Vector3(1.4, 2.2, 0.1), m_dark(), Vector3(-1.5, 1.1, 2.02))
	Build.box(root, Vector3(1.6, 0.5, 0.08), Build.glow(Color(1.0, 0.7, 0.3), 1.5), Vector3(1.3, 2.0, 2.02))
	Build.box(root, Vector3(0.6, 1.2, 0.6), m_dark(), Vector3(2.2, 3.8, -1.0))

static func crate(parent: Node3D, pos: Vector3, yaw: float, krell := true) -> void:
	var b := Build.solid_box(parent, Vector3(1.4, 1.2, 1.4), m_krell() if krell else m_wood(), pos + Vector3(0, 0.6, 0), Vector3(0, yaw, 0))
	Build.box(b, Vector3(1.42, 0.15, 1.42), m_dark(), Vector3(0, 0.3, 0))

static func lamp(parent: Node3D, pos: Vector3, color: Color) -> void:
	Build.cyl(parent, 0.08, 3.2, m_wood(), pos + Vector3(0, 1.6, 0))
	Build.box(parent, Vector3(0.45, 0.45, 0.45), Build.mat(Color(0.35, 0.25, 0.15), 0.8), pos + Vector3(0, 3.3, 0))
	Build.sphere(parent, 0.18, Build.glow(color, 3.0), pos + Vector3(0, 3.3, 0), Vector3.ONE, 8)
	Build.light(parent, pos + Vector3(0, 3.0, 0), color, 1.2, 8.0)

## A glowing courier ring for the timed run.
static func race_ring(parent: Node3D, pos: Vector3, yaw: float) -> MeshInstance3D:
	var r := Build.torus(parent, 2.6, 3.0, Build.glow(Color(0.3, 1.0, 0.8, 0.85), 2.5), pos + Vector3(0, 3.0, 0), Vector3(90, rad_to_deg(yaw), 0))
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r
