class_name Glacier
extends RefCounted
## Layout, ground height and builders for the ice world Tessaly (Episode 3). Like Terrain does for
## Verdance, every system that needs the ground height goes through height_at().
## The Veil-builder vault interior sits away from the valley, around VAULT, on a flat floor.

const HALF := 200.0
const RES := 170

const LANDING := Vector2(0, 150)
const STATION := Vector2(-30, 58)
const LAKE := Vector2(48, 10)
const DIG := Vector2(20, -82)
const DEN := Vector2(-112, -80)
const VALVES := [Vector2(98, 78), Vector2(112, -32), Vector2(-100, 0)]
const BEACONS := [Vector2(150, 118), Vector2(-142, 112), Vector2(152, -70), Vector2(-62, -58)]
const VAULT_DOOR := Vector2(20, -112)
const WALL_Z := -106.0

## The vault interior (x beyond 450 is all vault floor at height 0)
const VAULT := Vector3(600, 0, 0)

# Flattened areas: [center, radius, height, falloff]
const ZONES := [
	[Vector2(0, 150), 20.0, 2.0, 16.0],
	[Vector2(-30, 58), 34.0, 4.0, 16.0],
	[Vector2(20, -82), 28.0, 3.0, 14.0],
	[Vector2(-112, -80), 15.0, 1.5, 12.0],
	[Vector2(98, 78), 9.0, 5.0, 10.0],
	[Vector2(112, -32), 10.0, 3.5, 10.0],
	[Vector2(-100, 0), 9.0, 6.0, 10.0],
]

