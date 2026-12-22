class_name Ashlands
extends RefCounted
## Layout, ground height and builders for Embrys, the forge world at the end of Veil lane seven (Episode 5).
## A lava river runs east to west across the whole valley: Cinder Rest and the landing site are on the
## north shelf, Vance's refinery and the caldera are to the south. The river crusts over once its
## three magma vents are cooled.

const HALF := 200.0
const RES := 170

const LANDING := Vector2(-110, 150)
const OUTPOST := Vector2(-58, 98)
const FIELDS := Vector2(118, 108)
const REFINERY := Vector2(58, -58)
const REFINERY_GATE := Vector2(40, -26)
const RUINS := Vector2(-48, -70)
const CALDERA := Vector2(-30, -140)
const CALDERA_GATE := Vector2(-30, -110)
const VENT_X := [-128.0, -36.0, 70.0]
const SHARDS := [Vector2(96, 128), Vector2(140, 92), Vector2(150, 140), Vector2(106, 76), Vector2(132, 60)]

const RIVER_HALF := 8.0
const LAVA_Y := 0.6
const RIVER_BED := 0.35
const SHELF_H := 4.0
const SOUTH_H := 4.0
const ARENA_H := 9.0
const ARENA_R := 23.0
const LAKE_R := 9.0
const LAKE_Y := 8.3

const ZONES := [
	[Vector2(-110, 150), 18.0, 4.0, 14.0],
	[Vector2(-58, 98), 30.0, 4.5, 16.0],
	[Vector2(58, -58), 30.0, 4.0, 14.0],
	[Vector2(-48, -70), 16.0, 5.0, 12.0],
	[Vector2(-30, -110), 8.0, 8.5, 14.0],
	[Vector2(118, 108), 20.0, 5.0, 14.0],
]

