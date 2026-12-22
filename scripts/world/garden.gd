class_name Garden
extends RefCounted
## Layout, ground height and builders for Seren, the Makers' garden (Episode 9). Seren is a world of
## floating islands above a sea of cloud. The Makers, the people the Wayfarers call the Builders, grew
## it as their last home, and their porcelain caretakers, the Keepers, still tend it. Bridges of pale
## stone join the near islands; everything else is crossed with the Lumen Tether, zipping from anchor
## to anchor across open sky. The Krell Board has landed on the great central island, the Yard, and
## is draining the garden's light toward the Heart, where Crane waits in the Liquidator.

const HALF := 200.0
const RES := 170
const VOID_H := -70.0
const CLOUD_Y := -14.0
const FALL_Y := -11.0
const ARENA_R := 29.0

## [id, centre, radius, top height]
const ISLES := [
	["landing", Vector2(-130, 130), 24.0, 12.0],
	["terrace", Vector2(-48, 118), 34.0, 14.0],
	["spire_east", Vector2(8, 150), 13.0, 16.0],
	["spire_south", Vector2(-92, 50), 13.0, 16.0],
	["spire_west", Vector2(-160, 46), 13.0, 10.0],
	["yard", Vector2(50, 20), 42.0, 10.0],
	["underwriter", Vector2(150, -50), 16.0, 12.0],
	["heart", Vector2(-50, -122), 36.0, 14.0],
	["seed_0", Vector2(-100, 168), 6.0, 16.0],
	["seed_1", Vector2(60, 118), 6.0, 15.0],
	["seed_2", Vector2(-170, 120), 6.0, 11.0],
	["seed_3", Vector2(100, 70), 6.0, 12.0],
	["seed_4", Vector2(10, -80), 6.0, 13.0],
]

const SPIRES := ["spire_east", "spire_south", "spire_west"]
const SEEDS := ["seed_0", "seed_1", "seed_2", "seed_3", "seed_4"]
const PYLONS := [Vector2(28, 44), Vector2(80, 30), Vector2(40, -8)]
const ARK := Vector2(58, 2)

## Flat pads: [centre, radius, height, blend]
const FLATS := [
	[Vector2(-130, 130), 14.0, 12.0, 6.0],
	[Vector2(-48, 118), 14.0, 14.0, 8.0],
	[Vector2(52, 18), 24.0, 10.0, 8.0],
	[Vector2(-50, -122), 31.0, 14.0, 3.0],
	[Vector2(150, -50), 9.0, 12.0, 4.0],
]

