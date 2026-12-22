class_name Stormfront
extends RefCounted
## Layout, ground height and builders for Vesper, the storm moon (Episode 11). Vesper is red dust flats
## under a storm that has not stopped for three hundred years, broken by tall flat-topped mesas. The
## storm is held in check by three Builder storm anchors on the high mesas and the Stormwell, a Builder
## machine in a crater called the Eye. Vents in the rock throw up columns of rising air: with the Gust
## Glider, Jax rides them up onto the mesas.
## Places: Stormwatch (the weather station mesa where the Kestrel lands), the three anchor mesas (the
## Needle, the Anvil and the Spindle), Corsair Rock (the Gale Syndicate's sky-dock, reached by a ramp),
## Gallows Mesa (the Quartermaster's), three small pinnacles, and the Eye.

const HALF := 200.0
const RES := 170
const FLOOR_H := 0.0
const WATER_H := -30.0

const STORMWATCH := Vector2(-120, 120)
const LANDING := Vector2(-134, 130)
const STATION := Vector2(-112, 110)
const MAST := Vector2(-102, 132)
const MAST_VENT := Vector2(-112, 136)
const MAST_DECK_H := 9.0
const NEEDLE := Vector2(-20, 140)
const ANVIL := Vector2(110, 70)
const SPINDLE := Vector2(20, 0)
const ANCHORS := [Vector2(-20, 140), Vector2(110, 70), Vector2(20, 0)]
const ANCHOR_VENTS := [Vector2(-20, 118), Vector2(110, 46), Vector2(20, -22)]
const CORSAIR := Vector2(110, -100)
const DOCK := Vector2(118, -104)
const CLAMPS := [Vector2(128, -92), Vector2(132, -106), Vector2(126, -120)]
const GALLOWS := Vector2(155, 150)
const GALLOWS_VENT := Vector2(155, 128)
const EYE := Vector2(-100, -110)
const EYE_ENTRY := Vector2(-66, -76)
const ARENA_R := 30.0
const PINNACLES := [Vector2(60, 140), Vector2(-150, -10), Vector2(-40, -150)]
const PINNACLE_VENTS := [Vector2(60, 124), Vector2(-150, -30), Vector2(-40, -132)]
const SONDES := [Vector2(-102, 132), Vector2(-24, 143), Vector2(60, 140), Vector2(-150, -10), Vector2(-40, -150)]

## [centre, radius, top height]
const MESAS := [
	[Vector2(-120, 120), 30.0, 20.0],
	[Vector2(-20, 140), 11.0, 34.0],
	[Vector2(110, 70), 15.0, 40.0],
	[Vector2(20, 0), 12.0, 30.0],
	[Vector2(110, -100), 28.0, 22.0],
	[Vector2(155, 150), 13.0, 26.0],
	[Vector2(60, 140), 6.0, 24.0],
	[Vector2(-150, -10), 7.0, 26.0],
	[Vector2(-40, -150), 6.0, 22.0],
]

## Ramps cut into the cliffs: [top end, bottom end, top height, bottom height, width]
const RAMPS := [
	[Vector2(-100, 106), Vector2(-64, 80), 20.0, 0.0, 7.0],
	[Vector2(92, -86), Vector2(60, -58), 22.0, 0.0, 7.0],
]

## Worn tracks across the flats (ground colour only)
const PATHS := [
	[Vector2(-64, 80), Vector2(-40, 100), Vector2(-20, 116)],
	[Vector2(-64, 80), Vector2(-20, 40), Vector2(20, -20)],
	[Vector2(20, -20), Vector2(60, -40), Vector2(60, -58)],
	[Vector2(-20, 40), Vector2(60, 40), Vector2(110, 44)],
	[Vector2(-64, 80), Vector2(-80, 20), Vector2(-70, -40), Vector2(-66, -76)],
	[Vector2(110, 44), Vector2(140, 90), Vector2(155, 126)],
]

static var _noise: FastNoiseLite
static var _detail: FastNoiseLite

