class_name Postlands
extends RefCounted
## Layout, ground height and builders for Farthing, the Dead Letter World (Episode 12). The Builders made one world to hold
## every parcel the lanes could not deliver: golden meadows, brick sorting yards, and heaps of post the size of houses.
## Places: the Returns Desk (where the Tuppence lands), three walled sorting yards (Fragile, Perishable and Overdue), the
## Archive, the Great Sorting Hall in the north-east, and the Stamp Collector's camp in the north-west.

const HALF := 200.0
const RES := 170
const WATER_H := -30.0

const LANDING := Vector2(-134, 134)
const DESK := Vector2(-96, 100)
const BAY := Vector2(-70, 118)
const FRAGILE := Vector2(10, 118)
const PERISHABLE := Vector2(128, 44)
const OVERDUE := Vector2(14, -16)
const YARDS := [Vector2(10, 118), Vector2(128, 44), Vector2(14, -16)]
const YARD_HALF := 18.0
const ARCHIVE := Vector2(-128, -36)
const HALL := Vector2(104, -112)
const HALL_ENTRY := Vector2(66, -80)
const ARENA_R := 30.0
const CAMP := Vector2(-62, -142)

## [centre, flat radius, height]
const FLATS := [[Vector2(-134, 134), 16.0, 2.0], [Vector2(-96, 100), 20.0, 2.0], [Vector2(-70, 118), 11.0, 2.0],
	[Vector2(10, 118), 30.0, 1.0], [Vector2(128, 44), 30.0, 3.0],
	[Vector2(14, -16), 30.0, 2.0], [Vector2(-128, -36), 18.0, 4.0], [Vector2(104, -112), 40.0, 1.0], [Vector2(-62, -142), 16.0, 5.0]]

const PATHS := [
	[Vector2(-134, 134), Vector2(-112, 112), Vector2(-88, 92), Vector2(-52, 96), Vector2(-20, 112)],
	[Vector2(-88, 92), Vector2(-60, 50), Vector2(-30, 10), Vector2(-16, -14)],
	[Vector2(-20, 112), Vector2(-26, 70), Vector2(-60, 50)],
	[Vector2(-26, 70), Vector2(30, 60), Vector2(70, 40), Vector2(98, 42)],
	[Vector2(-30, 10), Vector2(-80, -20), Vector2(-112, -34)],
	[Vector2(98, 42), Vector2(80, -10), Vector2(62, -50), Vector2(66, -80), Vector2(84, -96)],
	[Vector2(-30, 10), Vector2(-10, -50), Vector2(30, -70), Vector2(66, -80)],
	[Vector2(-80, -20), Vector2(-76, -80), Vector2(-64, -126)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 1212
	_noise.frequency = 0.011
	_noise.fractal_octaves = 3
	_detail = FastNoiseLite.new()
	_detail.seed = 1840
	_detail.frequency = 0.06

static func entry_dir() -> Vector2:
	return (HALL_ENTRY - HALL).normalized()

static func height_at(x: float, z: float) -> float:
	var there := Frontier.whole("farthing", x, z)
	if not is_nan(there):
		return there
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var h := 3.0 + n * 7.0 + _detail.get_noise_2d(x, z) * 0.35
	h += maxf(0.0, n - 0.12) * 26.0
	var pd := path_distance(p)
	h = lerpf(h, 2.0 + n * 5.0, 1.0 - smoothstep(3.0, 14.0, pd))
	for f in FLATS:
		var d := p.distance_to(f[0])
		if d < f[1] + 16.0:
			h = lerpf(f[2], h, smoothstep(f[1], f[1] + 16.0, d))
	var side := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, side - 170.0) / 30.0, 1.4) * 44.0
	return Frontier.blend("farthing", x, z, h)

static func path_distance(p: Vector2) -> float:
	var best := 1e9
	for path in PATHS:
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var ab: Vector2 = path[i + 1] - a
			var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * t))
	return Frontier.near_road("farthing", p, best)

