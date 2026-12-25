class_name Foundry
extends RefCounted
## Layout, ground height and builders for Kaldra, the Builders' foundry world (Episode 7).
## A dusk world of rust-red moss and brass. The south is the Lowlands: the landing site, the salvager
## town of Anvilhome (built inside a fallen Builder ring segment), three gravity anchors and the
## Scrapfields. A sheer 22-metre cliff, the Scarp, cuts the map east to west. On top of it is the
## Anvil: the Krell Board's harvest yard, three lane harvesters, the Grinder's scrap heap and the
## Great Forge, where the Forge Titan stands waist-deep in slag. The only way up is the Sky Stair:
## sixteen stone plates that float back into place once the anchors are woken.

const HALF := 200.0
const RES := 170

const LANDING := Vector2(-130, 140)
const TOWN := Vector2(-58, 96)
const TOWN_GATE := Vector2(-90, 118)
const ANCHORS := [Vector2(-150, 44), Vector2(-12, 54), Vector2(96, 104)]
const SCRAPFIELDS := Vector2(130, 60)
const COGS := [Vector2(118, 44), Vector2(152, 74), Vector2(136, 92), Vector2(30, 150), Vector2(-164, 96)]
const STAIR_X0 := 52.0
const STAIR_STEP := -3.6
const STAIR_COUNT := 16
const YARD := Vector2(64, -84)
const HARVESTERS := [Vector2(104, -62), Vector2(40, -126), Vector2(118, -128)]
const SCRAPHEAP := Vector2(150, -28)
const FORGE := Vector2(-64, -134)
const FORGE_GATE := Vector2(-64, -98)

const LOW_H := 2.0
const PLAT_H := 24.0
const ARENA_R := 28.0

const ZONES := [
	[Vector2(-130, 140), 18.0, 2.0, 12.0],
	[Vector2(-58, 96), 32.0, 2.4, 14.0],
	[Vector2(-150, 44), 7.0, 2.2, 8.0],
	[Vector2(-12, 54), 7.0, 2.2, 8.0],
	[Vector2(96, 104), 7.0, 2.2, 8.0],
	[Vector2(64, -84), 26.0, 24.0, 10.0],
	[Vector2(104, -62), 6.0, 24.0, 6.0],
	[Vector2(40, -126), 6.0, 24.0, 6.0],
	[Vector2(118, -128), 6.0, 24.0, 6.0],
	[Vector2(150, -28), 14.0, 24.0, 8.0],
	[Vector2(-64, -98), 7.0, 24.0, 8.0],
]