static func _init_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 1111
	_noise.frequency = 0.01
	_noise.fractal_octaves = 4
	_detail = FastNoiseLite.new()
	_detail.seed = 1717
	_detail.frequency = 0.07

## The height a mesa's flat top sits at, by mesa centre (exact, no noise).
static func top_at(c: Vector2) -> float:
	for m in MESAS:
		if (m[0] as Vector2).distance_to(c) < 1.0:
			return m[2]
	return FLOOR_H

static func eye_entry_angle() -> float:
	var d := EYE_ENTRY - EYE
	return atan2(d.y, d.x)

static func height_at(x: float, z: float) -> float:
	_init_noise()
	var p := Vector2(x, z)
	var n := _noise.get_noise_2d(x, z)
	var h := FLOOR_H + n * 2.2 + _detail.get_noise_2d(x, z) * 0.3
	# Wind-carved dunes across the open flats
	h += maxf(0.0, sin(x * 0.09 + z * 0.05 + n * 3.0)) * 1.1
	# The mesas: flat tops and sheer cliffs, the edges ragged
	for m in MESAS:
		var c: Vector2 = m[0]
		var r: float = m[1]
		var d := p.distance_to(c) + _detail.get_noise_2d(x * 0.6, z * 0.6) * (1.2 + r * 0.06)
		if d > r + 8.0:
			continue
		var w := 1.0 - smoothstep(r, r + 5.0, d)
		var top: float = m[2] + _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.35
		var stepped := top - (1.0 - w) * (top - h)
		h = maxf(h, stepped)
	# Ramps up the cliffs
	for rp in RAMPS:
		var a: Vector2 = rp[0]
		var b: Vector2 = rp[1]
		var ab := b - a
		var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var dist := p.distance_to(a + ab * t)
		var half: float = rp[4] * 0.5
		if dist < half + 4.0:
			var rh := lerpf(rp[2], rp[3], t)
			var k := 1.0 - smoothstep(half, half + 4.0, dist)
			if rh > h:
				h = lerpf(h, rh, k)
			else:
				h = lerpf(h, rh, k * 0.9)
	# The Eye: a flat crater floor ringed by a wall, open to the north-east
	var ed := p.distance_to(EYE)
	if ed < ARENA_R + 22.0:
		var wall := smoothstep(ARENA_R + 0.5, ARENA_R + 4.0, ed) * (1.0 - smoothstep(ARENA_R + 9.0, ARENA_R + 20.0, ed)) * 14.0
		var ang := absf(wrapf(atan2(p.y - EYE.y, p.x - EYE.x) - eye_entry_angle(), -PI, PI))
		wall *= smoothstep(0.13, 0.24, ang)
		h = lerpf(h, FLOOR_H, 1.0 - smoothstep(ARENA_R, ARENA_R + 4.0, ed)) + wall
	# Cliffs round the edge of the map
	var side := maxf(absf(x), absf(z))
	h += pow(maxf(0.0, side - 168.0) / 32.0, 1.4) * 48.0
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

## Inside a mesa's cliffs (or close to them), on a ramp, or inside the Eye.
static func in_zone(p: Vector2, margin := 0.0) -> bool:
	for m in MESAS:
		if p.distance_to(m[0]) < m[1] + 6.0 + margin:
			return true
	for rp in RAMPS:
		var a: Vector2 = rp[0]
		var b: Vector2 = rp[1]
		var ab := b - a
		var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if p.distance_to(a + ab * t) < rp[4] * 0.5 + 4.0 + margin:
			return true
	return p.distance_to(EYE) < ARENA_R + 20.0 + margin