## Distance to the nearest road or paved yard: nothing grows closer than about two metres.
static func bare_distance(p: Vector2) -> float:
	for y in YARDS:
		if maxf(absf(p.x - y.x), absf(p.y - y.y)) < YARD_HALF + 1.5:
			return 0.0
	if p.distance_to(HALL) < ARENA_R + 3.0 or p.distance_to(DESK) < 12.0 or p.distance_to(BAY) < 7.0 or p.distance_to(ARCHIVE) < 9.0:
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
	var wide := clampf(_noise.get_noise_2d(x * 1.7 + 90.0, z * 1.7) + 0.45, 0.0, 1.0)
	var c := Color(0.72, 0.5, 0.17).lerp(Color(0.86, 0.66, 0.24), n).lerp(Color(0.56, 0.52, 0.2), wide * 0.55)
	c = c.lerp(Color(0.8, 0.38, 0.16), clampf(_noise.get_noise_2d(x * 2.4, z * 2.4 + 60.0) - 0.1, 0.0, 1.0) * 0.9)
	var stone := Color(0.7, 0.62, 0.52).lerp(Color(0.62, 0.55, 0.48), n)
	if pd < 3.4:
		c = c.lerp(stone, 1.0 - smoothstep(1.8, 3.0, pd))
	var p := Vector2(x, z)
	for y in YARDS:
		if maxf(absf(x - y.x), absf(z - y.y)) < YARD_HALF + 2.0:
			c = stone
	if p.distance_to(HALL) < ARENA_R + 3.0 or p.distance_to(DESK) < 12.0 or p.distance_to(BAY) < 8.0 or p.distance_to(LANDING) < 9.0:
		c = c.lerp(stone, 0.95)
	if h > 14.0:
		c = c.lerp(Color(0.74, 0.6, 0.46), clampf((h - 14.0) / 8.0, 0.0, 1.0) * 0.8)
	return c

# ================================================================== materials
static func m_brick() -> Material: return Build.mat(Color(0.72, 0.34, 0.26), 0.88, 0.0, 0.0, "bricks")
static func m_cream() -> Material: return Build.mat(Color(0.95, 0.9, 0.78), 0.6, 0.0, 0.0, "plaster")
static func m_red() -> Material: return Build.mat(Color(0.8, 0.17, 0.15), 0.4, 0.1, 0.0, "paint")
static func m_blue() -> Material: return Build.mat(Color(0.12, 0.3, 0.44), 0.45, 0.1, 0.0, "paint")
static func m_brass() -> Material: return Build.mat(Color(0.84, 0.62, 0.28), 0.3, 0.9)
static func m_card() -> Material: return Build.mat(Color(0.78, 0.57, 0.35), 0.9, 0.0, 0.0, "canvas")
static func m_string() -> Material: return Build.mat(Color(0.94, 0.88, 0.72), 0.9, 0.0, 0.0, "cloth")
static func m_belt() -> Material: return Build.mat(Color(0.14, 0.14, 0.17), 0.85, 0.0, 0.0, "rubber")

# ================================================================== builders
## A parcel you can stand on: size is its full extents and pos the middle of its base.
static func parcel(parent: Node3D, pos: Vector3, size: Vector3, yaw := 0.0, tint := Color(0.78, 0.57, 0.35)) -> StaticBody3D:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.position = pos
	b.rotation.y = deg_to_rad(yaw)
	var mid := Vector3(0, size.y * 0.5, 0)
	Models.place(b, "post/parcel", mid, 0.0, size, {"canvas_card": tint,
		"paint_red": Color(0.85, 0.2, 0.18) if int(absf(pos.x) * 3.0) % 2 == 0 else Color(0.16, 0.35, 0.65)})
	Build.collider_box(b, size, mid)
	return b