const PATHS := [
	[Vector2(-130, 126), Vector2(-112, 120), Vector2(-90, 116), Vector2(-78, 108)],
	[Vector2(-80, 80), Vector2(-120, 60), Vector2(-150, 50)],
	[Vector2(-40, 76), Vector2(-14, 60)],
	[Vector2(-30, 90), Vector2(20, 96), Vector2(60, 100), Vector2(90, 104)],
	[Vector2(10, 52), Vector2(40, 30), Vector2(54, 18)],
	[Vector2(96, 96), Vector2(118, 70), Vector2(130, 60)],
	[Vector2(-2, -26), Vector2(-10, -44)],
	[Vector2(-10, -44), Vector2(20, -64), Vector2(50, -78)],
	[Vector2(78, -76), Vector2(100, -64)],
	[Vector2(60, -96), Vector2(44, -118)],
	[Vector2(80, -98), Vector2(112, -124)],
	[Vector2(-10, -44), Vector2(-40, -70), Vector2(-64, -92)],
	[Vector2(90, -60), Vector2(130, -40), Vector2(146, -30)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 7171
	_noise.frequency = 0.008
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 7373
	_detail.frequency = 0.07

## The line of the Scarp: north of it is the Anvil, south is the Lowlands.
static func cliff_z(x: float) -> float:
	return -18.0 + sin(x * 0.02) * 8.0 + sin(x * 0.05 + 1.3) * 3.0

static func on_plateau(p: Vector2) -> bool:
	return p.y < cliff_z(p.x)

## The sixteen Sky Stair plates: where each one hangs once the anchors are awake.
static func stair_plate(k: int) -> Vector3:
	var x := STAIR_X0 + k * STAIR_STEP
	return Vector3(x, LOW_H + 1.45 + k * 1.3, cliff_z(x) + 4.0)

static func stair_top() -> Vector3:
	var last := stair_plate(STAIR_COUNT - 1)
	return Vector3(last.x, PLAT_H, cliff_z(last.x) - 6.0)

static func stair_base() -> Vector3:
	var first := stair_plate(0)
	return Vector3(first.x + 6.0, LOW_H, first.z + 6.0)

static func height_at(x: float, z: float) -> float:
	var there := Frontier.whole("kaldra", x, z)
	if not is_nan(there):
		return there
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var pd := path_distance(p)
	var low := LOW_H + n * 6.0 + _detail.get_noise_2d(x, z) * 0.3
	if pd < 6.0:
		low = lerpf(low, LOW_H + n * 1.0, (1.0 - smoothstep(1.5, 6.0, pd)) * 0.85)
	elif pd > 8.0:
		var ridge := pow(maxf(0.0, _noise.get_noise_2d(x * 1.7 + 40.0, z * 1.7)), 2.0) * 30.0
		low += ridge * smoothstep(8.0, 16.0, pd)
	var high := PLAT_H + n * 2.5 + _detail.get_noise_2d(x * 0.5, z * 0.5) * 0.4
	if pd < 6.0:
		high = lerpf(high, PLAT_H + n * 0.5, (1.0 - smoothstep(1.5, 6.0, pd)) * 0.85)
	elif pd > 10.0:
		high += pow(maxf(0.0, _noise.get_noise_2d(x * 1.3 - 60.0, z * 1.3)), 2.0) * 26.0 * smoothstep(10.0, 18.0, pd)
	var cz := cliff_z(x)
	# A clear strip along the foot of the Scarp under the Sky Stair
	if x > -10.0 and x < 64.0 and z > cz and z < cz + 14.0:
		low = lerpf(low, LOW_H, 1.0 - smoothstep(cz + 9.0, cz + 14.0, z))
	var h := lerpf(high, low, smoothstep(cz - 2.5, cz + 2.5, z))
	# Cliffs round the edge of the map
	var side := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, side - 160.0) / 40.0, 1.4) * 50.0
	# The Great Forge: a sunken round floor walled by a brass-capped rim, open to the south gate
	var fd := p.distance_to(FORGE)
	if fd < 66.0:
		var rim := smoothstep(ARENA_R + 1.0, ARENA_R + 6.0, fd) * (1.0 - smoothstep(38.0, 62.0, fd)) * 16.0
		var gx := absf(p.x - FORGE_GATE.x)
		if p.y > FORGE.y and gx < 6.0:
			rim *= smoothstep(3.0, 6.0, gx)
		h = lerpf(h, PLAT_H, 1.0 - smoothstep(ARENA_R, ARENA_R + 8.0, fd)) + rim
	for zone in ZONES:
		var d := p.distance_to(zone[0])
		var w := 1.0 - smoothstep(zone[1], zone[1] + zone[3], d)
		h = lerpf(h, zone[2], w)
	return Frontier.blend("kaldra", x, z, h)

static func path_distance(p: Vector2) -> float:
	var best := 1e9
	for path in PATHS:
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var ab := b - a
			var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * t))
	return Frontier.near_road("kaldra", p, best)