const PATHS := [
	[Vector2(0, 136), Vector2(-6, 118), Vector2(-14, 104), Vector2(-24, 92)],
	[Vector2(-30, 26), Vector2(-22, 6), Vector2(-6, -22), Vector2(6, -48), Vector2(16, -60)],
	[Vector2(2, 64), Vector2(30, 60), Vector2(60, 66), Vector2(86, 76)],
	[Vector2(-62, 52), Vector2(-80, 30), Vector2(-94, 10)],
	[Vector2(-4, 40), Vector2(30, 30), Vector2(70, -6), Vector2(100, -26)],
	[Vector2(-60, 40), Vector2(-90, -40), Vector2(-108, -68)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 7171
	_noise.frequency = 0.008
	_noise.fractal_octaves = 4
	_detail = FastNoiseLite.new()
	_detail.seed = 313
	_detail.frequency = 0.06

static func in_vault(x: float) -> bool:
	return x > 450.0

static func height_at(x: float, z: float) -> float:
	if x > 450.0:
		return 0.0
	_init_noise()
	var h: float = _noise.get_noise_2d(x, z) * 8.0 + _detail.get_noise_2d(x, z) * 0.5 + 3.0
	var p := Vector2(x, z)
	var pd := path_distance(p)
	if pd < 6.0:
		var w2 := (1.0 - smoothstep(1.5, 6.0, pd)) * 0.5
		h = lerp(h, min(h, _noise.get_noise_2d(x, z) * 3.5 + 3.0), w2)
	for zone in ZONES:
		var d := p.distance_to(zone[0])
		var w := 1.0 - smoothstep(zone[1], zone[1] + zone[3], d)
		h = lerp(h, zone[2], w)
	# The frozen lake: dead flat ice with banks
	var ld := p.distance_to(LAKE)
	if ld < 40.0:
		h = lerp(h, -0.6, 1.0 - smoothstep(28.0, 40.0, ld))
	# Valley walls
	var side: float = max(abs(x), z)
	h += pow(max(0.0, side - 150.0) / 50.0, 1.5) * 42.0
	# The northern glacier: a sheer ice wall, with the vault door cut into its foot
	if z < WALL_Z:
		var k: float = clamp((WALL_Z - z) / 7.0, 0.0, 1.0)
		h += k * k * 30.0 + max(0.0, WALL_Z - 7.0 - z) * 0.6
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
	return p.distance_to(LAKE) < 34.0 + margin

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var snow := Color(0.86, 0.9, 0.96).lerp(Color(0.95, 0.97, 1.0), n)
	var c := snow.lerp(Color(0.78, 0.84, 0.94), clamp(_noise.get_noise_2d(x * 3.0, z * 3.0) + 0.2, 0.0, 1.0) * 0.5)
	if pd < 3.5:
		c = c.lerp(Color(0.7, 0.72, 0.78), (1.0 - smoothstep(1.6, 3.5, pd)) * 0.7)
	var p := Vector2(x, z)
	var ld := p.distance_to(LAKE)
	if ld < 30.0:
		var ice := Color(0.55, 0.78, 0.95).lerp(Color(0.68, 0.86, 0.98), n)
		c = c.lerp(ice, 1.0 - smoothstep(24.0, 30.0, ld))
	if p.distance_to(STATION) < 30.0 or p.distance_to(LANDING) < 14.0 or p.distance_to(DIG) < 24.0:
		c = c.lerp(Color(0.66, 0.68, 0.72), 0.35)
	if p.distance_to(DIG) < 20.0:
		c = c.lerp(Color(0.45, 0.42, 0.4), 0.3)
	if z < WALL_Z - 1.0:
		c = c.lerp(Color(0.55, 0.75, 0.92), clamp((WALL_Z - 1.0 - z) / 5.0, 0.0, 1.0))
	if h > 18.0 and z > WALL_Z:
		c = c.lerp(Color(0.5, 0.52, 0.58), clamp((h - 18.0) / 10.0, 0.0, 0.6))
	return c

# ================================================================== materials
static func m_metal() -> Material:
	return Build.mat(Color(0.36, 0.38, 0.42), 0.4, 0.7)

static func m_dark() -> Material:
	return Build.mat(Color(0.16, 0.17, 0.2), 0.5, 0.5)

static func m_panel() -> Material:
	return Build.mat(Color(0.88, 0.9, 0.92), 0.5, 0.2)

static func m_orange() -> Material:
	return Build.mat(Color(0.95, 0.45, 0.15), 0.45, 0.3)

static func m_snow() -> Material:
	return Build.mat(Color(0.95, 0.97, 1.0), 0.9)

static func m_rock() -> Material:
	return Build.mat(Color(0.4, 0.42, 0.48), 0.85)

static func m_ice() -> Material:
	return Build.mat(Color(0.62, 0.82, 0.98, 0.85), 0.08, 0.2)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_stone() -> Material:
	return Build.mat(Color(0.3, 0.32, 0.4), 0.6, 0.2)

static func m_gold() -> Material:
	return Build.mat(Color(0.78, 0.68, 0.42), 0.3, 0.75)

# ================================================================== builders
## A Frostline prefab: insulated box, curved roof, lit windows, a door and a sign.
static func module(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, accent: Color, sign: String) -> Vector3:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, size, m_panel(), Vector3(0, size.y * 0.5, 0))
	Build.collider_box(body, size, Vector3(0, size.y * 0.5, 0))
	var roof := Build.cyl(root, size.z * 0.5, size.x - 0.04, Build.mat(accent, 0.5, 0.3), Vector3(0, size.y, 0), Vector3(0, 0, 90), -1.0, 24)
	roof.scale = Vector3(0.45, 1, 1)
	var snow := Build.cyl(root, size.z * 0.35, size.x - 0.2, m_snow(), Vector3(0, size.y + size.z * 0.0675 + 0.08, 0), Vector3(0, 0, 90), -1.0, 24)
	snow.scale = Vector3(0.45, 1, 1)
	for k in [-0.5, -0.17, 0.17, 0.5]:
		var rib := Build.cyl(root, size.z * 0.5 + 0.08, 0.3, m_dark(), Vector3(k * (size.x - 0.4), size.y, 0), Vector3(0, 0, 90), -1.0, 24)
		rib.scale = Vector3(0.47, 1, 1)
	Build.box(root, Vector3(size.x + 0.3, 0.4, size.z + 0.3), m_dark(), Vector3(0, 0.2, 0))
	Build.box(root, Vector3(size.x + 0.2, 0.3, size.z + 0.2), m_dark(), Vector3(0, size.y - 0.1, 0))
	var front := size.z * 0.5
	Build.box(root, Vector3(1.8, 2.6, 0.2), m_dark(), Vector3(0, 1.3, front + 0.05))
	Build.box(root, Vector3(2.2, 0.2, 0.3), Build.mat(accent, 0.5, 0.3), Vector3(0, 2.7, front + 0.1))
	var win := Build.glow(Color(1.0, 0.85, 0.55), 1.6)
	for i in range(-1, 2, 2):
		Build.box(root, Vector3(1.2, 0.8, 0.08), win, Vector3(i * size.x * 0.3, 2.2, front + 0.04))
	Build.label(root, sign, Vector3(0, size.y + 1.4, front * 0.6), accent.lightened(0.3), 54)
	Build.light(root, Vector3(0, 3.0, front + 1.2), Color(1.0, 0.8, 0.55), 1.2, 7.0)
	# Returns the point just outside the door
	return root.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, front + 2.2)