const PATHS := [
	[Vector2(-110, 127), Vector2(-130, 130)],
	[Vector2(-82, 120), Vector2(-60, 118), Vector2(-48, 118)],
	[Vector2(-48, 118), Vector2(-26, 96)],
	[Vector2(-48, 118), Vector2(-24, 132)],
	[Vector2(-48, 118), Vector2(-62, 92)],
	[Vector2(22, 48), Vector2(52, 18)],
	[Vector2(52, 18), Vector2(80, -2)],
	[Vector2(52, 18), Vector2(28, -12)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 9191
	_noise.frequency = 0.02
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 9393
	_detail.frequency = 0.09

static func isle(id: String) -> Array:
	for i in ISLES:
		if i[0] == id:
			return i
	return []

static func isle_centre(id: String) -> Vector2:
	return isle(id)[1]

static func isle_radius(id: String) -> float:
	return isle(id)[2]

static func isle_height(id: String) -> float:
	return isle(id)[3]

## The island Jax is standing over, or "" over open sky.
static func isle_at(p: Vector2) -> String:
	for i in ISLES:
		if p.distance_to(i[1]) < float(i[2]) - 1.0:
			return i[0]
	return ""

## A point on an island's rim, `inset` metres in from the edge, facing toward `toward`.
static func rim(id: String, toward: Vector2, inset: float) -> Vector2:
	var c := isle_centre(id)
	return c + (toward - c).normalized() * (isle_radius(id) - inset)

static func height_at(x: float, z: float) -> float:
	_init_noise()
	var p := Vector2(x, z)
	var best := VOID_H
	for i in ISLES:
		var c: Vector2 = i[1]
		var r: float = i[2]
		var d := p.distance_to(c)
		if d > r + 4.0:
			continue
		var a := atan2(p.y - c.y, p.x - c.x)
		var edge := r + _noise.get_noise_2d(cos(a) * 30.0 + c.x * 3.0, sin(a) * 30.0 + c.y * 3.0) * 1.6
		var top: float = float(i[3]) + _noise.get_noise_2d(x, z) * 0.8 + _detail.get_noise_2d(x, z) * 0.15
		if r > 20.0:
			top += maxf(0.0, _noise.get_noise_2d(x * 1.7 + 50.0, z * 1.7)) * 3.5 * (1.0 - smoothstep(r * 0.55, r * 0.85, d))
		var cliff := smoothstep(edge - 2.5, edge + 0.5, d)
		best = maxf(best, lerpf(top, VOID_H, cliff))
	if best > VOID_H + 1.0:
		for f in FLATS:
			var fd := p.distance_to(f[0])
			var w := 1.0 - smoothstep(f[1], f[1] + f[3], fd)
			if w > 0.0:
				best = lerpf(best, f[2], w)
	return best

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

static func in_flat(p: Vector2, margin := 0.0) -> bool:
	for f in FLATS:
		if p.distance_to(f[0]) < f[1] + margin:
			return true
	return false

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var p := Vector2(x, z)
	var c := Color(0.34, 0.6, 0.48).lerp(Color(0.46, 0.7, 0.5), n)
	var id := isle_at(p)
	if id == "yard":
		var scorch := 1.0 - smoothstep(16.0, 34.0, p.distance_to(Vector2(52, 18)))
		c = c.lerp(Color(0.42, 0.42, 0.4).lerp(Color(0.5, 0.48, 0.44), n), scorch * 0.85)
	elif id == "heart":
		c = Color(0.42, 0.66, 0.5).lerp(Color(0.62, 0.74, 0.46), n)
	if pd < 3.0:
		c = c.lerp(Color(0.86, 0.83, 0.75), (1.0 - smoothstep(1.4, 3.0, pd)) * 0.85)
	var cliff := 1.0 - smoothstep(VOID_H + 20.0, 4.0, h)
	if h < 6.0:
		c = Color(0.62, 0.58, 0.66).lerp(Color(0.72, 0.68, 0.74), n).lerp(Color(0.78, 0.75, 0.86), cliff * 0.6)
	if p.distance_to(Vector2(-50, -122)) < ARENA_R + 0.5:
		var ring := absf(fmod(p.distance_to(Vector2(-50, -122)), 7.0) - 3.5)
		if ring < 0.35:
			c = c.lerp(Color(0.95, 0.85, 0.55), 0.6)
	return c

# ================================================================== materials
static func m_porcelain() -> Material:
	return Build.mat(Color(0.93, 0.92, 0.88), 0.35, 0.1)

static func m_stone() -> Material:
	return Build.mat(Color(0.84, 0.82, 0.76), 0.7, 0.05)

static func m_gold() -> Material:
	return Build.mat(Color(0.92, 0.74, 0.38), 0.3, 0.85)

static func m_leaf(c := Color(0.3, 0.75, 0.62)) -> Material:
	return Build.mat(c, 0.75)

static func m_bark() -> Material:
	return Build.mat(Color(0.86, 0.84, 0.8), 0.8)

static func m_teal_glow(e := 2.4) -> Material:
	return Build.glow(Color(0.4, 1.0, 0.85), e)

static func m_steel() -> Material:
	return Build.mat(Color(0.42, 0.43, 0.46), 0.4, 0.75)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_dark() -> Material:
	return Build.mat(Color(0.12, 0.12, 0.14), 0.5, 0.6)

# ================================================================== builders
## A Keeper dwelling: a porcelain dome on a stone ring, with a gold rim and a glowing door. Returns the door point.
static func dome(parent: Node3D, pos: Vector3, yaw: float, r: float, sign_text := "", tint := Color(0.4, 1.0, 0.85)) -> Vector3:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.cyl(root, r * 1.12, 0.6, m_stone(), Vector3(0, 0.3, 0), Vector3.ZERO, r * 1.05, 16)
	var shell := Build.sphere(root, r, m_porcelain(), Vector3(0, 0.6, 0), Vector3(1, 0.85, 1), 18)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Build.torus(root, r * 0.98, r * 1.06, m_gold(), Vector3(0, 0.9, 0))
	Build.torus(root, r * 0.3, r * 0.36, m_gold(), Vector3(0, 0.6 + r * 0.84, 0))
	Build.sphere(root, r * 0.22, Build.glow(tint, 2.2), Vector3(0, 0.6 + r * 0.86, 0), Vector3(1, 0.6, 1), 10)
	var door := Build.box(root, Vector3(1.4, 2.2, 0.3), Build.glow(tint, 1.4), Vector3(0, 1.7, r * 0.93))
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(root, 0.9, 1.05, m_gold(), Vector3(0, 2.0, r * 0.95), Vector3(90, 0, 0))
	Build.collider_cyl(body, r * 0.92, r * 1.3, Vector3(0, r * 0.65, 0))
	if sign_text != "":
		Build.label(root, sign_text, Vector3(0, r * 1.6 + 1.2, 0), tint.lerp(Color.WHITE, 0.4), 68)
	return root.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, r + 1.8)

## A lumen tree: a pale twisting trunk with a crown of teal leaves and hanging lights.
static func lumen_tree(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var lean := Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8))
	var h := 5.5 * s
	var trunk := Build.cyl(parent, 0.28 * s, h, m_bark(), pos + Vector3(0, h * 0.5, 0), lean, 0.18 * s, 7)
	trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var top := pos + Basis.from_euler(lean * PI / 180.0) * Vector3(0, h, 0)
	var leaf := m_leaf(Color(0.3, 0.75, 0.62).lerp(Color(0.5, 0.82, 0.55), rng.randf()))
	for k in 4:
		var off := Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(-0.4, 0.8), rng.randf_range(-1.4, 1.4)) * s
		Build.sphere(parent, rng.randf_range(1.3, 2.0) * s, leaf, top + off, Vector3(1, 0.7, 1), 8)
	for k in 3:
		var a := rng.randf() * TAU
		var lp := top + Vector3(cos(a) * 1.8 * s, -1.2 * s - rng.randf() * 0.6, sin(a) * 1.8 * s)
		var bulb := Build.sphere(parent, 0.14 * s, m_teal_glow(3.0), lp, Vector3(1, 1.3, 1), 6)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A cluster of lumen blooms: big pale flowers with glowing centres.