static func in_zone(p: Vector2, margin := 0.0) -> bool:
	for zone in ZONES:
		if p.distance_to(zone[0]) < zone[1] + margin:
			return true
	return p.distance_to(FORGE) < ARENA_R + 30.0 + margin

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var p := Vector2(x, z)
	var c: Color
	var cz := cliff_z(x)
	if z > cz + 2.0:
		# Lowlands: rust moss and copper grass
		c = Color(0.5, 0.22, 0.16).lerp(Color(0.62, 0.36, 0.2), n)
		if p.distance_to(TOWN) < 34.0:
			c = c.lerp(Color(0.46, 0.34, 0.22), 0.5)
		if p.distance_to(SCRAPFIELDS) < 36.0:
			c = c.lerp(Color(0.36, 0.32, 0.3), 0.6)
	else:
		# The Anvil: ash-grey stone with brass streaks
		c = Color(0.38, 0.35, 0.34).lerp(Color(0.5, 0.42, 0.32), n)
	if pd < 3.5:
		c = c.lerp(Color(0.72, 0.6, 0.42), (1.0 - smoothstep(1.4, 3.5, pd)) * 0.7)
	# The Scarp's face and high ridges: dark violet basalt
	if absf(z - cz) < 3.0 and h > LOW_H + 2.0 and h < PLAT_H - 1.0:
		c = Color(0.26, 0.22, 0.28).lerp(Color(0.34, 0.28, 0.34), n)
	var ridge_start := (LOW_H + 9.0) if z > cz + 2.0 else (PLAT_H + 6.0)
	if h > ridge_start:
		c = c.lerp(Color(0.3, 0.25, 0.3), clampf((h - ridge_start) / 10.0, 0.0, 0.85))
	if p.distance_to(FORGE) < ARENA_R + 1.0:
		c = Color(0.3, 0.27, 0.26).lerp(Color(0.4, 0.33, 0.27), n)
	if p.distance_to(YARD) < 24.0:
		c = Color(0.32, 0.32, 0.34).lerp(Color(0.38, 0.37, 0.38), n)
	return c

# ================================================================== materials
static func m_stone() -> Material:
	return Build.mat(Color(0.4, 0.34, 0.31), 0.85, 0.1, 0.0, "masonry")

static func m_stone_dark() -> Material:
	return Build.mat(Color(0.24, 0.21, 0.22), 0.9, 0.05)

static func m_brass() -> Material:
	return Build.mat(Color(0.82, 0.6, 0.3), 0.3, 0.85)

static func m_copper() -> Material:
	return Build.mat(Color(0.7, 0.38, 0.24), 0.4, 0.7)

static func m_steel() -> Material:
	return Build.mat(Color(0.42, 0.43, 0.46), 0.4, 0.75)

static func m_dark() -> Material:
	return Build.mat(Color(0.12, 0.12, 0.14), 0.5, 0.6)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_grav() -> Material:
	return Build.glow(Color(0.72, 0.55, 1.0, 0.85), 2.2)