static func on_flats(p: Vector3) -> bool:
	return p.y < 7.0 and Vector2(p.x, p.z).distance_to(EYE) > ARENA_R + 4.0

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func ground_color(x: float, z: float, h: float, pd: float) -> Color:
	_init_noise()
	var n := _detail.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
	var p := Vector2(x, z)
	var dust := Color(0.6, 0.34, 0.22).lerp(Color(0.68, 0.42, 0.27), n)
	var c := dust.lerp(Color(0.46, 0.25, 0.18), clampf(_noise.get_noise_2d(x * 3.0, z * 3.0) + 0.2, 0.0, 1.0) * 0.5)
	if pd < 3.0:
		c = c.lerp(Color(0.5, 0.34, 0.25), 1.0 - smoothstep(1.4, 3.0, pd))
	if h > 5.0:
		# Strata up the cliffs, pale caprock and storm-grass on the tops
		var band := 0.5 + 0.5 * sin(h * 1.3 + n)
		var strata := Color(0.55, 0.3, 0.22).lerp(Color(0.78, 0.55, 0.38), band)
		c = c.lerp(strata, clampf((h - 5.0) / 4.0, 0.0, 1.0))
		for m in MESAS:
			if p.distance_to(m[0]) < m[1] - 0.5 and h > float(m[2]) - 1.2:
				var top := Color(0.66, 0.56, 0.42).lerp(Color(0.48, 0.52, 0.36), n * 0.8)
				c = c.lerp(top, 0.85)
	var ed := p.distance_to(EYE)
	if ed < ARENA_R + 0.5:
		c = Color(0.24, 0.24, 0.28).lerp(Color(0.3, 0.3, 0.34), n)
		if absf(fmod(ed, 7.5) - 3.75) < 0.25:
			c = c.lerp(Color(0.45, 0.85, 1.0), 0.45)
	return c

# ================================================================== materials
static func m_rock() -> Material:
	return Build.mat(Color(0.5, 0.3, 0.22), 0.9)

static func m_brass() -> Material:
	return Build.mat(Color(0.78, 0.6, 0.3), 0.35, 0.75)

static func m_builder() -> Material:
	return Build.mat(Color(0.32, 0.36, 0.4), 0.4, 0.6)

static func m_syndicate() -> Material:
	return Build.mat(Color(0.55, 0.12, 0.14), 0.55, 0.3)

static func m_canvas() -> Material:
	return Build.mat(Color(0.86, 0.8, 0.66), 0.85)

static func m_steel() -> Material:
	return Build.mat(Color(0.42, 0.44, 0.47), 0.4, 0.75)

# ================================================================== builders
## Stormwatch station: a squat weather hut with a radio mast and a spinning anemometer. Faces +Z.
## Returns {"door": Vector3, "spinner": Node3D}.
static func station(parent: Node3D, pos: Vector3, yaw: float) -> Dictionary:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.global_position = pos
	b.rotation.y = yaw
	Build.box(b, Vector3(12.6, 1.0, 9.6), Structures.m_stone_dark(), Vector3(0, -0.2, 0))
	Build.box(b, Vector3(12, 5.0, 9), Build.mat(Color(0.82, 0.78, 0.7), 0.8, 0.0, 0.0, "corrugated"), Vector3(0, 2.8, 0))
	Cottage.module(b, Vector3(12, 5.0, 9), 0.4, Color(0.9, 0.5, 0.2))
	Build.box(b, Vector3(12.6, 0.5, 9.6), m_steel(), Vector3(0, 5.5, 0))
	Build.box(b, Vector3(12.2, 0.4, 0.3), Build.glow(Color(0.45, 0.85, 1.0), 1.6), Vector3(0, 4.6, 4.52))
	Models.place(b, "town/door_forge", Vector3(0, 0.3, 4.5), 0.0, 1.05, {"paint_accent": Color(0.85, 0.42, 0.14)})
	for sx in [-1, 1]:
		for k in 2:
			Models.place(b, "town/window_forge", Vector3(sx * (2.7 + 1.7 * k), 2.6, 4.5), 0.0, 1.25, {"glow_cool": Color(1.0, 0.82, 0.55)})
	Build.collider_box(b, Vector3(12.6, 6.4, 9.6), Vector3(0, 2.8, 0))
	Models.place(b, "town/roof_forge", Vector3(2.6, 5.7, -1.2), 0.0, 1.15)
	Cottage.board(b, "STORMWATCH", Vector3(0, 6.35, 4.6), Color(0.18, 0.2, 0.24), "metal", Color(0.6, 0.9, 1.0), 12.0)
	# Mast and anemometer on the roof
	Build.cyl(b, 0.18, 8.0, m_steel(), Vector3(-4.0, 9.5, -2.5), Vector3.ZERO, 0.1, 8)
	var spinner := Build.pivot(b, Vector3(-4.0, 13.6, -2.5))
	for k in 3:
		var a := k * TAU / 3.0
		Build.box(spinner, Vector3(1.4, 0.06, 0.06), m_steel(), Vector3(cos(a) * 0.7, 0, sin(a) * 0.7), Vector3(0, -rad_to_deg(a), 0))
		Build.sphere(spinner, 0.22, Build.mat(Color(0.95, 0.5, 0.15), 0.5), Vector3(cos(a) * 1.4, 0, sin(a) * 1.4), Vector3.ONE, 8)
	var beacon := Build.sphere(b, 0.25, Build.glow(Color(1.0, 0.3, 0.25), 3.0), Vector3(-4.0, 14.0, -2.5), Vector3.ONE, 8)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(b, Vector3(0, 4.0, 6.0), Color(1.0, 0.85, 0.6), 1.6, 12.0)
	return {"door": b.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0, 6.2), "spinner": spinner}