static func lamp(parent: Node3D, pos: Vector3) -> void:
	Build.cyl(parent, 0.09, 3.4, m_blue(), pos + Vector3(0, 1.7, 0))
	Build.cyl(parent, 0.22, 0.25, m_brass(), pos + Vector3(0, 0.12, 0))
	Build.cyl(parent, 0.3, 0.12, m_red(), pos + Vector3(0, 3.85, 0), Vector3.ZERO, 0.1)
	Build.sphere(parent, 0.24, Build.glow(Color(1.0, 0.86, 0.6), 2.0), pos + Vector3(0, 3.6, 0), Vector3.ONE,
		14).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A brick and cream post office building. Its counter window faces +Z.
static func office(parent: Node3D, pos: Vector3, yaw: float, size: Vector3, sign_text: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.position = pos
	b.rotation.y = deg_to_rad(yaw)
	Build.box(b, size, m_brick(), Vector3(0, size.y * 0.5, 0))
	Build.box(b, Vector3(size.x + 0.5, 0.6, size.z + 0.5), m_cream(), Vector3(0, 0.3, 0))
	Build.box(b, Vector3(size.x + 0.7, 0.4, size.z + 0.7), m_cream(), Vector3(0, size.y, 0))
	b.add_to_group("house")
	Cottage._roof(b, size, size.y + 0.2, Color(0.16, 0.4, 0.5), size.x >= size.z, "tiles")
	for sx in [-1, 1]:
		Build.box(b, Vector3(0.53, size.y, 0.53), m_cream(), Vector3(sx * size.x * 0.5, size.y * 0.5, size.z * 0.5))
		Models.place(b, "post/sash", Vector3(sx * size.x * 0.36, 1.35, size.z * 0.5), 0.0, 0.95)
		for k in maxi(1, int(size.z / 2.6)):
			Models.place(b, "post/sash", Vector3(sx * size.x * 0.5, 1.35, -size.z * 0.5 + (k + 0.5) * size.z / maxi(1, int(size.z / 2.6))), 90.0 * sx, 0.95)
	Models.place(b, "post/hatch", Vector3(0, 0, size.z * 0.5))
	for k in 6:
		Build.box(b, Vector3(0.56, 0.1, 1.5), m_red() if k % 2 == 0 else m_cream(), Vector3(-1.4 + k * 0.56, 3.15, size.z * 0.5 + 0.7), Vector3(18, 0, 0))
	Build.label(b, sign_text, Vector3(0, size.y * 0.86, size.z * 0.5 + 0.2), Color(1.0, 0.93, 0.75), 130, false)
	Build.collider_box(b, size + Vector3(0.4, 0, 0.4), Vector3(0, size.y * 0.5, 0))
	return b

## Four brick walls round a yard, a clock tower at one corner, and shutters that can close over the top.
## Returns {"lid": StaticBody3D}.
static func yard(parent: Node3D, c: Vector3, half: float, high: float, title: String, tint: Color, tower := true) -> Dictionary:
	var bays := []
	for k in 4:
		var a := k * PI * 0.5
		var d := Vector3(sin(a), 0, cos(a))
		var size := Vector3(half * 2.0 + 1.0, high + 2.0, 1.0) if k % 2 == 0 else Vector3(1.0, high + 2.0, half * 2.0 + 1.0)
		Build.solid_box(parent, size, m_brick() if tower else Build.mat(Color(0.75, 0.9, 1.0, 0.2), 0.1), c + d * half + Vector3(0, high * 0.5 - 1.0, 0))
		var cap := Vector3(size.x + 0.5, 0.45, 1.6) if k % 2 == 0 else Vector3(1.6, 0.45, size.z + 0.5)
		Build.box(parent, cap, m_cream(), c + d * half + Vector3(0, high + 0.1, 0))
		if tower:
			for j in 5:
				var side := Vector3(cos(a), 0, -sin(a)) * (-half + (j + 0.5) * half * 0.4)
				bays.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(half * 0.4 / 8.0, (high + 0.6) / 11.5, 1.0)),
					c + d * (half + 0.42) + side + Vector3(0, -0.4, 0)))
			Build.label(parent, title, c + d * (half + 2.1) + Vector3(0, high + 2.6, 0), Color(1.0, 0.9, 0.66), 420, false).rotation.y = a
	if tower:
		Models.many(parent, "post/bay", bays, {"glow_warm": tint.lerp(Color(1.0, 0.84, 0.56), 0.55)})
		var t := Models.place(parent, "clock_tower", c + Vector3(half + 0.4, -0.2, half + 0.4))
		var tb := StaticBody3D.new()
		t.add_child(tb)
		Build.collider_box(tb, Vector3(6.6, 17.0, 6.6), Vector3(0, 8.5, 0))
		Yards.dress(parent, c, half, high, title, tint)
	else:
		_glazing(parent, c, half, high)
	var lid := StaticBody3D.new()
	parent.add_child(lid)
	lid.position = c + Vector3(0, high + 0.4, 0)
	var n := int(half * 2.0 / 2.4)
	for k in n:
		var bar := Build.box(lid, Vector3(half * 2.0, 0.14, 0.4), Build.glow(Color(1.0, 0.3, 0.25, 0.75), 1.8),
			Vector3(0, 0, -half + (k + 0.5) * half * 2.0 / n))
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(lid, Vector3(half * 2.0, 0.6, half * 2.0), Vector3.ZERO)
	set_lid({"lid": lid}, false)
	return {"lid": lid}