static func blooms(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var cols := [Color(1.0, 0.6, 0.75), Color(0.7, 0.85, 1.0), Color(1.0, 0.9, 0.55), Color(0.75, 1.0, 0.85)]
	for k in rng.randi_range(3, 6):
		var off := Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)) * s
		var h := rng.randf_range(0.5, 1.3) * s
		var stem := Build.cyl(parent, 0.04 * s, h, m_leaf(Color(0.3, 0.6, 0.4)), pos + off + Vector3(0, h * 0.5, 0), Vector3.ZERO, 0.03 * s, 4)
		stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var c: Color = cols[rng.randi() % cols.size()]
		var head := Build.cyl(parent, 0.12 * s, 0.1 * s, Build.mat(c, 0.6), pos + off + Vector3(0, h, 0), Vector3(rng.randf_range(-15, 15), 0, rng.randf_range(-15, 15)), 0.32 * s, 7)
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var core := Build.sphere(parent, 0.09 * s, Build.glow(c, 2.6), pos + off + Vector3(0, h + 0.06 * s, 0), Vector3.ONE, 5)
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A Maker arch: two pale stone legs and a gold-banded lintel.
static func arch(parent: Node3D, pos: Vector3, yaw_deg: float, w := 6.0, h := 7.0) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation_degrees.y = yaw_deg
	for side in [-1, 1]:
		Build.solid_box(root, Vector3(0.9, h, 0.9), m_stone(), Vector3(w * 0.5 * side, h * 0.5, 0))
		Build.box(root, Vector3(1.1, 0.3, 1.1), m_gold(), Vector3(w * 0.5 * side, h * 0.7, 0))
	Build.box(root, Vector3(w + 1.6, 0.8, 1.1), m_stone(), Vector3(0, h + 0.4, 0))
	Build.box(root, Vector3(w + 1.7, 0.2, 1.15), m_gold(), Vector3(0, h + 0.1, 0))
	var gem := Build.sphere(root, 0.4, m_teal_glow(3.0), Vector3(0, h + 0.4, 0.6), Vector3(1, 1, 0.5), 8)
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A waterfall pouring off an island's rim into the clouds.
static func waterfall(parent: Node3D, pos: Vector3, out: Vector2, width: float) -> void:
	var yaw := atan2(out.x, out.y)
	var water := Build.mat(Color(0.75, 0.92, 1.0, 0.55), 0.05, 0.2)
	var fall_h := pos.y - CLOUD_Y
	var sheet := Build.box(parent, Vector3(width, fall_h, 0.3), water, Vector3(pos.x + out.x * 0.8, pos.y - fall_h * 0.5, pos.z + out.y * 0.8), Vector3(0, rad_to_deg(yaw), 0))
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lip := Build.box(parent, Vector3(width, 0.2, 2.2), water, Vector3(pos.x - out.x * 0.3, pos.y + 0.05, pos.z - out.y * 0.3), Vector3(0, rad_to_deg(yaw), 0))
	lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A Bloom Spire: a tall porcelain stalk with a closed bud of stone petals on top. Returns
