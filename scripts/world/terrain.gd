class_name Terrain
extends RefCounted
## Height function and layout for the planet Verdance. Every system that needs the ground
## height (mesh, collision, props, spawns, map) goes through height_at() so they all agree.

const HALF_SIZE := 200.0
const RES := 180               # grid cells per side
const WATER_LEVEL := -1.4

const SHIP := Vector2(-8, 140)
const TOWN := Vector2(0, 0)
const CAMP := Vector2(58, -78)
const RUINS := Vector2(-40, -120)
const GROVE := Vector2(52, 18)
const GULLY := Vector2(-80, 16)

# Flattened areas: [center, radius, height, falloff]
const ZONES := [
	[Vector2(-8, 140), 20.0, 2.0, 18.0],     # landing clearing
	[Vector2(0, 0), 45.0, 4.0, 18.0],        # Mossgate
	[Vector2(58, -78), 12.0, 3.0, 14.0],     # Varn's camp
	[Vector2(-40, -120), 36.0, 0.0, 16.0],   # observatory ruins
	[Vector2(52, 18), 16.0, 3.5, 14.0],      # glowfruit grove
	[Vector2(-80, 16), 16.0, -0.5, 12.0],    # western gully
	[Vector2(0, -44), 10.0, 4.0, 14.0],      # Kito's range outside north gate
]

# Walkable dirt trails
const PATHS := [
	[Vector2(-8, 128), Vector2(-4, 112), Vector2(6, 92), Vector2(3, 72), Vector2(0, 55), Vector2(-2, 42), Vector2(0, 30)],
	[Vector2(0, -30), Vector2(2, -46), Vector2(16, -56), Vector2(36, -66), Vector2(56, -76)],
	[Vector2(58, -82), Vector2(46, -100), Vector2(24, -112), Vector2(4, -118), Vector2(-14, -120)],
	[Vector2(30, 0), Vector2(42, 10), Vector2(50, 16)],
	[Vector2(-30, 0), Vector2(-48, 6), Vector2(-64, 12), Vector2(-76, 16)],
]

## Another world can take over the ground height (and water level) used by shared systems
static var height_override := Callable()
static var water_level := WATER_LEVEL

static func reset_world() -> void:
	height_override = Callable()
	water_level = WATER_LEVEL

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 4242
	_noise.frequency = 0.0075
	_noise.fractal_octaves = 4
	_detail = FastNoiseLite.new()
	_detail.seed = 99
	_detail.frequency = 0.05

static func river_z(x: float) -> float:
	return 55.0 + sin(x * 0.022) * 14.0 + sin(x * 0.061) * 4.0

static func river_factor(x: float, z: float) -> float:
	## 1 in the middle of the river, 0 on dry land
	var d: float = abs(z - river_z(x))
	return 1.0 - smoothstep(4.0, 9.0, d)

static func height_at(x: float, z: float) -> float:
	if height_override.is_valid():
		return height_override.call(x, z)
	var there := Frontier.whole("verdance", x, z)
	if not is_nan(there):
		return there
	_init_noise()
	var h: float = _noise.get_noise_2d(x, z) * 9.0 + _detail.get_noise_2d(x, z) * 0.8 + 2.5
	# Paths: gently smoothed toward a lower, flatter profile
	var p := Vector2(x, z)
	var pd := path_distance(p)
	if pd < 6.0:
		var w2 := (1.0 - smoothstep(1.5, 6.0, pd)) * 0.5
		h = lerp(h, min(h, _noise.get_noise_2d(x, z) * 4.0 + 2.5), w2)
	# Flattened zones
	for zone in ZONES:
		var d := p.distance_to(zone[0])
		var w := 1.0 - smoothstep(zone[1], zone[1] + zone[3], d)
		h = lerp(h, zone[2], w)
	# Rising cliffs at the map edge
	var edge: float = max(abs(x), abs(z))
	h += pow(max(0.0, edge - 152.0) / 48.0, 1.6) * 38.0
	# River channel (not under the town or the bridge deck which spans it)
	var r := river_factor(x, z)
	if r > 0.0:
		h = lerp(h, -4.0, r)
	return Frontier.blend("verdance", x, z, h)

static func path_distance(p: Vector2) -> float:
	var best := 1e9
	for path in PATHS:
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var ab := b - a
			var t: float = clamp((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = min(best, p.distance_to(a + ab * t))
	return Frontier.near_road("verdance", p, best)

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
	var grass := Color(0.16, 0.42, 0.14).lerp(Color(0.27, 0.55, 0.16), n)
	var moss := Color(0.1, 0.32, 0.18)
	var c := grass.lerp(moss, clamp(_noise.get_noise_2d(x * 3.0, z * 3.0) + 0.3, 0.0, 1.0) * 0.6)
	var dirt := Color(0.45, 0.33, 0.2).lerp(Color(0.38, 0.28, 0.18), n)
	if pd < 3.5:
		c = c.lerp(dirt, 1.0 - smoothstep(1.8, 3.5, pd))
	var p := Vector2(x, z)
	if p.distance_to(TOWN) < 34.0 or p.distance_to(SHIP) < 14.0:
		c = c.lerp(dirt, 0.35)
	if p.distance_to(RUINS) < 40.0:
		c = c.lerp(Color(0.33, 0.36, 0.3), 0.5)
	if h < WATER_LEVEL + 0.6:
		c = c.lerp(Color(0.5, 0.45, 0.32), clamp((WATER_LEVEL + 0.6 - h) / 1.5, 0.0, 1.0))
	if h > 14.0:
		c = c.lerp(Color(0.42, 0.4, 0.36), clamp((h - 14.0) / 8.0, 0.0, 1.0))
	return c