static func dome(parent: Node3D, pos: Vector3, radius: float, color: Color) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.global_position = pos
	var d := Build.sphere(body, radius, Build.mat(color, 0.4, 0.2), Vector3.ZERO, Vector3(1, 0.7, 1), 20)
	d.position.y = 0.0
	Build.torus(body, radius - 0.1, radius + 0.25, m_dark(), Vector3(0, 0.15, 0))
	Build.collider_cyl(body, radius * 0.9, radius * 1.3, Vector3(0, radius * 0.3, 0))

static func pine(mm_green: Array, mm_snow: Array, trunks: Array, pos: Vector3, s: float) -> void:
	trunks.append(Transform3D(Basis().scaled(Vector3(0.35 * s, 1.6 * s, 0.35 * s)), pos + Vector3(0, 0.8 * s, 0)))
	for k in 3:
		var r := (1.9 - k * 0.5) * s
		var y := (1.4 + k * 1.3) * s
		mm_green.append(Transform3D(Basis().scaled(Vector3(r, 2.0 * s, r)), pos + Vector3(0, y + 1.0 * s, 0)))
		mm_snow.append(Transform3D(Basis().scaled(Vector3(r * 0.75, 1.1 * s, r * 0.75)), pos + Vector3(0, y + 1.75 * s, 0)))