## A steel weather mast with a landing deck on top. Returns the deck's top centre.
static func weather_mast(parent: Node3D, pos: Vector3, deck_h: float) -> Vector3:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.global_position = pos
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			Build.box(b, Vector3(0.25, deck_h, 0.25), m_steel(), Vector3(sx * 1.6, deck_h * 0.5, sz * 1.6))
	for k in int(deck_h / 2.0):
		var y := 1.0 + k * 2.0
		for side in 4:
			var r := Build.box(b, Vector3(3.2, 0.1, 0.1), m_steel(), Vector3(0, y, 0), Vector3(0, side * 90.0, 0))
			r.position = Basis(Vector3.UP, side * PI * 0.5) * Vector3(0, y, 1.6)
	Build.box(b, Vector3(5.0, 0.4, 5.0), Build.mat(Color(0.35, 0.36, 0.38), 0.5, 0.6), Vector3(0, deck_h, 0))
	Build.box(b, Vector3(5.1, 0.1, 5.1), Build.mat(Color(0.95, 0.5, 0.15), 0.5), Vector3(0, deck_h + 0.22, 0))
	Build.collider_box(b, Vector3(5.0, 0.5, 5.0), Vector3(0, deck_h, 0))
	Build.collider_box(b, Vector3(3.4, deck_h, 3.4), Vector3(0, deck_h * 0.5, 0))
	Build.cyl(b, 0.1, 4.0, m_steel(), Vector3(2.0, deck_h + 2.2, 2.0), Vector3.ZERO, 0.05, 6)
	Build.box(b, Vector3(1.2, 0.7, 0.05), Build.mat(Color(0.95, 0.5, 0.15), 0.6), Vector3(2.6, deck_h + 3.6, 2.0))
	return b.global_position + Vector3.UP * (deck_h + 0.25)