const PATHS := [
	[Vector2(-110, 136), Vector2(-96, 124), Vector2(-80, 112), Vector2(-70, 106)],
	[Vector2(-46, 76), Vector2(-40, 60), Vector2(-40, 46)],
	[Vector2(-40, 18), Vector2(-26, 0), Vector2(0, -10), Vector2(26, -22), Vector2(40, -30)],
	[Vector2(-26, 0), Vector2(-40, -30), Vector2(-48, -60)],
	[Vector2(-48, -80), Vector2(-38, -96), Vector2(-30, -112)],
	[Vector2(-34, 90), Vector2(0, 90), Vector2(40, 96), Vector2(80, 104), Vector2(100, 106)],
	[Vector2(-80, 84), Vector2(-110, 70), Vector2(-128, 52)],
	[Vector2(30, 90), Vector2(54, 70), Vector2(70, 52)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 5151
	_noise.frequency = 0.009
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 3131
	_detail.frequency = 0.06

static func river_z(x: float) -> float:
	return 32.0 + sin(x * 0.022) * 12.0 + sin(x * 0.05 + 1.3) * 4.0

static func river_distance(p: Vector2) -> float:
	return abs(p.y - river_z(p.x))

static func vent_spot(i: int) -> Vector2:
	var x: float = VENT_X[i]
	return Vector2(x, river_z(x) + RIVER_HALF + 7.0)

static func in_river(p: Vector2) -> bool:
	return river_distance(p) < RIVER_HALF - 0.6

static func in_lake(p: Vector2) -> bool:
	return p.distance_to(CALDERA) < LAKE_R - 0.4

static func height_at(x: float, z: float) -> float:
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var base := SHELF_H if z > river_z(x) else SOUTH_H
	var h := base + n * 5.0 + _detail.get_noise_2d(x, z) * 0.4
	var pd := path_distance(p)
	if pd < 6.0:
		h = lerp(h, base + n * 1.5, (1.0 - smoothstep(1.5, 6.0, pd)) * 0.7)
	# Basalt spires and ridges out on the shelves
	if pd > 8.0:
		var ridge := pow(max(0.0, _noise.get_noise_2d(x * 1.8 + 40.0, z * 1.8)), 2.0) * 40.0
		h += ridge * smoothstep(8.0, 16.0, pd)
	for zone in ZONES:
		var d := p.distance_to(zone[0])
		var w := 1.0 - smoothstep(zone[1], zone[1] + zone[3], d)
		h = lerp(h, zone[2], w)
	for i in 3:
		var vd := p.distance_to(vent_spot(i))
		h = lerp(h, base, 1.0 - smoothstep(5.0, 11.0, vd))
	# The lava river channel
	var rd := river_distance(p)
	if rd < RIVER_HALF + 6.0:
		h = lerp(h, RIVER_BED, 1.0 - smoothstep(RIVER_HALF - 1.0, RIVER_HALF + 6.0, rd))
	# The caldera: a raised ring platform round a lava lake, walled by the crater rim
	var cd := p.distance_to(CALDERA)
	if cd < 60.0:
		var rim := smoothstep(ARENA_R + 1.0, ARENA_R + 6.0, cd) * (1.0 - smoothstep(34.0, 58.0, cd)) * 22.0
		var gate := Vector2(p.x - CALDERA_GATE.x, p.y - CALDERA_GATE.y)
		if p.y > CALDERA.y and abs(gate.x) < 6.0:
			rim *= smoothstep(3.0, 6.0, abs(gate.x))
		var plat := lerpf(h, ARENA_H, 1.0 - smoothstep(ARENA_R, ARENA_R + 8.0, cd))
		h = plat + rim
		if cd < LAKE_R:
			h = lerp(h, LAKE_Y - 0.25, 1.0 - smoothstep(LAKE_R - 1.5, LAKE_R, cd))
	# Cliffs round the edge of the valley
	var side: float = max(abs(x), abs(z))
	h += pow(max(0.0, side - 160.0) / 40.0, 1.4) * 50.0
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
	return p.distance_to(CALDERA) < ARENA_R + 30.0 + margin

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var c := Color(0.2, 0.17, 0.17).lerp(Color(0.3, 0.25, 0.23), n)
	var p := Vector2(x, z)
	if pd < 3.5:
		c = c.lerp(Color(0.45, 0.36, 0.3), (1.0 - smoothstep(1.4, 3.5, pd)) * 0.7)
	var rd := river_distance(p)
	if rd < RIVER_HALF + 8.0:
		c = c.lerp(Color(0.45, 0.2, 0.1), (1.0 - smoothstep(RIVER_HALF, RIVER_HALF + 8.0, rd)) * 0.6)
	if p.distance_to(OUTPOST) < 30.0:
		c = c.lerp(Color(0.38, 0.33, 0.3), 0.5)
	if p.distance_to(FIELDS) < 50.0:
		c = c.lerp(Color(0.32, 0.22, 0.3), (1.0 - smoothstep(20.0, 50.0, p.distance_to(FIELDS))) * 0.5)
	var cd := p.distance_to(CALDERA)
	if cd < ARENA_R + 1.0:
		c = Color(0.3, 0.26, 0.24).lerp(Color(0.4, 0.3, 0.25), n)
	if h > 14.0:
		c = c.lerp(Color(0.12, 0.1, 0.11), clamp((h - 14.0) / 10.0, 0.0, 0.8))
	return c

# ================================================================== materials
static func m_basalt() -> Material:
	return Build.mat(Color(0.14, 0.12, 0.12), 0.85)

static func m_basalt_light() -> Material:
	return Build.mat(Color(0.3, 0.26, 0.25), 0.85)

static func m_steel() -> Material:
	return Build.mat(Color(0.45, 0.46, 0.48), 0.4, 0.75)

static func m_rust() -> Material:
	return Build.mat(Color(0.55, 0.3, 0.18), 0.7, 0.4)

static func m_dark() -> Material:
	return Build.mat(Color(0.12, 0.12, 0.14), 0.5, 0.6)

static func m_krell() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)

static func m_teal() -> Material:
	return Build.mat(Color(0.2, 0.55, 0.55), 0.5, 0.4)

static func m_glass() -> Material:
	return Build.glow(Color(0.35, 0.9, 1.0, 0.85), 2.2)

static func m_lava() -> Material:
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float crust = 0.0;
void fragment() {
	vec2 w = UV * vec2(60.0, 4.0);
	float flow = sin(w.x * 0.7 - TIME * 0.6 + sin(w.y * 2.0 + TIME * 0.3) * 1.5) * 0.5 + 0.5;
	float cells = sin(w.x * 2.3 + sin(w.y * 3.1) * 2.0 - TIME * 0.4) * sin(w.y * 2.7 + w.x * 0.4) * 0.5 + 0.5;
	vec3 hot = mix(vec3(1.0, 0.32, 0.05), vec3(1.0, 0.78, 0.25), flow * cells);
	vec3 dark = mix(vec3(0.09, 0.08, 0.09), vec3(0.25, 0.22, 0.22), cells);
	float seams = smoothstep(0.85, 1.0, cells) * 0.4;
	ALBEDO = mix(hot * 1.6, dark + vec3(0.6, 0.15, 0.02) * seams, crust);
}
"""
	m.shader = s
	return m

# ================================================================== builders
## A Cinder Rest building: a squat, riveted steel cabin on stilts with a teal stripe, vents and a lit door.
## Returns the point just outside the door.
static func cabin(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, accent: Color, sign_text := "") -> Vector3:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, Vector3(size.x + 0.6, 0.6, size.z + 0.6), m_basalt_light(), Vector3(0, 0.3, 0))
	Build.box(root, size, m_steel(), Vector3(0, size.y * 0.5 + 0.6, 0))
	Build.collider_box(body, Vector3(size.x + 0.6, size.y + 0.6, size.z + 0.6), Vector3(0, (size.y + 0.6) * 0.5, 0))
	Build.box(root, Vector3(size.x + 0.05, 0.5, size.z + 0.05), Build.mat(accent, 0.5, 0.3), Vector3(0, size.y * 0.75 + 0.6, 0))
	Build.box(root, Vector3(size.x + 0.4, 0.3, size.z + 0.4), m_dark(), Vector3(0, size.y + 0.75, 0))
	for k in 3:
		Build.box(root, Vector3(size.x + 0.08, 0.06, 0.08), m_dark(), Vector3(0, 1.2 + k * size.y * 0.25, size.z * 0.5))
	var front := size.z * 0.5
	Build.box(root, Vector3(1.6, 2.4, 0.15), m_dark(), Vector3(0, 1.8, front + 0.04))
	Build.box(root, Vector3(1.8, 0.2, 0.3), Build.glow(Color(1.0, 0.7, 0.35), 1.5), Vector3(0, 3.15, front + 0.12))
	for side in [-1, 1]:
		Build.box(root, Vector3(0.9, 0.7, 0.08), Build.glow(Color(0.5, 0.95, 1.0), 1.3), Vector3(size.x * 0.3 * side, 2.4, front + 0.03))
	Cottage.module(root, size, 0.6, accent, Color(0.5, 0.95, 1.0))
	Build.cyl(root, 0.35, 2.4, m_rust(), Vector3(size.x * 0.35, size.y + 1.9, -size.z * 0.25), Vector3.ZERO, 0.28, 10)
	if sign_text != "":
		Build.label(root, sign_text, Vector3(0, size.y + 2.2, front * 0.5), accent.lightened(0.4), 84)
	Build.light(root, Vector3(0, 3.0, front + 1.4), Color(1.0, 0.7, 0.4), 1.0, 7.0)
	return root.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, front + 2.2)

static func crate(parent: Node3D, pos: Vector3, yaw: float, krell := true) -> void:
	var b := Build.solid_box(parent, Vector3(1.4, 1.2, 1.4), m_krell() if krell else m_rust(), pos + Vector3(0, 0.6, 0), Vector3(0, yaw, 0))
	Build.box(b, Vector3(1.42, 0.15, 1.42), m_dark(), Vector3(0, 0.3, 0))

static func lamp(parent: Node3D, pos: Vector3, color: Color) -> void:
	Build.cyl(parent, 0.09, 3.4, m_steel(), pos + Vector3(0, 1.7, 0))
	Build.box(parent, Vector3(0.5, 0.35, 0.5), m_dark(), pos + Vector3(0, 3.45, 0))
	Build.sphere(parent, 0.2, Build.glow(color, 3.0), pos + Vector3(0, 3.2, 0), Vector3.ONE, 8)
	Build.light(parent, pos + Vector3(0, 3.0, 0), color, 1.2, 8.0)

## A starglass crystal cluster: cyan shards that glow against the black rock.
static func crystal_cluster(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	for k in 5:
		var h := rng.randf_range(1.0, 2.6) * s
		var c := Build.cyl(parent, 0.28 * s, h, m_glass(), pos + Vector3(rng.randf_range(-0.6, 0.6) * s, h * 0.45, rng.randf_range(-0.6, 0.6) * s), Vector3(rng.randf_range(-25, 25), rng.randf() * 90.0, rng.randf_range(-25, 25)), 0.0, 6)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A Veil-builder forge pillar: dark stone with a channel of molten light running up it.
static func forge_pillar(parent: Node3D, p: Vector3, h: float, broken := false) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.global_position = p
	var hh := h * (0.55 if broken else 1.0)
	Build.box(body, Vector3(2.0, 0.6, 2.0), m_basalt_light(), Vector3(0, 0.3, 0))
	Build.box(body, Vector3(1.3, hh, 1.3), m_basalt(), Vector3(0, hh * 0.5 + 0.6, 0))
	Build.box(body, Vector3(0.2, hh * 0.9, 1.34), Build.glow(Color(1.0, 0.55, 0.2), 2.0), Vector3(0, hh * 0.5 + 0.6, 0))
	if not broken:
		Build.box(body, Vector3(2.0, 0.5, 2.0), m_basalt_light(), Vector3(0, hh + 0.85, 0))
	Build.collider_box(body, Vector3(1.4, hh + 0.6, 1.4), Vector3(0, (hh + 0.6) * 0.5, 0))

## A refinery prisoner cage: a barred steel box with a glowing Krell lock. Returns [root, door].
static func cage(parent: Node3D, pos: Vector3, yaw: float) -> Array:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	root.add_child(body)
	Build.box(root, Vector3(3.6, 0.3, 3.6), m_dark(), Vector3(0, 0.15, 0))
	Build.box(root, Vector3(3.6, 0.3, 3.6), m_dark(), Vector3(0, 3.35, 0))
	for k in 7:
		Build.cyl(root, 0.06, 3.1, m_steel(), Vector3(-1.65 + k * 0.55, 1.75, -1.7), Vector3.ZERO, -1.0, 6)
		for side in [-1, 1]:
			Build.cyl(root, 0.06, 3.1, m_steel(), Vector3(1.7 * side, 1.75, -1.65 + k * 0.55), Vector3.ZERO, -1.0, 6)
	Build.collider_box(body, Vector3(3.6, 3.5, 0.3), Vector3(0, 1.75, -1.7))
	Build.collider_box(body, Vector3(0.3, 3.5, 3.6), Vector3(-1.7, 1.75, 0))
	Build.collider_box(body, Vector3(0.3, 3.5, 3.6), Vector3(1.7, 1.75, 0))
	var door := StaticBody3D.new()
	root.add_child(door)
	for k in 7:
		Build.cyl(door, 0.06, 3.1, m_steel(), Vector3(-1.65 + k * 0.55, 1.75, 1.7), Vector3.ZERO, -1.0, 6)
	Build.box(door, Vector3(0.6, 0.5, 0.25), m_krell(), Vector3(0.6, 1.6, 1.8))
	Build.sphere(door, 0.12, Build.glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(0.6, 1.6, 1.95), Vector3.ONE, 8)
	Build.collider_box(door, Vector3(3.6, 3.5, 0.3), Vector3(0, 1.75, 1.7))
	return [root, door]