## A glass bay is put together like a hothouse: a brick plinth, iron glazing bars, brass at the corners and a finial on each.
static func _glazing(parent: Node3D, c: Vector3, half: float, high: float) -> void:
	var iron := Build.mat(Color(0.16, 0.26, 0.42), 0.45, 0.35, 0.0, "paint")
	for k in 4:
		var side := Build.pivot(parent, c, Vector3(0, k * 90.0, 0))
		var out := half + 0.52
		Build.box(side, Vector3(half * 2.0 + 1.46, 1.7, 1.24), m_brick(), Vector3(0, 0.0, half))
		Build.box(side, Vector3(half * 2.0 + 1.7, 0.16, 1.44), m_cream(), Vector3(0, 0.92, half))
		for j in 7:
			var x := -half + j * half / 3.0
			Build.box(side, Vector3(0.12, high - 1.0, 0.14), iron, Vector3(x, 0.95 + (high - 1.0) * 0.5, out))
		for y: float in [0.42, 0.74]:
			Build.box(side, Vector3(half * 2.0, 0.12, 0.13), iron, Vector3(0, high * y + 0.5, out))
		# Fanlights in the top row
		for j in 6:
			var x := -half + (j + 0.5) * half / 3.0
			for q in 5:
				var a := (q + 0.5) * PI / 5.0
				var r := half / 6.0
				var bar := Build.box(side, Vector3(0.07, r * 0.66, 0.1), iron, Vector3(x + cos(a) * r * 0.95, high * 0.74 + 0.62 + sin(a) * r * 0.95, out))
				bar.rotation.z = a
		var post := Vector3(half + 0.1, 0, half + 0.1)
		Build.box(side, Vector3(1.3, high + 1.4, 1.3), m_cream(), post + Vector3(0, high * 0.5, 0))
		Build.box(side, Vector3(1.6, 0.3, 1.6), m_brass(), post + Vector3(0, high + 0.6, 0))
		Build.sphere(side, 0.42, m_brass(), post + Vector3(0, high + 1.15, 0), Vector3.ONE, 16)
		Build.cyl(side, 0.1, 0.7, m_brass(), post + Vector3(0, high + 1.8, 0), Vector3.ZERO, 0.01, 10)