static func m_slag() -> Material:
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 w = UV * 6.0;
	float a = sin(w.x * 1.3 + TIME * 0.5 + sin(w.y * 1.7 + TIME * 0.3) * 2.0) * 0.5 + 0.5;
	float b = sin(w.y * 2.1 - TIME * 0.4 + w.x * 0.9) * 0.5 + 0.5;
	vec3 crust = vec3(0.18, 0.06, 0.04);
	vec3 hot = mix(vec3(1.0, 0.35, 0.05), vec3(1.0, 0.8, 0.3), b);
	ALBEDO = mix(crust, hot * 1.5, pow(a * b, 1.2));
}
"""
	m.shader = s
	return m

# ================================================================== builders
## An Anvilhome workshop: a copper-roofed shed of salvaged Builder plate with a canvas awning.
## Returns the point just outside the door.
static func shed(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, accent: Color, sign_text := "", flat := false) -> Vector3:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, Vector3(size.x + 0.6, 0.4, size.z + 0.6), m_stone_dark(), Vector3(0, 0.2, 0))
	Build.box(root, size, m_stone(), Vector3(0, size.y * 0.5 + 0.4, 0))
	Build.box(root, Vector3(size.x + 0.2, 0.3, size.z + 0.2), m_brass(), Vector3(0, size.y * 0.55 + 0.4, 0))
	root.add_to_group("house")
	if not flat:
		Cottage._roof(root, size, size.y + 0.4, Color(0.62, 0.26, 0.18), size.x >= size.z, "tiles")
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Build.box(root, Vector3(0.45, size.y + 0.04, 0.45), m_brass(), Vector3(sx * size.x * 0.5, size.y * 0.5 + 0.4, sz * size.z * 0.5))
	if not flat:
		Build.cyl(root, 0.38, 3.0, m_copper(), Vector3(size.x * 0.28, size.y + 2.2, -size.z * 0.15), Vector3.ZERO, 0.3, 16)
		Cottage._smoke(root, Vector3(size.x * 0.28, size.y + 3.8, -size.z * 0.15))
	Build.collider_box(body, size, Vector3(0, size.y * 0.5 + 0.4, 0))
	var front := size.z * 0.5
	Models.place(root, "town/door_forge", Vector3(0, 0.4, front), 0.0, 1.0, {"paint_accent": accent.darkened(0.2), "metal_iron": Color(0.5, 0.36, 0.2)})
	Build.box(root, Vector3(size.x * 0.8, 0.08, 2.2), Build.mat(accent, 0.85), Vector3(0, size.y + 0.1, front + 1.0), Vector3(-14, 0, 0))
	for side in [-1, 1]:
		Build.cyl(root, 0.07, size.y - 0.2, m_brass(), Vector3(size.x * 0.38 * side, (size.y - 0.2) * 0.5 + 0.3, front + 2.0))
		if size.x > 5.4:
			Models.place(root, "town/window_forge", Vector3(size.x * 0.33 * side, 2.0, front), 0.0, 1.1,
				{"glow_cool": Color(1.0, 0.72, 0.38), "metal_iron": Color(0.5, 0.36, 0.2)})
	if sign_text != "":
		Cottage.board(root, sign_text, Vector3(0, size.y + 0.75, front + 2.15), Color(0.26, 0.17, 0.12), "planks_dark", Color(1.0, 0.8, 0.45), size.x)
	Build.light(root, Vector3(0, 2.8, front + 1.6), Color(1.0, 0.75, 0.45), 1.2, 8.0)
	return root.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, front + 2.4)

## A brass street lamp with a hanging ember-glass globe.
static func lamp(parent: Node3D, pos: Vector3, color := Color(1.0, 0.7, 0.35)) -> void:
	Build.cyl(parent, 0.1, 3.4, m_brass(), pos + Vector3(0, 1.7, 0), Vector3.ZERO, 0.07, 8)
	Build.box(parent, Vector3(0.9, 0.08, 0.08), m_brass(), pos + Vector3(0.4, 3.35, 0))
	Build.sphere(parent, 0.22, Build.glow(color, 3.0), pos + Vector3(0.8, 3.0, 0), Vector3.ONE, 10)
	Build.light(parent, pos + Vector3(0.8, 3.0, 0), color, 1.1, 8.0)

## A copper-leaf tree: a twisted dark trunk and a crown of rust-orange leaf clusters.
static func tree(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var leaf: Color = [Color(1, 1, 1), Color(0.85, 0.75, 0.85), Color(1.0, 1.2, 1.2), Color(0.75, 0.75, 1.0)][rng.randi() % 4]
	var h := rng.randf_range(4.0, 6.5) * s
	var yaw := rng.randf_range(-6, 6)
	rng.randf_range(-6, 6)
	Foliage.single(parent, "copperleaf", pos, h / 4.4, yaw, leaf)
	for k in rng.randi_range(3, 5):
		for d in 4:
			rng.randf()

## A heap of Builder scrap: carved blocks on their corners, a bent brass ring, and whatever else the salvagers could not lift. Solid,
## so it can be climbed.
static func scrap(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	for k in 24:
		rng.randf()                 # the lie of everything planted after it depends on how many were drawn here
	var ring := rng.randf() < 0.6
	var lean := rng.randf_range(50, 80) if ring else 0.0
	var turn := rng.randf() * 90.0 if ring else 0.0
	var own := RandomNumberGenerator.new()
	own.seed = hash(Vector2i(roundi(pos.x * 10.0), roundi(pos.z * 10.0)))
	var stone := {"glyph_stone": Color(0.42, 0.30, 0.26), "rock_stone": Color(0.42, 0.30, 0.26), "brass_trim": Color(0.72, 0.48, 0.20)}
	for k in own.randi_range(2, 3):
		var a := own.randf() * TAU
		var at := pos + Vector3(cos(a), 0, sin(a)) * s * (0.15 if k == 0 else own.randf_range(0.75, 1.15))
		var b := Models.place(parent, "ruins/block", at + Vector3(0, 0.12 * s, 0), own.randf() * 360.0, s * own.randf_range(0.34, 0.62), stone)
		b.rotation += Vector3(own.randf_range(-0.5, 0.5), 0, own.randf_range(-0.5, 0.5))
	var odd: String = ["outlands/ore_cart", "dress/pipe_stack", "dress/wreck_pod", "dress/cable_reel", "dress/generator", "ruins/forge_leaf"][own.randi() % 6]
	var small: float = {"dress/wreck_pod": 0.42, "dress/pipe_stack": 0.5, "outlands/ore_cart": 0.6, "ruins/forge_leaf": 0.4}.get(odd, 0.8)
	var side := own.randf() * TAU
	var o := Models.place(parent, odd, pos + Vector3(cos(side), 0.1, sin(side)) * s * 0.95, own.randf() * 360.0, s * small)
	o.rotation += Vector3(own.randf_range(-0.35, 0.35), 0, own.randf_range(-0.45, 0.45))
	if ring:
		Build.torus(parent, 1.0 * s, 1.25 * s, m_brass(), pos + Vector3(0, 0.6 * s, 0), Vector3(lean, turn, 0))
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = pos
	Build.collider_cyl(body, 1.35 * s, 0.7 * s, Vector3(0, 0.35 * s, 0))
	Build.collider_cyl(body, 0.7 * s, 1.2 * s, Vector3(0, 0.6 * s, 0))

## A Builder cog: a fist-sized brass gear with a glowing violet hub (the Episode 7 collectible).
static func cog(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var spin := Build.pivot(root, Vector3(0, 0.9, 0))
	spin.name = "Spin"
	Build.cyl(spin, 0.45, 0.14, m_brass(), Vector3.ZERO, Vector3(90, 0, 0), -1.0, 12)
	for k in 8:
		var a := k * TAU / 8.0
		Build.box(spin, Vector3(0.16, 0.16, 0.14), m_brass(), Vector3(cos(a) * 0.52, sin(a) * 0.52, 0), Vector3(0, 0, rad_to_deg(a)))
	Build.cyl(spin, 0.16, 0.18, m_grav(), Vector3.ZERO, Vector3(90, 0, 0), -1.0, 10)
	Build.light(root, Vector3(0, 1.0, 0), Color(0.75, 0.55, 1.0), 1.2, 5.0)
	return root

## A Krell landing pad with chevron edging.
static func pad(parent: Node3D, pos: Vector3, r: float) -> void:
	Build.cyl(parent, r, 0.3, m_steel(), pos + Vector3(0, 0.15, 0), Vector3.ZERO, -1.0, 8)
	Build.torus(parent, r - 0.6, r - 0.2, m_krell(), pos + Vector3(0, 0.32, 0))
	for k in 4:
		var a := k * TAU / 4.0
		Build.box(parent, Vector3(0.4, 0.06, 1.6), Build.glow(Color(1.0, 0.7, 0.2), 1.5),
			pos + Vector3(cos(a) * (r - 1.6), 0.33, sin(a) * (r - 1.6)), Vector3(0, -rad_to_deg(a), 0))

## A Krell Board dropship, parked: a squat hull with folded wings and four thrust pods.
static func dropship(parent: Node3D, pos: Vector3, yaw: float, s := 1.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	root.scale = Vector3.ONE * s
	Models.place(root, "krell/dropship")
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.collider_box(body, Vector3(5, 4.6, 14), Vector3(0, 3.0, 0))
	for z in [-3.7, 2.3]:
		for side in [-1, 1]:
			Build.collider_cyl(body, 1.1, 3.6, Vector3(4.45 * side, 3.1, z))
	return root

## The fallen ring segment Anvilhome is built inside: a huge brass-and-stone arc, half buried.
static func ring_arc(parent: Node3D, centre: Vector3, r: float, yaw: float) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = centre + Vector3(0, -r * 0.55, 0)
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	var segs := 22
	for i in segs:
		var a := lerpf(0.55, PI - 0.55, float(i) / (segs - 1))
		var p := Vector3(cos(a) * r, sin(a) * r, 0)
		var seg_len := r * (PI - 1.1) / (segs - 1) * 1.08
		var blk := Models.place(root, "outlands/ring_block", p, 0.0, 1.0, {"glyph_stone": Color(0.5, 0.42, 0.38), "glow_cool": Color(0.72, 0.55, 1.0)})
		blk.rotation_degrees = Vector3(0, 0, rad_to_deg(a) - 90.0)
		blk.scale = Vector3(seg_len / 4.62, 1.0, 1.0)
		if p.y < 6.0 + r * 0.55:
			Build.collider_box(body, Vector3(seg_len, 3.2, 6.0), p, Vector3(0, 0, rad_to_deg(a) + 90.0))