## A Builder storm anchor: a tall bronze lightning rod in coil rings on a stone plinth.
## Returns {"root", "glows": Array[MeshInstance3D], "top": Vector3}.
static func storm_anchor(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := StaticBody3D.new()
	parent.add_child(root)
	root.global_position = pos
	Build.cyl(root, 3.2, 1.2, Structures.m_stone(), Vector3(0, 0.6, 0), Vector3.ZERO, 2.6, 8)
	Build.cyl(root, 0.7, 15.0, m_brass(), Vector3(0, 8.6, 0), Vector3.ZERO, 0.25, 10)
	var glows: Array[MeshInstance3D] = []
	for k in 4:
		var y := 4.0 + k * 3.0
		Build.torus(root, 1.3 - k * 0.15, 1.55 - k * 0.15, m_builder(), Vector3(0, y, 0))
		var g := Build.torus(root, 1.1 - k * 0.15, 1.3 - k * 0.15, Build.mat(Color(0.2, 0.25, 0.3), 0.5), Vector3(0, y, 0))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glows.append(g)
	var tip := Build.sphere(root, 0.5, Build.mat(Color(0.2, 0.25, 0.3), 0.5), Vector3(0, 16.4, 0), Vector3.ONE, 10)
	glows.append(tip)
	Build.collider_cyl(root, 3.2, 1.2, Vector3(0, 0.6, 0))
	Build.collider_cyl(root, 0.8, 16.0, Vector3(0, 8.0, 0))
	return {"root": root, "glows": glows, "top": pos + Vector3.UP * 16.4}

## The Squall Queen: the Gale Syndicate's flagship airship, a patched gas envelope over a long gondola.
static func airship(parent: Node3D, pos: Vector3, yaw: float, s := 1.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	root.rotation.y = yaw
	root.scale = Vector3.ONE * s
	var env := Build.sphere(root, 7.0, Build.mat(Color(0.7, 0.66, 0.58), 0.85), Vector3(0, 6.0, 0), Vector3(1.0, 0.8, 2.6), 18)
	env.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 5:
		var band := Build.torus(root, 5.55, 5.75, m_syndicate(), Vector3(0, 6.0, -11.0 + k * 5.5), Vector3(90, 0, 0))
		band.scale = Vector3(1.0, 1.0, 0.8)
	for side in [-1, 1]:
		Build.box(root, Vector3(0.3, 5.0, 4.0), m_syndicate(), Vector3(side * 2.5, 7.5, -17.0), Vector3(0, 0, 20 * side))
	Build.box(root, Vector3(0.3, 5.0, 4.0), m_syndicate(), Vector3(0, 10.5, -17.0))
	var gondola := Build.box(root, Vector3(4.0, 2.6, 16.0), Structures.m_wood_dark(), Vector3(0, -1.6, 0))
	gondola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Build.box(root, Vector3(4.2, 0.3, 16.2), m_syndicate(), Vector3(0, -0.2, 0))
	for k in 6:
		var w := Build.box(root, Vector3(4.1, 0.6, 1.0), Build.glow(Color(1.0, 0.7, 0.4), 1.4), Vector3(0, -1.3, -6.0 + k * 2.4))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 4:
		var z := -6.0 + k * 4.0
		for side in [-1, 1]:
			Build.box(root, Vector3(0.08, 5.0, 0.08), Structures.m_dark(), Vector3(side * 1.8, 1.6, z), Vector3(0, 0, -16 * side))
	for side in [-1, 1]:
		var prop := Build.pivot(root, Vector3(side * 3.6, -1.0, -7.5))
		Build.cyl(prop, 0.6, 1.4, m_steel(), Vector3.ZERO, Vector3(90, 0, 0), 0.5, 10)
		Build.box(prop, Vector3(0.3, 3.4, 0.12), Structures.m_dark(), Vector3(0, 0, -0.8))
		prop.name = "Prop%d" % (side + 1)
	Build.label(root, "SQUALL QUEEN", Vector3(0, 13.0, 0), Color(1.0, 0.5, 0.4), 96)
	return root

## A stray weather sonde: a little instrument box under a half-deflated balloon, with a beacon.
static func sonde(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = pos
	var spin := Build.pivot(root, Vector3(0, 0.4, 0))
	spin.name = "Spin"
	Build.box(spin, Vector3(0.6, 0.5, 0.6), Build.mat(Color(0.9, 0.9, 0.92), 0.5), Vector3.ZERO)
	Build.box(spin, Vector3(0.62, 0.12, 0.62), Build.mat(Color(0.95, 0.5, 0.15), 0.5), Vector3(0, 0.1, 0))
	Build.cyl(spin, 0.03, 1.2, m_steel(), Vector3(0, 0.85, 0), Vector3.ZERO, 0.03, 4)
	Build.sphere(spin, 0.55, Build.mat(Color(0.95, 0.95, 0.98), 0.6), Vector3(0, 1.7, 0), Vector3(1, 0.7, 1), 10)
	var beacon := Build.sphere(root, 0.12, Build.glow(Color(0.4, 0.9, 1.0), 4.0), Vector3(0, 1.0, 0.35), Vector3.ONE, 6)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.light(root, Vector3(0, 1.4, 0), Color(0.45, 0.85, 1.0), 1.2, 6.0)
	return root

## The Stormwell: a Builder ring set into the floor of the Eye.
static func stormwell(parent: Node3D, pos: Vector3) -> Array[MeshInstance3D]:
	var glows: Array[MeshInstance3D] = []
	Build.torus(parent, 6.0, 7.2, m_builder(), pos + Vector3.UP * 0.1)
	Build.torus(parent, 3.0, 3.6, m_brass(), pos + Vector3.UP * 0.2)
	for k in 8:
		var a := k * TAU / 8.0
		Build.box(parent, Vector3(0.6, 0.6, 2.6), m_builder(), pos + Vector3(cos(a) * 4.6, 0.3, sin(a) * 4.6), Vector3(0, -rad_to_deg(a) + 90.0, 0))
		var g := Build.box(parent, Vector3(0.3, 0.2, 2.0), Build.mat(Color(0.2, 0.25, 0.3), 0.5), pos + Vector3(cos(a) * 4.6, 0.65, sin(a) * 4.6), Vector3(0, -rad_to_deg(a) + 90.0, 0))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glows.append(g)
	var core := Build.sphere(parent, 1.4, Build.mat(Color(0.2, 0.25, 0.3), 0.5), pos + Vector3.UP * 0.6, Vector3(1, 0.5, 1), 14)
	glows.append(core)
	return glows

## A bolt of lightning. A ring marks where it will land (on the ground, or round a gliding Jax in mid-air);
## after the delay it strikes, hurting anyone inside the ring.
static func lightning(parent: Node3D, at: Vector3, delay: float, dmg: float, radius := 2.6, airborne := false) -> void:
	var mark: MeshInstance3D
	if airborne:
		mark = Build.torus(parent, radius - 0.2, radius, Build.glow(Color(0.7, 0.85, 1.0, 0.8), 3.0), at)
	else:
		mark = Build.cyl(parent, radius, 0.05, Build.glow(Color(0.6, 0.8, 1.0, 0.45), 2.0), at + Vector3.UP * 0.08, Vector3.ZERO, -1.0, 18)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tree := parent.get_tree()
	var grow := mark.create_tween()
	grow.tween_property(mark, "scale", Vector3(0.4, 1.0, 0.4), delay).from(Vector3.ONE)
	tree.create_timer(delay).timeout.connect(func():
		if is_instance_valid(mark):
			mark.queue_free()
		if not is_instance_valid(parent) or not parent.is_inside_tree():
			return
		var bolt := Build.box(parent, Vector3(0.35, 60.0, 0.35), Build.glow(Color(0.85, 0.92, 1.0), 8.0), at + Vector3.UP * 30.0)
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bolt.rotation.y = randf() * TAU
		var fork := Build.box(bolt, Vector3(0.2, 14.0, 0.2), Build.glow(Color(0.85, 0.92, 1.0), 6.0), Vector3(1.6, 6.0, 0), Vector3(0, 0, 18))
		fork.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fade := bolt.create_tween()
		fade.tween_property(bolt, "scale", Vector3(0.1, 1.0, 0.1), 0.25)
		fade.tween_callback(bolt.queue_free)
		FX.flash(at + Vector3.UP * 1.0, Color(0.75, 0.88, 1.0), 6.0, 0.25)
		FX.ring(at + Vector3.UP * 0.1, Color(0.7, 0.85, 1.0), radius * 1.6, 0.3)
		Sfx.play_at("explode", at, -2.0, 1.5)
		var pl := tree.get_first_node_in_group("player") as Player
		if pl and not pl.dead:
			var d := Vector2(pl.global_position.x - at.x, pl.global_position.z - at.z).length()
			if d < radius and absf(pl.global_position.y - at.y) < (3.0 if airborne else 2.6):
				pl.take_damage(dmg, at, "lightning")
				pl.velocity += Vector3.UP * 4.0
				pl.shake(0.5))