## {"bud": the petal pivots, "core": the bud's light, "beam": the waking beam, "root": the spire}.
static func bloom_spire(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.cyl(root, 3.4, 1.0, m_stone(), Vector3(0, 0.5, 0), Vector3.ZERO, 3.0, 12)
	var stalk := Build.cyl(root, 0.9, 12.0, m_porcelain(), Vector3(0, 7.0, 0), Vector3.ZERO, 1.4, 10)
	stalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 4:
		Build.torus(root, 1.15 - k * 0.08, 1.35 - k * 0.08, m_gold(), Vector3(0, 2.5 + k * 3.0, 0))
	var core := Build.sphere(root, 1.2, Build.glow(Color(0.5, 0.6, 0.6), 0.6), Vector3(0, 14.2, 0), Vector3.ONE, 14)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var petals: Array = []
	for k in 6:
		var a := k * TAU / 6.0
		var pv := Build.pivot(root, Vector3(cos(a) * 0.9, 13.0, sin(a) * 0.9))
		pv.rotation.y = -a + PI * 0.5
		Build.box(pv, Vector3(1.4, 3.4, 0.25), m_porcelain(), Vector3(0, 1.6, 0), Vector3(-14, 0, 0))
		Build.box(pv, Vector3(1.45, 0.15, 0.3), m_gold(), Vector3(0, 3.2, -0.4), Vector3(-14, 0, 0))
		petals.append(pv)
	var beam := Build.cyl(root, 0.8, 200.0, Build.glow(Color(0.5, 1.0, 0.85, 0.45), 2.4), Vector3(0, 115.0, 0), Vector3.ZERO, -1.0, 10)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	Build.collider_cyl(body, 3.2, 1.0, Vector3(0, 0.5, 0))
	Build.collider_cyl(body, 1.3, 13.0, Vector3(0, 7.5, 0))
	return {"root": root, "bud": petals, "core": core, "beam": beam}

## The Heartseed: a vast pale tree at the centre of the Heart Garden, its crown full of light.
static func heart_tree(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9595
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		Build.cyl(root, 0.9, 7.0, m_bark(), Vector3(cos(a) * 3.6, 1.6, sin(a) * 3.6), Vector3(cos(a + PI * 0.5) * 40.0, 0, sin(a + PI * 0.5) * 40.0), 0.4, 7)
	var trunk := Build.cyl(root, 3.6, 26.0, m_bark(), Vector3(0, 13.0, 0), Vector3.ZERO, 2.6, 12)
	trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 5:
		var a2 := k * TAU / 5.0
		Build.cyl(root, 0.6, 12.0, m_bark(), Vector3(cos(a2) * 5.0, 28.0, sin(a2) * 5.0), Vector3(cos(a2 + PI * 0.5) * 50.0, 0, sin(a2 + PI * 0.5) * 50.0), 0.3, 6)
	var crown := Build.pivot(root, Vector3(0, 32.0, 0))
	for k in 9:
		var off := Vector3(rng.randf_range(-8, 8), rng.randf_range(-2, 4), rng.randf_range(-8, 8))
		Build.sphere(crown, rng.randf_range(4.5, 7.0), m_leaf(Color(0.35, 0.78, 0.66).lerp(Color(0.6, 0.85, 0.55), rng.randf())), off, Vector3(1, 0.65, 1), 10)
	var lights: Array = []
	for k in 14:
		var lp := Vector3(rng.randf_range(-9, 9), rng.randf_range(-5, -1), rng.randf_range(-9, 9))
		var b := Build.sphere(crown, 0.35, Build.glow(Color(0.6, 0.65, 0.65), 0.8), lp, Vector3(1, 1.4, 1), 6)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lights.append(b)
	var seed_core := Build.sphere(root, 2.0, Build.glow(Color(0.5, 0.55, 0.55), 0.8), Vector3(0, 5.5, 0), Vector3(1, 1.3, 1), 14)
	seed_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_cyl(body, 3.2, 26.0, Vector3(0, 13.0, 0))
	return {"root": root, "crown": crown, "lights": lights, "seed": seed_core}

## A Maker seed (the Episode 9 collectible): a glowing seed pod floating over a little plinth.
static func seed_pod(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	Build.cyl(root, 0.65, 0.6, m_stone(), Vector3(0, 0.3, 0), Vector3.ZERO, 0.5, 8)
	Build.torus(root, 0.45, 0.52, m_gold(), Vector3(0, 0.62, 0))
	var spin := Build.pivot(root, Vector3(0, 1.4, 0))
	spin.name = "Spin"
	var pod := Build.sphere(spin, 0.3, Build.glow(Color(0.6, 1.0, 0.7), 3.0), Vector3.ZERO, Vector3(1, 1.5, 1), 10)
	pod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		Build.box(spin, Vector3(0.06, 0.5, 0.22), m_gold(), Vector3(cos(k * TAU / 3.0) * 0.32, 0, sin(k * TAU / 3.0) * 0.32), Vector3(0, -k * 120.0, 0))
	Build.light(root, Vector3(0, 1.5, 0), Color(0.6, 1.0, 0.7), 1.3, 6.0)
	return root

## A Board siphon clamp: a yellow-and-black clamp bolted to a Maker structure, draining its light down a
## cable. It has a tether ring on its face: the Lumen Tether rips it away.
static func siphon_clamp(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	Build.box(root, Vector3(1.6, 1.2, 0.8), m_krell(), Vector3.ZERO)
	Build.box(root, Vector3(1.7, 0.2, 0.85), m_dark(), Vector3(0, 0.35, 0))
	Build.box(root, Vector3(1.7, 0.2, 0.85), m_dark(), Vector3(0, -0.35, 0))
	var eye := Build.box(root, Vector3(0.9, 0.18, 0.06), Build.glow(Color(1.0, 0.45, 0.15), 3.0), Vector3(0, 0.0, 0.42))
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := Build.torus(root, 0.3, 0.4, m_teal_glow(3.0), Vector3(0, 0, 0.5), Vector3(90, 0, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root