static func multimesh(parent: Node3D, mesh: Mesh, xforms: Array, material: Material, shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func cone_mesh() -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 8
	c.rings = 1
	return c

static func lamp(parent: Node3D, pos: Vector3, color: Color) -> void:
	Build.cyl(parent, 0.08, 3.4, m_dark(), pos + Vector3(0, 1.7, 0))
	Build.box(parent, Vector3(0.5, 0.2, 0.5), m_dark(), pos + Vector3(0, 3.45, 0))
	Build.sphere(parent, 0.18, Build.glow(color, 3.5), pos + Vector3(0, 3.25, 0), Vector3.ONE, 8)
	Build.light(parent, pos + Vector3(0, 3.0, 0), color, 1.4, 9.0)

static func crate(parent: Node3D, pos: Vector3, yaw: float, krell := true) -> void:
	var b := Build.solid_box(parent, Vector3(1.4, 1.2, 1.4), m_krell() if krell else Build.mat(Color(0.35, 0.45, 0.6), 0.6), pos + Vector3(0, 0.6, 0), Vector3(0, yaw, 0))
	Build.box(b, Vector3(1.42, 0.15, 1.42), m_dark(), Vector3(0, 0.3, 0))
	Build.box(b, Vector3(1.3, 0.08, 1.3), m_snow(), Vector3(0, 0.62, 0))

## The Krell drill rig: a lattice tower over a shaft, with a spinning bit. Returns the bit pivot.
static func drill(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.cyl(root, 4.5, 0.6, m_dark(), Vector3(0, 0.3, 0), Vector3.ZERO, -1.0, 24)
	Build.cyl(root, 3.2, 0.7, Build.mat(Color(0.05, 0.06, 0.08)), Vector3(0, 0.36, 0), Vector3.ZERO, -1.0, 24)
	for i in 4:
		var a := i * TAU / 4.0 + PI * 0.25
		var leg := Vector3(cos(a), 0, sin(a)) * 4.2
		Build.box(root, Vector3(0.4, 16.0, 0.4), m_krell(), leg * 0.55 + Vector3(0, 8.0, 0), Vector3(-sin(a) * 12.0, 0, cos(a) * 12.0))
		Build.collider_box(body, Vector3(0.6, 16.0, 0.6), leg * 0.55 + Vector3(0, 8.0, 0), Vector3(-sin(a) * 12.0, 0, cos(a) * 12.0))
	for k in 4:
		Build.torus(root, 2.6 - k * 0.35, 2.85 - k * 0.35, m_krell(), Vector3(0, 3.5 + k * 3.5, 0))
	Build.box(root, Vector3(3.0, 1.6, 3.0), m_metal(), Vector3(0, 16.2, 0))
	Build.sphere(root, 0.35, Build.glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(0, 17.3, 0), Vector3.ONE, 8)
	var bit := Node3D.new()
	bit.position = Vector3(0, 6.0, 0)
	root.add_child(bit)
	Build.cyl(bit, 0.5, 10.0, m_metal(), Vector3(0, 3.0, 0))
	for k in 6:
		Build.box(bit, Vector3(1.6 - k * 0.2, 0.25, 0.25), m_dark(), Vector3(0, -1.5 + k * 0.9, 0), Vector3(0, k * 40.0, 20))
	Build.cyl(bit, 0.9, 2.0, m_metal(), Vector3(0, -2.5, 0), Vector3.ZERO, 0.0, 12)
	Build.light(root, Vector3(0, 12.0, 0), Color(1.0, 0.7, 0.4), 2.5, 22.0)
	return bit

## A Krell prefab hut.
static func hut(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, Vector3(6.0, 3.0, 4.0), Build.mat(Color(0.4, 0.41, 0.45), 0.6, 0.4), Vector3(0, 1.5, 0))
	Build.collider_box(body, Vector3(6.0, 3.0, 4.0), Vector3(0, 1.5, 0))
	Build.box(root, Vector3(6.2, 0.3, 4.2), m_krell(), Vector3(0, 3.1, 0))
	Build.box(root, Vector3(6.1, 0.2, 4.1), m_snow(), Vector3(0, 3.35, 0))
	Build.box(root, Vector3(1.4, 2.2, 0.1), m_dark(), Vector3(-1.5, 1.1, 2.02))
	Build.box(root, Vector3(1.6, 0.5, 0.08), Build.glow(Color(1.0, 0.7, 0.3), 1.5), Vector3(1.3, 2.0, 2.02))

static func floodlight(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	for i in 3:
		var a := i * TAU / 3.0
		Build.box(root, Vector3(0.1, 4.6, 0.1), m_dark(), Vector3(cos(a) * 0.7, 2.2, sin(a) * 0.7), Vector3(sin(a) * 10.0, 0, -cos(a) * 10.0))
	Build.box(root, Vector3(1.6, 0.9, 0.5), m_krell(), Vector3(0, 4.6, 0), Vector3(-20, 0, 0))
	Build.box(root, Vector3(1.4, 0.7, 0.05), Build.glow(Color(1.0, 0.95, 0.8), 4.0), Vector3(0, 4.55, 0.28), Vector3(-20, 0, 0))
	var sl := SpotLight3D.new()
	sl.light_color = Color(1.0, 0.92, 0.8)
	sl.light_energy = 3.0
	sl.spot_range = 28.0
	sl.spot_angle = 35.0
	sl.position = Vector3(0, 4.6, 0.4)
	sl.rotation_degrees = Vector3(-30, 180, 0)
	root.add_child(sl)

static func beacon(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	for i in 3:
		var a := i * TAU / 3.0
		Build.box(root, Vector3(0.12, 3.0, 0.12), m_metal(), Vector3(cos(a) * 0.6, 1.4, sin(a) * 0.6), Vector3(sin(a) * 12.0, 0, -cos(a) * 12.0))
	Build.box(root, Vector3(0.7, 0.6, 0.7), Build.mat(Color(0.3, 0.55, 0.85), 0.5, 0.3), Vector3(0, 2.9, 0))
	Build.cyl(root, 0.03, 1.4, m_dark(), Vector3(0, 3.9, 0))
	var cups := Build.pivot(root, Vector3(0, 4.5, 0))
	cups.name = "Cups"
	for i in 3:
		var a := i * TAU / 3.0
		Build.box(cups, Vector3(0.5, 0.04, 0.04), m_dark(), Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), Vector3(0, -rad_to_deg(a), 0))
		Build.sphere(cups, 0.1, m_panel(), Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), Vector3.ONE, 8)
	var lamp := Build.sphere(root, 0.15, Build.glow(Color(1.0, 0.3, 0.2), 3.0), Vector3(0, 3.3, 0), Vector3.ONE, 8)
	lamp.name = "Lamp"
	Build.collider_box(body, Vector3(1.4, 3.4, 1.4), Vector3(0, 1.7, 0))
	return root

## The vault door in the glacier wall: a stone arch with the Veil-builders' gold ring.
static func vault_door(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var body := StaticBody3D.new()
	root.add_child(body)
	for side in [-1, 1]:
		Build.box(root, Vector3(2.0, 9.0, 3.0), m_stone(), Vector3(4.2 * side, 4.5, 0))
		Build.collider_box(body, Vector3(2.0, 9.0, 3.0), Vector3(4.2 * side, 4.5, 0))
	Build.box(root, Vector3(10.4, 2.0, 3.2), m_stone(), Vector3(0, 9.6, 0))
	Build.torus(root, 3.0, 3.4, m_gold(), Vector3(0, 4.6, 1.2), Vector3(90, 0, 0))
	var portal := Build.cyl(root, 3.0, 0.1, Build.glow(Color(0.5, 0.75, 1.0, 0.55), 1.4), Vector3(0, 4.6, 1.0), Vector3(90, 0, 0), -1.0, 32)
	portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(root, Vector3(0, 4.0, 3.0), Color(0.5, 0.8, 1.0), 2.0, 14.0)