static func set_lid(y: Dictionary, on: bool) -> void:
	var l: StaticBody3D = y["lid"]
	l.visible = on
	l.collision_layer = 1 if on else 0

## A spring chute: step on it and it posts you somewhere. Returns the node; its glow can be switched off.
static func chute(parent: Node3D, pos: Vector3, color: Color) -> Node3D:
	var n := Build.pivot(parent, pos)
	Build.cyl(n, 1.6, 0.35, m_blue(), Vector3(0, 0.1, 0), Vector3.ZERO, 1.4, 28)
	Build.cyl(n, 1.15, 0.12, m_brass(), Vector3(0, 0.3, 0), Vector3.ZERO, 1.1, 28)
	var g := Build.torus(n, 0.75, 0.95, Build.glow(color, 3.0), Vector3(0, 0.38, 0))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		var arrow := Build.prism(n, Vector3(0.7, 0.4, 0.1), Build.glow(color, 2.0), Vector3(0, 1.3 + k * 0.55, 0))
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

## A conveyor belt. dir is the way it carries things (yaw in degrees, 0 = +Z).
static func conveyor(parent: Node3D, pos: Vector3, length: float, width: float, yaw: float, speed: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.position = pos
	b.rotation.y = deg_to_rad(yaw)
	Build.box(b, Vector3(width, 0.4, length), m_belt(), Vector3(0, 0.2, 0))
	for sx in [-1, 1]:
		Build.box(b, Vector3(0.35, 0.65, length), m_brass(), Vector3(sx * (width * 0.5 + 0.17), 0.3, 0))
	for k in int(length / 2.0):
		var s := Build.box(b, Vector3(width * 0.9, 0.03, 0.3), Build.mat(Color(0.9, 0.7, 0.25), 0.7), Vector3(0, 0.415, -length * 0.5 + 1.0 + k * 2.0))
		s.name = "Slat%d" % k
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(b, Vector3(width, 0.4, length), Vector3(0, 0.2, 0))
	b.constant_linear_velocity = Basis(Vector3.UP, b.rotation.y) * Vector3(0, 0, speed)
	b.set_meta("speed", speed)
	b.set_meta("length", length)
	return b

static func run_conveyor(b: StaticBody3D, delta: float) -> void:
	var length: float = b.get_meta("length")
	for c in b.get_children():
		if String(c.name).begins_with("Slat"):
			c.position.z = wrapf(c.position.z + float(b.get_meta("speed")) * delta, -length * 0.5, length * 0.5)

## One of the three great seals, on its cushion.
static func seal(parent: Node3D, pos: Vector3, tint: Color) -> Node3D:
	var n := Build.pivot(parent, pos)
	Build.cyl(n, 0.62, 0.16, m_brass(), Vector3.ZERO, Vector3(90, 0, 0), 0.62, 28)
	Build.cyl(n, 0.48, 0.2, Build.glow(tint, 1.6), Vector3.ZERO, Vector3(90, 0, 0), 0.48, 28)
	for k in 12:
		var a := k * TAU / 12.0
		Build.sphere(n, 0.09, m_brass(), Vector3(cos(a) * 0.62, sin(a) * 0.62, 0), Vector3.ONE, 8)
	return n

static func pedestal(parent: Node3D, pos: Vector3) -> void:
	Build.cyl(parent, 1.1, 0.4, m_cream(), pos + Vector3(0, 0.2, 0), Vector3.ZERO, 1.0, 28)
	Build.cyl(parent, 0.55, 0.9, m_red(), pos + Vector3(0, 0.8, 0), Vector3.ZERO, 0.45, 24)
	Build.cyl(parent, 0.75, 0.16, m_brass(), pos + Vector3(0, 1.3, 0), Vector3.ZERO, 0.75, 28)
	Build.light(parent, pos + Vector3(0, 2.4, 0), Color(1.0, 0.75, 0.4), 1.6, 7.0)
