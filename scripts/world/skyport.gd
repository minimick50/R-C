class_name Skyport
extends RefCounted
## Layout and builders for Port Halcyon: a trade city on floating mesas above a sea of cloud.
## height_at() describes every walkable surface, so props, pickups, NPCs and enemies agree
## with the colliders. Anything off a mesa or bridge is open sky.

const VOID := -500.0
const FALL_Y := -12.0
const HALF := 160.0

# name: [centre (x, z), radius, deck height]
const MESAS := {
	"pad": [Vector2(0, 112), 16.0, 20.0],
	"prom": [Vector2(0, 30), 40.0, 22.0],
	"archive": [Vector2(-88, -34), 24.0, 30.0],
	"depot": [Vector2(88, -36), 30.0, 14.0],
	"reactor": [Vector2(88, -104), 20.0, 4.0],
	"arena": [Vector2(-78, 76), 20.0, 20.0],
	"isle_n": [Vector2(48, 100), 6.0, 27.0],
	"isle_w": [Vector2(-52, 132), 6.0, 25.0],
	"isle_e": [Vector2(130, 18), 6.0, 19.0],
	"isle_sw": [Vector2(-132, -80), 6.0, 36.0],
	"isle_far": [Vector2(-118, 40), 6.0, 26.0],
	"wharf": [Vector2(-19, -78), 22.0, 18.0],
	"nets": [Vector2(-66, -132), 13.0, 26.0],
	"lookout": [Vector2(34, -136), 14.0, 30.0],
	"court": [Vector2(-74, 22), 14.0, 23.0],
	"terrace": [Vector2(72, 73.3), 26.0, 23.4],
}

# [from (x, z), to (x, z), width, from height, to height]
const BRIDGES := [
	[Vector2(0, 97), Vector2(0, 69), 6.0, 20.0, 22.0],
	[Vector2(-31.5, 7.1), Vector2(-69.4, -20.5), 6.0, 22.0, 30.0],
	[Vector2(31.2, 6.6), Vector2(64.8, -18.6), 6.0, 22.0, 14.0],
	[Vector2(-33.6, 49.8), Vector2(-61.6, 66.3), 5.0, 22.0, 20.0],
	[Vector2(-6.7, -8.4), Vector2(-15.2, -57.0), 6.0, 22.0, 18.0],
	[Vector2(-38.0, 19.0), Vector2(-61.4, 21.0), 5.0, 22.0, 23.0],
	[Vector2(32.6, 49.6), Vector2(51.0, 60.7), 6.0, 22.0, 23.4],
]

# [pad position (x, z), landing target (x, z)]
const JUMP_PADS := [
	[Vector2(9, 62.5), Vector2(48, 100)],
	[Vector2(46, 97), Vector2(6, 56)],
	[Vector2(-9, 121), Vector2(-52, 132)],
	[Vector2(-50, 129), Vector2(-5, 117)],
	[Vector2(108, -22), Vector2(130, 18)],
	[Vector2(128, 15), Vector2(104, -26)],
	[Vector2(-101, -45), Vector2(-132, -80)],
	[Vector2(-129, -77), Vector2(-99, -44)],
	[Vector2(-88.4, 66.6), Vector2(-118, 40)],
	[Vector2(-115, 43), Vector2(-86, 68)],
	[Vector2(-32, -89.5), Vector2(-62, -127)],
	[Vector2(-57.5, -127), Vector2(-27, -84)],
	[Vector2(-5, -88), Vector2(28, -131)],
	[Vector2(24.5, -130), Vector2(-10, -83)],
]

static func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := VOID
	for id in MESAS:
		var m: Array = MESAS[id]
		if p.distance_to(m[0]) <= m[1]:
			best = max(best, m[2])
	for b in BRIDGES:
		var a: Vector2 = b[0]
		var ab: Vector2 = b[1] - a
		var t: float = clamp((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if p.distance_to(a + ab * t) <= b[2] * 0.5:
			best = max(best, lerp(float(b[3]), float(b[4]), t))
	return best

static func mesa_of(x: float, z: float) -> String:
	var p := Vector2(x, z)
	for id in MESAS:
		var m: Array = MESAS[id]
		if p.distance_to(m[0]) <= m[1]:
			return id
	return ""

static func centre(id: String, lift := 0.0) -> Vector3:
	var m: Array = MESAS[id]
	return Vector3(m[0].x, m[2] + lift, m[0].y)

static func point(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, height_at(x, z) + lift, z)

static func angle_to(from: Vector2, to: Vector2) -> float:
	var d := to - from
	return atan2(d.x, d.y)

## Angle (from the mesa's centre) at which a straight line from `from` to `to` leaves the mesa.
static func exit_angle(id: String, from: Vector2, to: Vector2) -> float:
	var m: Array = MESAS[id]
	var c: Vector2 = m[0]
	var r: float = m[1]
	var d := to - from
	var f := from - c
	var a := d.dot(d)
	var b := 2.0 * f.dot(d)
	var cc := f.dot(f) - r * r
	var disc: float = max(0.0, b * b - 4.0 * a * cc)
	var t := (-b + sqrt(disc)) / (2.0 * a)
	return angle_to(c, from + d * t)

## Directions (as angles) from a mesa's centre to each bridge that touches it.
static func bridge_angles(id: String) -> Array:
	var m: Array = MESAS[id]
	var out := []
	for b in BRIDGES:
		for end in [b[0], b[1]]:
			if end.distance_to(m[0]) < m[1] + 2.0:
				out.append(angle_to(m[0], end))
	return out

# ------------------------------------------------------------------ materials
static func m_deck() -> Material: return Build.mat(Color(0.56, 0.49, 0.44), 0.7, 0.0, 0.0, "masonry")
static func m_deck_dark() -> Material: return Build.mat(Color(0.4, 0.37, 0.38), 0.7, 0.0, 0.0, "slabs")
static func m_rock() -> Material: return Build.mat(Color(0.52, 0.36, 0.31), 0.95, 0.0, 0.0, "cliff")
static func m_white() -> Material: return Build.mat(Color(0.94, 0.93, 0.9), 0.45, 0.1)
static func m_gold() -> Material: return Build.mat(Color(0.9, 0.7, 0.3), 0.3, 0.85)
static func m_glass() -> Material: return Build.mat(Color(0.35, 0.65, 0.9, 0.55), 0.05, 0.3)
static func m_krell() -> Material: return Build.mat(Color(0.95, 0.72, 0.15), 0.5, 0.4)
static func m_steel() -> Material: return Build.mat(Color(0.32, 0.34, 0.38), 0.4, 0.8)
static func m_dark() -> Material: return Build.mat(Color(0.12, 0.13, 0.15), 0.6, 0.3)

# ------------------------------------------------------------------ mesas, bridges, rails
static func mesa(parent: Node3D, id: String, deck: Material, trim_glow: Color) -> void:
	var m: Array = MESAS[id]
	var c: Vector2 = m[0]
	var r: float = m[1]
	var h: float = m[2]
	var sides := 48 if r > 10.0 else 20
	Build.cyl(parent, r, 1.2, deck, Vector3(c.x, h - 0.6, c.y), Vector3.ZERO, -1.0, sides)
	Build.cyl(parent, r + 0.35, 0.5, m_deck_dark(), Vector3(c.x, h - 1.15, c.y), Vector3.ZERO, -1.0, sides)
	var trim := Build.torus(parent, r + 0.25, r + 0.45, Build.glow(trim_glow, 2.0), Vector3(c.x, h - 1.0, c.y))
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SkyIsle.under(parent, Vector3(c.x, h - 1.3, c.y), r, int(c.x * 13.0 + c.y * 7.0), trim_glow)
	var body := StaticBody3D.new()
	body.position = Vector3(c.x, h - 1.0, c.y)
	parent.add_child(body)
	Build.collider_cyl(body, r, 2.0, Vector3.ZERO)

## Planks across a whole deck, with a curb of darker ones round the edge and brass at the join.
static func boardwalk(parent: Node3D, id: String, turn: float) -> void:
	var r: float = MESAS[id][1]
	var f := DeckFloor.lay(r)
	var tones := [Color(0.56, 0.4, 0.27), Color(0.5, 0.35, 0.23), Color(0.6, 0.45, 0.32),
		Color(0.47, 0.35, 0.27)].map(func(k): return Build.mat(k, 0.8, 0.0, 0.0, "planks"))
	f.boards(tones, Vector2(5.2, 0.62), turn, 1.7, 0.5, int(r), 0.028)
	var dark := Build.mat(Color(0.34, 0.24, 0.17), 0.8, 0.0, 0.0, "planks")
	for k in 72:
		f.ring(dark if k % 2 else tones[1], r - 1.45, r - 0.1, k * TAU / 72.0 + 0.002, (k + 1) * TAU / 72.0 - 0.002, DeckFloor.TOP)
	f.ring(m_gold(), r - 1.7, r - 1.5, 0.0, TAU, DeckFloor.TOP + 0.004)
	f.done(parent, centre(id))

## Cut stone in rings from `inner` out to the edge of a deck, under whatever else is laid on it.
static func flags(parent: Node3D, id: String, inner: float, colours: Array, trim: Material) -> void:
	var r: float = MESAS[id][1]
	var f := DeckFloor.lay(r)
	var tones := colours.map(func(k): return Build.mat(k, 0.7, 0.0, 0.0, "stone"))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r * 10.0)
	f.ring(Build.mat((colours[0] as Color).darkened(0.55), 0.9), inner, r - 0.1, 0.0, TAU, 0.004)
	var rows := int(round((r - 1.1 - inner) / 2.3))
	for i in rows:
		var a := lerpf(inner, r - 1.1, float(i) / rows)
		var b := lerpf(inner, r - 1.1, float(i + 1) / rows)
		var n := int(TAU * b / 3.1)
		for k in n:
			var from := (k + 0.5 * (i % 2)) * TAU / n
			var gap := 0.045 / maxf(a, 1.0)
			f.ring(tones[rng.randi() % tones.size()], a + 0.045, b - 0.045, from + gap, from + TAU / n - gap, 0.013 + rng.randf() * 0.004)
	f.ring(trim, r - 1.0, r - 0.78, 0.0, TAU, 0.018)
	for k in 90:
		f.ring(tones[k % 2], r - 0.74, r - 0.1, k * TAU / 90.0 + 0.002, (k + 1) * TAU / 90.0 - 0.002, 0.016)
	f.done(parent, centre(id))

static func bridge(parent: Node3D, b: Array) -> void:
	var a: Vector2 = b[0]
	var e: Vector2 = b[1]
	var w: float = b[2]
	var ha: float = b[3]
	var hb: float = b[4]
	var flat := e - a
	var length := flat.length()
	var pitch := atan2(hb - ha, length)
	var span := sqrt(length * length + (hb - ha) * (hb - ha))
	var mid := Vector3((a.x + e.x) * 0.5, (ha + hb) * 0.5, (a.y + e.y) * 0.5)
	var body := StaticBody3D.new()
	body.position = mid
	body.rotation = Vector3(-pitch, atan2(flat.x, flat.y), 0)
	parent.add_child(body)
	Build.box(body, Vector3(w, 0.5, span + 1.0), m_deck(), Vector3(0, -0.25, 0))
	SkyIsle.bridge(body, w, span, int(a.x * 7.0 + e.y * 3.0))
	Build.collider_box(body, Vector3(w, 0.5, span + 1.0), Vector3(0, -0.25, 0))
	var glow := Build.glow(Color(1.0, 0.75, 0.4), 2.0)
	for side in [-1, 1]:
		Build.box(body, Vector3(0.14, 0.12, span), m_gold(), Vector3(w * 0.5 * side, 1.0, 0))
		Build.box(body, Vector3(0.06, 0.05, span), glow, Vector3(w * 0.5 * side, 0.4, 0))
		Build.collider_box(body, Vector3(0.3, 1.2, span), Vector3(w * 0.5 * side, 0.6, 0))
		var posts := int(span / 4.0)
		for i in posts + 1:
			Build.box(body, Vector3(0.12, 1.0, 0.12), m_white(), Vector3(w * 0.5 * side, 0.5, -span * 0.5 + i * span / max(posts, 1)))

## A railing around a mesa's edge with openings at the given angles.
static func rails(parent: Node3D, id: String, gaps: Array, gap_width := 7.0, height := 1.1) -> void:
	var m: Array = MESAS[id]
	var c: Vector2 = m[0]
	var r: float = m[1] - 0.3
	var h: float = m[2]
	var body := StaticBody3D.new()
	parent.add_child(body)
	var count := int(TAU * r / 3.0)
	var seg := TAU * r / count
	var half_gap := (gap_width * 0.5 + 0.8) / r
	for i in count:
		var a := (i + 0.5) * TAU / count
		var skip := false
		for g in gaps:
			if abs(angle_difference(a, g)) < half_gap:
				skip = true
		if skip:
			continue
		var p := Vector3(c.x + sin(a) * r, h, c.y + cos(a) * r)
		var rot := Vector3(0, rad_to_deg(a), 0)
		Build.box(body, Vector3(seg, 0.12, 0.14), m_gold(), p + Vector3(0, height, 0), rot)
		Build.box(body, Vector3(seg, 0.05, 0.06), Build.glow(Color(1.0, 0.75, 0.4), 2.0), p + Vector3(0, height * 0.45, 0), rot)
		Build.box(body, Vector3(0.12, height, 0.12), m_white(), p + Vector3(0, height * 0.5, 0))
		Build.collider_box(body, Vector3(seg, height + 0.2, 0.3), p + Vector3(0, (height + 0.2) * 0.5, 0), rot)

# ------------------------------------------------------------------ props
static func lamp(parent: Node3D, pos: Vector3, color := Color(1.0, 0.8, 0.5)) -> void:
	Props.lamp(parent, "gold", pos, color, Vector3(0, 3.4, 0), 1.4, 9.0)

static func jump_pad(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	Models.place(n, "props/prop_jump_pad")
	for i in 3:
		var ring := Build.torus(n, 0.9 - i * 0.2, 1.0 - i * 0.2, Build.glow(Color(0.5, 1.0, 1.0), 3.0), Vector3(0, 0.5 + i * 0.5, 0))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.name = "Ring%d" % i
	Build.light(n, Vector3(0, 1.0, 0), Color(0.3, 0.95, 1.0), 1.5, 6.0)
	return n

static func planter(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var body := Build.solid_box(parent, Vector3(2.4, 0.7, 2.4), m_white(), pos + Vector3(0, 0.35, 0))
	Build.box(body, Vector3(2.2, 0.1, 2.2), Build.mat(Color(0.3, 0.22, 0.15)), Vector3(0, 0.36, 0))
	var pink := rng.randf() < 0.5
	if pink:
		Foliage.single(body, "blossom", Vector3(0, 0.35, 0), 0.62, pos.x * 3.0 + pos.z, Color.WHITE, 0.05)
	else:
		Foliage.single(body, "canopy", Vector3(0, 0.35, 0), 0.24, pos.x * 3.0 + pos.z, Color(1.1, 1.15, 0.9), 0.05)
	Build.box(body, Vector3(2.55, 0.12, 2.55), m_gold(), Vector3(0, 0.36, 0)).scale = Vector3(1, 0.6, 1)
	for k in 5:
		var a := k * TAU / 5.0 + 0.4
		var f := Foliage.single(body, "flower", Vector3(cos(a) * 0.85, 0.38, sin(a) * 0.85), 0.42, a, Color.WHITE, 0.2)
		f.mesh = Foliage.plant("flower", [Color(1.0, 0.8, 0.35), Color(1.0, 0.5, 0.65), Color(0.7, 0.8, 1.0)][k % 3])

static func crate(parent: Node3D, pos: Vector3, yaw: float, size := Vector3(2.4, 2.2, 5.0), color := Color(0.95, 0.72, 0.15)) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = deg_to_rad(yaw)
	parent.add_child(body)
	Build.collider_box(body, size, Vector3(0, size.y * 0.5, 0))
	Models.place(body, "props/prop_container", Vector3.ZERO, 0.0, 1.0, {"paint_body": color}).scale = size / Vector3(2.4, 2.2, 5.0)

## A city building whose door faces `facing` (radians, direction of its front).
static func building(parent: Node3D, pos: Vector3, facing: float, size: Vector3, wall: Color, accent: Color, title: String) -> Node3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = facing
	parent.add_child(body)
	var wm := Build.mat(wall, 0.6)
	var am := Build.mat(accent, 0.5, 0.2)
	Build.box(body, size, wm, Vector3(0, size.y * 0.5, 0))
	Build.collider_box(body, size, Vector3(0, size.y * 0.5, 0))
	Build.box(body, Vector3(size.x + 0.6, 0.4, size.z + 0.6), m_gold(), Vector3(0, size.y + 0.2, 0))
	Models.place(body, "post/rotunda", Vector3(0, size.y + 0.35, -size.z * 0.06), 0.0, minf(size.x, size.z) * 0.043,
		{"plaster_cream": Color(0.94, 0.93, 0.9), "tiles_roof": accent.lerp(Color(0.5, 0.55, 0.68), 0.35)})
	# Gilded pilasters and tall arched windows round the other three sides
	var windows := []
	for side in range(1, 4):
		var wide: float = size.x if side == 2 else size.z
		var deep: float = size.z if side == 2 else size.x
		var f := Build.pivot(body, Vector3.ZERO, Vector3(0, side * 90.0, 0))
		var bays := maxi(2, int(round(wide / 3.0)))
		for k in bays + 1:
			Build.box(f, Vector3(0.4, size.y, 0.3), m_white(), Vector3(-wide * 0.5 + k * wide / bays, size.y * 0.5, deep * 0.5 + 0.05))
			if k < bays:
				var h := size.y * 0.5 / 2.05
				windows.append(f.transform * Transform3D(Basis.from_scale(Vector3(minf(h, wide / bays * 0.44), h, 1.1)),
					Vector3(-wide * 0.5 + (k + 0.5) * wide / bays, size.y * 0.27, deep * 0.5)))
	Build.box(body, Vector3(size.x + 0.36, 0.55, size.z + 0.36), m_deck_dark(), Vector3(0, 0.27, 0))
	# Front: door, shop windows, upper windows, awning, sign
	var front := size.z * 0.5
	Build.box(body, Vector3(2.3, 3.0, 0.2), m_gold(), Vector3(0, 1.5, front + 0.02))
	for side in [-1, 1]:
		Build.box(body, Vector3(0.94, 2.7, 0.12), Build.mat(accent.darkened(0.35), 0.45, 0.1, 0.0, "planks"), Vector3(0.49 * side, 1.4, front + 0.15))
		Build.box(body, Vector3(0.56, 1.0, 0.08), Surf.pane(Color(1.0, 0.82, 0.56), 1.0), Vector3(0.49 * side, 1.95, front + 0.20))
		Build.box(body, Vector3(0.06, 0.4, 0.1), m_gold(), Vector3(0.13 * side, 1.2, front + 0.25))
		var wx: float = size.x * 0.3 * side
		var ww := size.x * 0.24
		Build.box(body, Vector3(ww + 0.3, 1.9, 0.14), m_white(), Vector3(wx, 1.95, front + 0.02))
		Build.box(body, Vector3(ww, 1.6, 0.1), Surf.pane(Color(1.0, 0.86, 0.62), 0.75), Vector3(wx, 1.95, front + 0.07))
		for k in [-1, 1]:
			Build.box(body, Vector3(0.07, 1.6, 0.1), m_gold(), Vector3(wx + ww * k / 6.0, 1.95, front + 0.1))
		Build.box(body, Vector3(ww, 0.07, 0.1), m_gold(), Vector3(wx, 2.35, front + 0.1))
		Build.box(body, Vector3(ww + 0.5, 0.16, 0.4), am, Vector3(wx, 0.98, front + 0.15))
		Build.box(body, Vector3(0.5, size.y, 0.36), m_white(), Vector3((size.x * 0.5 - 0.2) * side, size.y * 0.5, front + 0.06))
	Build.box(body, Vector3(size.x + 0.2, 0.22, 0.4), m_gold(), Vector3(0, 3.5, front + 0.1))
	if size.y > 6.6:
		var tall := minf(size.y - 6.1, 2.4)
		var n := maxi(3, int(size.x / 2.6))
		for k in n:
			windows.append(Transform3D(Basis.from_scale(Vector3(minf(tall / 1.95, 1.05), tall / 2.05, 1.0)),
				Vector3((k - (n - 1) * 0.5) * (size.x - 1.6) / n, 5.5, front)))
	Models.many(body, "post/sash", windows, {"plaster_cream": Color(0.94, 0.93, 0.9), "paint_blue": Color(0.82, 0.62, 0.26),
		"paint_red": accent, "glow_warm": Color(1.0, 0.86, 0.62)})
	# A sloping striped awning with a hanging edge
	var strips := int(size.x * 0.9 / 0.9)
	for k in strips:
		var ax := (k - (strips - 1) * 0.5) * 0.9
		var cloth := am if k % 2 == 0 else m_white()
		Build.box(body, Vector3(0.9, 0.08, 2.1), cloth, Vector3(ax, 3.3, front + 1.05), Vector3(17, 0, 0))
		Build.box(body, Vector3(0.9, 0.34, 0.06), cloth, Vector3(ax, 2.86, front + 2.05)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.box(body, Vector3(minf(size.x * 0.72, title.length() * 0.52 + 1.0), 0.95, 0.14), m_dark(), Vector3(0, 4.35, front + 0.16))
	var sign := Build.label(body, title, Vector3(0, 4.35, front + 0.27), accent.lightened(0.45), 120, false)
	sign.outline_size = 16
	Build.light(body, Vector3(0, 3.0, front + 1.8), Color(1.0, 0.8, 0.55), 1.5, 8.0)
	return body

static func market_stall(parent: Node3D, pos: Vector3, facing: float, cloth: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = facing
	parent.add_child(body)
	Build.collider_box(body, Vector3(3.0, 1.0, 1.2), Vector3(0, 0.5, 0))
	Models.place(body, "props/prop_stall", Vector3.ZERO, 0.0, 1.0, {"canvas_main": cloth, "planks_dark": Color(0.62, 0.45, 0.3)})

# ------------------------------------------------------------------ landmarks
static func landing_pad(parent: Node3D) -> void:
	var c := centre("pad")
	StarFloor.arena(parent, c + Vector3(0, 0.005, 0), 13.2, Build.mat(Color(0.86, 0.78, 0.7), 0.7, 0.0, 0.0, "slabs"),
		Build.mat(Color(0.2, 0.24, 0.36), 0.5, 0.1, 0.0, "slabs"), Build.mat(Color(0.98, 0.62, 0.24), 0.45, 0.1), Color(1.0, 0.72, 0.4),
		{"motif": "launch", "inner": 3.4, "bands": 2.6, "salt": 77})
	for i in 8:
		var a := i * TAU / 8.0
		Build.sphere(parent, 0.25, Build.glow(Color(0.4, 0.9, 1.0), 3.0), c + Vector3(sin(a) * 13.5, 0.25, cos(a) * 13.5), Vector3.ONE, 8)
	_booth(parent, c + Vector3(11.5, 0, 6.0), -30.0)
	var orange := Build.mat(Color(0.95, 0.5, 0.15), 0.45, 0.1, 0.0, "paint")
	for k in 2:
		var t := StaticBody3D.new()
		parent.add_child(t)
		t.position = c + Vector3(-12.0, 0, 4.0 - k * 3.2)
		Build.collider_cyl(t, 1.25, 3.9, Vector3(0, 1.95, 0))
		Build.capsule(t, 1.15, 3.5, m_white(), Vector3(0, 2.15, 0))
		for y in [1.1, 3.1]:
			Build.torus(t, 1.1, 1.24, m_gold(), Vector3(0, y, 0))
		Build.cyl(t, 1.17, 0.6, orange, Vector3(0, 2.1, 0), Vector3.ZERO, -1.0, 32)
		for q in 4:
			var a := (q + 0.5) * TAU / 4.0
			Build.box(t, Vector3(0.2, 1.3, 0.2), m_steel(), Vector3(sin(a) * 1.02, 0.6, cos(a) * 1.02), Vector3(0, rad_to_deg(a), 0))
			Build.box(t, Vector3(0.44, 0.09, 0.44), m_steel(), Vector3(sin(a) * 1.04, 0.06, cos(a) * 1.04), Vector3(0, rad_to_deg(a), 0))
		Build.cyl(t, 0.17, 0.12, m_gold(), Vector3(1.17, 2.1, 0), Vector3(0, 0, 90), -1.0, 18)
		Build.cyl(t, 0.13, 0.14, Build.glow(Color(0.7, 1.0, 0.8), 1.2), Vector3(1.18, 2.1, 0), Vector3(0, 0, 90), -1.0, 18)
		Build.cyl(t, 0.2, 0.34, m_gold(), Vector3(0, 4.0, 0), Vector3.ZERO, 0.14, 14)
		Build.torus(t, 0.24, 0.32, orange, Vector3(0, 4.22, 0))
	Build.cyl(parent, 0.1, 3.2, m_gold(), c + Vector3(-12.0, 0.42, 2.4), Vector3(90, 0, 0), -1.0, 12)

## Where somebody sits and talks the ships in: glass on three sides, a gilded roof, a dish that never stops looking.
static func _booth(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation_degrees.y = yaw
	parent.add_child(b)
	Build.collider_box(b, Vector3(4.2, 3.6, 3.2), Vector3(0, 1.8, 0))
	var wall := Build.mat(Color(0.8, 0.74, 0.86), 0.6)
	Build.box(b, Vector3(4.5, 0.36, 3.5), m_deck_dark(), Vector3(0, 0.18, 0))
	Build.box(b, Vector3(4.0, 1.1, 3.0), wall, Vector3(0, 0.85, 0))
	Build.box(b, Vector3(4.0, 2.3, 0.2), wall, Vector3(0, 2.2, -1.4))
	Build.box(b, Vector3(4.2, 0.14, 3.2), m_gold(), Vector3(0, 1.42, 0))
	Build.box(b, Vector3(4.5, 0.3, 3.5), m_gold(), Vector3(0, 3.36, 0))
	Build.box(b, Vector3(4.15, 0.42, 3.15), m_white(), Vector3(0, 3.02, 0))
	for x in [-1.9, 1.9]:
		for z in [-1.4, 1.4]:
			Build.box(b, Vector3(0.3, 3.1, 0.3), m_white(), Vector3(x, 1.6, z))
	Build.box(b, Vector3(3.6, 1.45, 0.06), Surf.pane(Color(1.0, 0.86, 0.62), 0.7), Vector3(0, 2.18, 1.38))
	for side in [-1.0, 1.0]:
		Build.box(b, Vector3(0.06, 1.45, 2.6), Surf.pane(Color(0.7, 0.88, 1.0), 0.6), Vector3(1.88 * side, 2.18, 0))
		Build.box(b, Vector3(0.07, 1.4, 0.1), m_gold(), Vector3(0.62 * side, 2.18, 1.42))
		Build.box(b, Vector3(0.1, 1.4, 0.07), m_gold(), Vector3(1.92 * side, 2.18, 0))
	# A desk of lights under the window, and an awning over it
	Build.box(b, Vector3(3.3, 0.12, 0.6), m_steel(), Vector3(0, 1.36, 1.72), Vector3(18, 0, 0))
	for k in 9:
		Build.box(b, Vector3(0.18, 0.05, 0.14), Build.glow([Color(1.0, 0.6, 0.25), Color(0.4, 0.9, 1.0), Color(0.6, 1.0, 0.6)][k % 3], 2.0),
			Vector3(-1.4 + k * 0.35, 1.43, 1.74 + (0.1 if k % 2 else -0.08)), Vector3(18, 0, 0))
	for k in 7:
		Build.box(b, Vector3(0.6, 0.05, 1.0), Build.mat(Color(0.95, 0.5, 0.2) if k % 2 == 0 else Color(0.96, 0.94, 0.9), 0.85, 0.0, 0.0, "cloth"),
			Vector3(-1.8 + k * 0.6, 3.0, 2.05), Vector3(24, 0, 0))
	Build.box(b, Vector3(1.0, 2.0, 0.08), Build.mat(Color(0.3, 0.36, 0.55), 0.5, 0.1, 0.0, "planks"), Vector3(-0.9, 1.36, -1.53))
	Models.place(b, "dress/sat_dish", Vector3(-1.0, 3.5, -0.5), 200.0, 0.7)
	Build.cyl(b, 0.04, 2.4, m_gold(), Vector3(1.4, 4.6, -0.8), Vector3.ZERO, 0.02, 8)
	var tip := Build.sphere(b, 0.11, Build.glow(Color(1.0, 0.3, 0.2), 3.0), Vector3(1.4, 5.85, -0.8), Vector3.ONE, 10)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Cottage.board(b, "PAD 7", Vector3(0, 4.0, 1.4), Color(0.16, 0.2, 0.34), "metal", Color(1.0, 0.8, 0.45), 3.0)
	Build.light(b, Vector3(0, 2.6, 2.6), Color(1.0, 0.82, 0.55), 1.4, 7.0)

static func promenade(parent: Node3D, rng: RandomNumberGenerator) -> Dictionary:
	var c := centre("prom")
	var out := {}
	# Central orrery: a slowly turning model of the system
	var base := Build.solid_box(parent, Vector3(5.0, 0.8, 5.0), m_white(), c + Vector3(0, 0.4, 0))
	base.rotation.y = PI * 0.25
	Build.cyl(parent, 4.2, 0.4, Build.mat(Color(0.25, 0.55, 0.75), 0.1, 0.3), c + Vector3(0, 0.9, 0), Vector3.ZERO, -1.0, 32)
	var orrery := Node3D.new()
	orrery.position = c + Vector3(0, 5.0, 0)
	parent.add_child(orrery)
	Build.cyl(parent, 0.15, 4.2, m_gold(), c + Vector3(0, 2.9, 0))
	Build.sphere(orrery, 0.9, Build.glow(Color(1.0, 0.75, 0.35), 3.0))
	var planets := [[2.2, 0.3, Color(0.3, 0.75, 0.4)], [3.4, 0.45, Color(0.35, 0.6, 0.95)], [4.6, 0.38, Color(0.75, 0.85, 0.95)],
		[5.8, 0.6, Color(0.9, 0.55, 0.3)]]
	for i in planets.size():
		var pl: Array = planets[i]
		var arm := Node3D.new()
		arm.rotation.y = i * 1.7
		arm.name = "Arm%d" % i
		orrery.add_child(arm)
		var ring := Build.torus(orrery, pl[0] - 0.02, pl[0] + 0.02, m_gold())
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.sphere(arm, pl[1], Build.mat(pl[2], 0.5, 0.1, 0.4), Vector3(pl[0], 0, 0))
	out["orrery"] = orrery
	Build.light(parent, c + Vector3(0, 6.5, 0), Color(1.0, 0.75, 0.4), 3.0, 18.0)
	# The lanes and the worlds they go to, laid out in the paving with the orrery at the middle
	StarFloor.make(parent, c, 24.4, Build.mat(Color(0.84, 0.72, 0.62), 0.7, 0.0, 0.0, "stone"),
		Build.mat(Color(0.13, 0.2, 0.36), 0.45, 0.1, 0.0, "stone"), Build.mat(Color(0.95, 0.7, 0.34), 0.4, 0.3, 0.1), Color(0.6, 0.95, 1.0),
		12)
	# Lamps
	for i in 12:
		var a := i * TAU / 12.0 + 0.13
		lamp(parent, c + Vector3(sin(a) * 18.0, 0, cos(a) * 18.0))
	# Planters and benches
	for i in 8:
		var a := i * TAU / 8.0 + 0.39
		planter(parent, c + Vector3(sin(a) * 9.0, 0, cos(a) * 9.0), rng)
	_market(parent, c)
	return out

## What fills a square in a trading city: pavement tables, a stall or two, somebody's cart, and a telescope that takes coins.
static func _market(parent: Node3D, c: Vector3) -> void:
	var spot := func(deg: float, r: float) -> Vector3: return c + Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg))) * r
	for g in [["props/prop_stall", 21.0, 16.2, 201.0, 1.0, Vector3(3.6, 2.5, 1.7)],
		["props/prop_stall", 150.0, 15.6, 330.0, 1.0, Vector3(3.6, 2.5, 1.7)],
		["props/prop_stall", -36.0, 16.4, 144.0, 1.0, Vector3(3.6, 2.5, 1.7)],
		["dress/cart", 29.0, 18.8, 300.0, 1.0, Vector3(1.6, 1.2, 2.6)], ["fair/balloons", 50.0, 20.6, 0.0, 1.0, Vector3(0.7, 1.6, 0.7)],
		["dress/parcel_heap", 68.0, 21.8, 20.0, 0.7, Vector3(2.2, 1.3, 2.2)],
		["parcel_stack", 73.5, 24.2, 80.0, 0.66, Vector3(1.8, 1.8, 1.2)],
		["dress/telescope", 206.0, 21.6, 20.0, 1.1, Vector3(0.8, 1.4, 0.8)],
		["dress/telescope", 172.0, 21.4, 0.0, 1.1, Vector3(0.8, 1.4, 0.8)], ["dress/pots", 156.0, 18.2, 0.0, 0.9, Vector3(1.4, 1.0, 1.4)],
		["dress/planter", -47.0, 18.6, 50.0, 1.0, Vector3(1.6, 1.0, 1.0)],
		["dress/vending", 104.0, 22.8, 284.0, 1.0, Vector3(1.2, 2.0, 1.0)], ["dress/terminal", -112.0, 21.4, 68.0, 1.0, Vector3(0.9, 1.6, 0.8)], ["props/prop_bench", 92.0, 13.2, 92.0, 1.0, Vector3(1.9, 0.9, 0.8)], ["props/prop_bench", -92.0, 13.2, -92.0, 1.0, Vector3(1.9, 0.9, 0.8)], ["props/prop_bench", 8.0, 21.6, 188.0, 1.0, Vector3(1.9, 0.9, 0.8)]]:
		Structures.stand(parent, g[0], spot.call(g[1], g[2]), g[5], g[4], {}, g[3])
	var cream := Build.mat(Color(0.95, 0.9, 0.8), 0.5)
	var i := 0
	for g in [[-80.0, 18.4], [-71.0, 21.0], [-104.0, 17.6], [186.0, 15.4], [167.0, 13.8], [60.0, 14.6], [112.0, 17.2]]:
		var at: Vector3 = spot.call(g[0], g[1])
		var b := StaticBody3D.new()
		parent.add_child(b)
		b.position = at
		Build.collider_cyl(b, 0.6, 1.0, Vector3(0, 0.5, 0))
		Build.cyl(b, 0.62, 0.07, cream, Vector3(0, 0.82, 0), Vector3.ZERO, -1.0, 24)
		Build.torus(b, 0.58, 0.66, m_gold(), Vector3(0, 0.82, 0))
		Build.cyl(b, 0.05, 2.7, m_gold(), Vector3(0, 1.35, 0), Vector3.ZERO, -1.0, 10)
		Build.cyl(b, 0.34, 0.08, m_gold(), Vector3(0, 0.04, 0), Vector3.ZERO, 0.26, 20)
		var hue: Color = [Color(0.86, 0.32, 0.3), Color(0.2, 0.5, 0.62), Color(0.92, 0.66, 0.26)][i % 3]
		for k in 8:
			# The parasol, in alternate gores
			var gore := Build.prism(b, Vector3(1.3, 0.62, 0.05), Build.mat(hue if k % 2 == 0 else Color(0.95, 0.91, 0.83), 0.85, 0.0, 0.0,
				"cloth"), Vector3.ZERO)
			var a := k * TAU / 8.0
			gore.basis = Basis(Vector3(cos(a), 0, -sin(a)) * 1.0, Vector3(-sin(a) * 1.0, 0.42, -cos(a) * 1.0) * 2.35, Vector3(sin(a), 0.0, cos(a)))
			gore.position = Vector3(sin(a) * 0.74, 2.42, cos(a) * 0.74)
		Build.sphere(b, 0.08, m_gold(), Vector3(0, 2.8, 0), Vector3.ONE, 10)
		for k in 3:
			var a := k * TAU / 3.0 + i
			var st := Vector3(sin(a), 0, cos(a)) * 1.12
			Build.cyl(b, 0.26, 0.09, Build.mat(hue, 0.7, 0.0, 0.0, "leather"), st + Vector3(0, 0.52, 0), Vector3.ZERO, 0.24, 18)
			Build.cyl(b, 0.04, 0.5, m_gold(), st + Vector3(0, 0.25, 0), Vector3.ZERO, -1.0, 8)
			Build.cyl(b, 0.2, 0.05, m_gold(), st + Vector3(0, 0.03, 0), Vector3.ZERO, 0.16, 14)
		for k in 2:
			Build.cyl(b, 0.07, 0.12, cream, Vector3(0.28 * (1 - 2 * k), 0.92, 0.14), Vector3.ZERO, 0.09, 12)
		i += 1

## The Archive: a round hall with a glass dome, a sealed door, and three star projectors inside.
static func archive(parent: Node3D, door_angle: float) -> Dictionary:
	var c := centre("archive")
	var out := {}
	var body := StaticBody3D.new()
	parent.add_child(body)
	var r := 12.0
	var wall_h := 7.0
	var count := 28
	var seg := TAU * r / count
	for i in count:
		var a := (i + 0.5) * TAU / count
		if abs(angle_difference(a, door_angle)) < 0.24:
			continue
		var p := c + Vector3(sin(a) * r, wall_h * 0.5, cos(a) * r)
		var rot := Vector3(0, rad_to_deg(a) + 90.0, 0)
		Build.box(body, Vector3(seg + 0.1, wall_h, 0.9), m_white(), p, rot)
		Build.collider_box(body, Vector3(seg + 0.1, wall_h, 0.9), p, rot)
		if i % 2 == 0:
			Build.box(body, Vector3(0.5, wall_h + 0.4, 1.1), m_gold(), p + Vector3(0, 0.2, 0), rot)
	# Dome and spire
	var dome := Build.sphere(parent, r + 0.6, m_glass(), c + Vector3(0, wall_h, 0), Vector3(1, 0.62, 1), 32)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.torus(parent, r + 0.2, r + 0.9, m_gold(), c + Vector3(0, wall_h, 0))
	Build.cyl(parent, 0.5, 6.0, m_gold(), c + Vector3(0, wall_h + 7.5 + 3.0, 0), Vector3.ZERO, 0.05)
	Build.sphere(parent, 0.5, Build.glow(Color(0.4, 0.9, 1.0), 4.0), c + Vector3(0, wall_h + 7.6, 0))
	# Entrance arch and sealed door
	var dp := c + Vector3(sin(door_angle) * r, 0, cos(door_angle) * r)
	var arch := Node3D.new()
	arch.position = dp
	arch.rotation.y = door_angle
	parent.add_child(arch)
	for side in [-1, 1]:
		Build.box(arch, Vector3(1.0, 8.5, 1.6), m_gold(), Vector3(3.4 * side, 4.25, 0))
	Build.box(arch, Vector3(7.8, 1.2, 1.6), m_gold(), Vector3(0, 8.6, 0))
	Build.label(arch, "THE ARCHIVE", Vector3(0, 8.6, 0.85), Color(0.25, 0.15, 0.05), 90, false)
	var door_body := StaticBody3D.new()
	arch.add_child(door_body)
	var door_mesh := Build.box(door_body, Vector3(5.8, 7.0, 0.4), Build.mat(Color(0.35, 0.55, 0.7), 0.3, 0.6), Vector3(0, 3.5, 0))
	Build.box(door_mesh, Vector3(0.12, 6.8, 0.45), Build.glow(Color(1.0, 0.35, 0.2), 2.5))
	Build.label(door_mesh, "SEALED BY ORDER OF\nKRELL CONSOLIDATED", Vector3(0, 0.6, 0.25), Color(1.0, 0.75, 0.3), 30, false)
	var door_col := Build.collider_box(door_body, Vector3(5.8, 7.0, 0.6), Vector3(0, 3.5, 0))
	out["door_mesh"] = door_mesh
	out["door_col"] = door_col
	out["gate_point"] = dp + Vector3(sin(door_angle), 0, cos(door_angle)) * 4.0 + Vector3(0, 0.5, 0)
	out["inside_point"] = c + Vector3(sin(door_angle), 0, cos(door_angle)) * 6.0 + Vector3(0, 0.5, 0)
	# Interior: data stacks, floor inlay, projectors and a hidden star chart
	Build.cyl(parent, 5.0, 0.06, Build.mat(Color(0.2, 0.25, 0.35), 0.3, 0.5), c + Vector3(0, 0.03, 0), Vector3.ZERO, -1.0, 32)
	var inlay := Build.torus(parent, 7.6, 7.9, Build.glow(Color(0.4, 0.8, 1.0), 1.5), c + Vector3(0, 0.03, 0))
	inlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 14:
		var a := (i + 0.5) * TAU / 14.0
		if abs(angle_difference(a, door_angle)) < 0.5:
			continue
		var stack := Build.solid_box(parent, Vector3(2.4, 4.5, 0.8), Build.mat(Color(0.3, 0.25, 0.22), 0.7),
			c + Vector3(sin(a) * 10.6, 2.25, cos(a) * 10.6), Vector3(0, rad_to_deg(a), 0))
		for k in 4:
			Build.box(stack, Vector3(2.2, 0.05, 0.84), Build.glow(Color(0.4, 0.8, 1.0) if k % 2 == 0 else Color(1.0, 0.75, 0.4), 1.5),
				Vector3(0, -1.6 + k * 1.05, 0))
	var projectors := []
	for i in 3:
		var a := door_angle + PI + (i - 1) * 1.15
		var pp := c + Vector3(sin(a) * 6.0, 0, cos(a) * 6.0)
		var ped := Build.solid_box(parent, Vector3(1.4, 1.1, 1.4), m_gold(), pp + Vector3(0, 0.55, 0))
		ped.rotation.y = a
		var head := Node3D.new()
		head.position = pp + Vector3(0, 1.6, 0)
		parent.add_child(head)
		Build.cyl(head, 0.45, 0.5, m_steel(), Vector3.ZERO, Vector3(90, 0, 0))
		var lens := Build.cyl(head, 0.35, 0.1, Build.glow(Color(0.5, 0.5, 0.55), 1.0), Vector3(0, 0, 0.3), Vector3(90, 0, 0))
		lens.name = "Lens"
		var beam := Build.cyl(head, 0.06, 1.0, Build.glow(Color(0.5, 0.9, 1.0, 0.6), 3.0), Vector3.ZERO, Vector3.ZERO, -1.0, 8)
		beam.top_level = true
		beam.visible = false
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.name = "Beam"
		projectors.append(head)
	out["projectors"] = projectors
	var chart := Node3D.new()
	chart.position = c + Vector3(0, 4.2, 0)
	parent.add_child(chart)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 70:
		var d := Vector3(rng.randfn(), rng.randfn() * 0.6, rng.randfn()).normalized() * rng.randf_range(0.6, 3.0)
		Build.sphere(chart, rng.randf_range(0.03, 0.09), Build.glow(Color(0.6, 0.9, 1.0) if i % 3 else Color(1.0, 0.8, 0.5), 4.0), d, Vector3.ONE, 4)
	var tess := Build.sphere(chart, 0.45, Build.glow(Color(0.75, 0.9, 1.0), 3.0), Vector3(1.6, 0.4, -0.6), Vector3.ONE, 12)
	Build.torus(tess, 0.6, 0.66, Build.glow(Color(1.0, 0.55, 0.2), 4.0))
	Build.label(chart, "TESSALY", Vector3(1.6, 1.2, -0.6), Color(1.0, 0.8, 0.5), 40)
	chart.visible = false
	out["chart"] = chart
	Build.light(parent, c + Vector3(0, 5.0, 0), Color(0.6, 0.85, 1.0), 2.0, 16.0)
	Build.light(parent, c + Vector3(0, 2.0, 0), Color(1.0, 0.8, 0.55), 1.2, 12.0)
	return out

## The Krell depot: containers, warehouses, a barrier on the bridge and a lift down to the reactor.
static func depot(parent: Node3D, bridge_angle: float) -> Dictionary:
	var c := centre("depot")
	var out := {}
	# Barrier across the bridge entrance
	var bp := c + Vector3(sin(bridge_angle), 0, cos(bridge_angle)) * 27.5
	var barrier := StaticBody3D.new()
	barrier.position = bp
	barrier.rotation.y = bridge_angle
	parent.add_child(barrier)
	for side in [-1, 1]:
		Build.box(barrier, Vector3(0.8, 4.0, 0.8), m_krell(), Vector3(3.8 * side, 2.0, 0))
		Build.sphere(barrier, 0.3, Build.glow(Color(1.0, 0.4, 0.15), 3.0), Vector3(3.8 * side, 4.2, 0))
	var wall := Build.box(barrier, Vector3(7.0, 3.8, 0.1), Ward.paint(Color(1.0, 0.45, 0.15), 0.6), Vector3(0, 1.9, 0))
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wall_col := Build.collider_box(barrier, Vector3(7.0, 4.0, 0.6), Vector3(0, 2.0, 0))
	out["barrier_mesh"] = wall
	out["barrier_col"] = wall_col
	out["gate_point"] = bp + Vector3(0, 0.5, 0) - Vector3(sin(bridge_angle), 0, cos(bridge_angle)) * 4.0
	# Krell plant: a refinery hall, tanks, a chimney, the control tower and a dock crane
	var krell := func(id: String, at: Vector3, yaw: float, size: float, block: Vector3) -> StaticBody3D:
		var b := StaticBody3D.new()
		b.position = c + at
		b.rotation_degrees.y = yaw
		parent.add_child(b)
		Models.place(b, id, Vector3.ZERO, 0.0, size)
		if block != Vector3.ZERO:
			Build.collider_box(b, block, Vector3(0, block.y * 0.5, 0))
		return b
	var hall: StaticBody3D = krell.call("krell/hall", Vector3(17, 0, -16), -135.0, 0.62, Vector3(14.4, 8.0, 8.2))
	Build.label(hall, "KRELL DEPOT 4", Vector3(0, 6.4, 5.0), Color(1.0, 0.78, 0.3), 72, false)
	krell.call("krell/tank", Vector3(-21.5, 0, -2.5), 60.0, 0.78, Vector3(5.0, 6.0, 5.0))
	krell.call("krell/tank", Vector3(-16.5, 0, -8.0), 20.0, 0.6, Vector3(3.9, 4.8, 3.9))
	krell.call("krell/tower", Vector3(25.0, 0, 0.5), -90.0, 0.62, Vector3(5.2, 11.0, 5.2))
	krell.call("krell/stack", Vector3(9.5, 0, -25.0), 0.0, 0.62, Vector3(3.0, 13.0, 3.0))
	var crane: StaticBody3D = krell.call("krell/gantry", Vector3(-12, 0, 14), 180.0, 1.0, Vector3(3.8, 13.0, 3.8))
	var load := crane.find_child("load", true, false) as Node3D
	Models.place(load, "props/prop_container", Vector3(0, -7.9, 0), 90.0, 1.0, {"paint_body": Color(0.3, 0.45, 0.6)})
	out["crane_load"] = load
	# Steel plates underfoot, a striped edge, and the way from the bridge to the lift
	var floor_ := DeckFloor.lay(29.6)
	floor_.boards([Build.mat(Color(0.43, 0.44, 0.49), 0.6, 0.45, 0.0, "plates"), Build.mat(Color(0.37, 0.38, 0.44), 0.6, 0.45, 0.0, "plates"),
		Build.mat(Color(0.5, 0.48, 0.47), 0.65, 0.35, 0.0, "plates")], Vector2(4.4, 3.0), 0.35, 1.5, 0.0, 9, 0.05)
	floor_.edge(m_krell(), m_dark(), 1.3, 44)
	var way_in := Vector2(sin(bridge_angle), cos(bridge_angle))
	floor_.way(m_krell(), [way_in * 26.0, way_in * 9.0, Vector2(-2.5, -9.0), Vector2(0, -22.5)])
	# Containers as cover, some of them two high
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var spots := [Vector3(-6, 0, 10), Vector3(6, 0, 4), Vector3(-10, 0, -2), Vector3(2, 0, -8), Vector3(12, 0, 12), Vector3(-2, 0, 18), Vector3(16, 0, 0)]
	for i in spots.size():
		var col: Color = [Color(0.95, 0.72, 0.15), Color(0.3, 0.45, 0.6), Color(0.7, 0.3, 0.2)][i % 3]
		var turn := rng.randf_range(0, 180)
		crate(parent, c + spots[i], turn, Vector3(2.4, 2.2 if i % 2 else 1.4, 4.0), col)
		floor_.bay(m_krell(), Vector2(spots[i].x, spots[i].z), Vector2(3.6, 5.4), -deg_to_rad(turn))
		var number := Build.label(parent, "%02d" % (i + 1), c + spots[i] + Vector3(0, 0.045, 3.55).rotated(Vector3.UP, deg_to_rad(turn)),
			Color(0.95, 0.72, 0.2), 190, false)
		number.rotation = Vector3(-PI * 0.5, deg_to_rad(turn), 0)
		number.outline_size = 0
	for k in [[Vector3(-5, 0, -25.0), 82.0, 0], [Vector3(-5, 2.2, -25.0), 78.0, 1], [Vector3(-10.5, 0, -23.0), 60.0, 2],
			[Vector3(3, 0, 25.6), 95.0, 1], [Vector3(3.2, 2.2, 25.6), 92.0, 2], [Vector3(8.6, 0, 24.0), 110.0, 0]]:
		crate(parent, c + k[0], k[1], Vector3(2.4, 2.2, 5.0), [Color(0.95, 0.72, 0.15), Color(0.3, 0.45, 0.6), Color(0.7, 0.3, 0.2)][k[2]])
	for k in [["dress/hover_truck", Vector3(-17, 0, 10.5), 120.0, 1.15, Vector3(2.3, 1.8, 3.0)],
		["dress/cable_reel", Vector3(-19.5, 0, 5.0), 40.0, 1.1, Vector3(1.4, 1.4, 1.4)],
		["dress/pipe_stack", Vector3(14.5, 0, 20.0), 35.0, 1.1, Vector3(2.8, 1.5, 3.8)],
		["dress/generator", Vector3(23.0, 0, -7.5), -60.0, 1.2, Vector3(2.0, 1.4, 1.2)],
		["dress/terminal", Vector3(-19.0, 0, 13.6), 130.0, 1.1, Vector3(0.8, 1.4, 0.8)],
		["props/prop_barrel", Vector3(9.0, 0, -10.5), 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", Vector3(10.1, 0, -9.9), 50.0, 1.0, Vector3(0.9, 1.2, 0.9)]]:
		krell.call(k[0], k[1], k[2], k[3], k[4])
	# A dropship hangs at its moorings off the east side
	out["dropship"] = Models.place(parent, "krell/dropship", c + Vector3(38, 1.6, 16), -65.0, 0.95)
	Build.box(parent, Vector3(1.6, 0.14, 7.0), m_steel(), c + Vector3(30.6, 0.0, 13.0), Vector3(0, 66, 0))
	# Floodlights
	for a in [0.5, 2.4, 4.1, 5.5]:
		var lp := c + Vector3(sin(a) * 24.0, 0, cos(a) * 24.0)
		Models.place(parent, "props/prop_floodlight", lp, rad_to_deg(a) + 180.0, 1.2)
		Build.light(parent, lp + Vector3(0, 5.8, 0), Color(1.0, 0.85, 0.6), 2.0, 14.0)
	# Bay lines painted on the deck
	for k in 5:
		Build.box(parent, Vector3(0.16, 0.03, 6.0), m_krell(), c + Vector3(-14.0 + k * 3.4, 0.02, 21.5 - absf(k - 2.0) * 0.6), Vector3(0, 8, 0))
	# Generator spots and the lift
	out["generators"] = [c + Vector3(-14, 0, 4), c + Vector3(4, 0, -18), c + Vector3(20, 0, 8)]
	var lift_pos := c + Vector3(0, 0, -26)
	Build.cyl(parent, 2.4, 0.3, m_steel(), lift_pos + Vector3(0, 0.15, 0), Vector3.ZERO, -1.0, 24)
	var lift_ring := Build.torus(parent, 2.2, 2.5, Build.glow(Color(1.0, 0.6, 0.2), 2.5), lift_pos + Vector3(0, 0.32, 0))
	lift_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Models.place(parent, "krell/lift_frame", lift_pos, 0.0, 1.0)
	Build.label(parent, "REACTOR LIFT", lift_pos + Vector3(0, 8.0, 0), Color(1.0, 0.75, 0.3), 46)
	out["lift"] = lift_pos
	out["lift_ring"] = lift_ring
	floor_.done(parent, c)
	# Krell logo banners
	var sign := Build.solid_box(parent, Vector3(6.0, 2.2, 0.15), m_krell(), c + Vector3(-4, 3.2, 24), Vector3(0, 20, 0))
	Build.label(sign, "KRELL CONSOLIDATED\nWE SECURE YOUR FUTURE", Vector3(0, 0, 0.09), Color(0.1, 0.1, 0.1), 32, false)
	return out

static func reactor(parent: Node3D) -> Dictionary:
	var c := centre("reactor")
	var out := {}
	# Hazard ring and grating
	var steel := [Color(0.34, 0.35, 0.4), Color(0.28, 0.29, 0.34), Color(0.38, 0.36, 0.38)].map(func(k): return Build.mat(k, 0.5, 0.6, 0.0, "plates"))
	var floor_ := DeckFloor.lay(17.7)
	floor_.ring(Build.mat(Color(0.1, 0.09, 0.1), 0.8), 0.0, 17.7, 0.0, TAU, 0.008)
	for ring in 5:
		var n := 6 + ring * 6
		for k in n:
			var a := (k + 0.5 * (ring % 2)) * TAU / n
			var gap := 0.05 / (ring * 3.4 + 2.0)
			floor_.ring(steel[(k * 7 + ring * 3) % 3], ring * 3.4 + 0.55, ring * 3.4 + 3.9, a + gap, a + TAU / n - gap, 0.026)
	# Slots where the heat of the core shows from below
	for k in 12:
		var a := (k + 0.5) * TAU / 12.0
		floor_.ring(Build.glow(Color(1.0, 0.42, 0.12), 1.3), 7.45, 10.4, a - 0.014, a + 0.014, 0.034)
	floor_.done(parent, c)
	for i in 24:
		var a := i * TAU / 24.0
		Build.box(parent, Vector3(2.0, 0.06, 0.7), m_krell() if i % 2 == 0 else m_dark(), c + Vector3(sin(a) * 18.5, 0.04, cos(a) * 18.5),
			Vector3(0, rad_to_deg(a) + 90.0, 0))
	# Reactor core on the south edge
	var core_p := c + Vector3(0, 0, -16.2)
	var core := StaticBody3D.new()
	core.position = core_p
	parent.add_child(core)
	var heart := Models.place(core, "krell/reactor_core", Vector3.ZERO, 0.0, 1.0, {"glow_warm": Color(1.0, 0.45, 0.12), "glow_warm:energy": 3.4})
	Build.collider_cyl(core, 3.0, 13.0, Vector3(0, 6.5, 0))
	Build.light(core, Vector3(0, 7.0, 4.0), Color(1.0, 0.55, 0.2), 4.5, 28.0)
	Build.light(core, Vector3(0, 11.0, -3.0), Color(1.0, 0.55, 0.2), 2.0, 16.0)
	out["rings"] = [heart.find_child("ring_a", true, false), heart.find_child("ring_b", true, false)]
	out["plasma"] = heart.find_child("plasma", true, false)
	out["core_top"] = core_p + Vector3(0, 11.6, 0)
	# Four great claws hold the deck from outside, and lines of light run to them across the floor
	var tips := []
	var line := Build.glow(Color(1.0, 0.52, 0.18), 2.0)
	for a_deg in [58.0, 112.0, 248.0, 302.0]:
		var a := deg_to_rad(a_deg)
		var out_ := Vector3(sin(a), 0, cos(a))
		Models.place(parent, "krell/claw", c + out_ * 22.4, a_deg + 180.0, 1.0, {"glow_warm": Color(1.0, 0.5, 0.16), "glow_warm:energy": 2.6})
		tips.append(c + out_ * 16.4 + Vector3.UP * 19.0)
		var from := core_p + Vector3(0, 0.1, 0)
		var to := c + out_ * 18.6 + Vector3(0, 0.1, 0)
		var d := to - from
		var near := from + d.normalized() * 3.4
		for e in [-0.16, 0.16]:
			var strip := Build.box(parent, Vector3(0.07, 0.03, near.distance_to(to)), line,
				(near + to) * 0.5 + d.normalized().cross(Vector3.UP) * float(e), Vector3(0, rad_to_deg(atan2(d.x, d.z)), 0))
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out["claw_tips"] = tips
	# Coolant tanks either side of the core, and the pipes that feed it
	for side in [-1.0, 1.0]:
		var tb := StaticBody3D.new()
		tb.position = c + Vector3(9.2 * side, 0, -14.6)
		parent.add_child(tb)
		Models.place(tb, "krell/tank", Vector3.ZERO, 90.0 * side, 0.52)
		Build.collider_box(tb, Vector3(3.3, 4.2, 3.3), Vector3(0, 2.1, 0))
		var run := [c + Vector3(7.6 * side, 0.8, -15.2), c + Vector3(5.2 * side, 0.8, -15.9), c + Vector3(2.9 * side, 1.1, -16.2)]
		for k in 2:
			var p0: Vector3 = run[k]
			var p1: Vector3 = run[k + 1]
			var pipe := Build.cyl(parent, 0.34, p0.distance_to(p1) + 0.2, m_steel(), (p0 + p1) * 0.5)
			pipe.global_transform.basis = Basis(Quaternion(Vector3.UP, (p1 - p0).normalized()))
			var flange := Build.cyl(parent, 0.5, 0.2, m_krell(), p1)
			flange.global_transform.basis = pipe.global_transform.basis
		Models.place(parent, "dress/terminal", c + Vector3(5.2 * side, 0, 16.4), 180.0 - 20.0 * side, 1.1)
		Models.place(parent, "dress/cable_reel", c + Vector3(14.6 * side, 0, 9.4), -60.0 * side, 1.1)
	Models.place(parent, "krell/lift_frame", c + Vector3(0, 0, 16.0), 180.0, 1.0)
	var lift_pos := c + Vector3(0, 0, 16.0)
	Build.cyl(parent, 2.4, 0.3, m_steel(), lift_pos + Vector3(0, 0.15, 0), Vector3.ZERO, -1.0, 24)
	var ring := Build.torus(parent, 2.2, 2.5, Build.glow(Color(1.0, 0.6, 0.2), 2.5), lift_pos + Vector3(0, 0.32, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out["lift"] = lift_pos
	out["arena"] = c + Vector3(0, 0, 1.0)
	return out

static func arena(parent: Node3D, bridge_angle: float) -> Dictionary:
	var c := centre("arena")
	var out := {}
	# The fighting floor: dark tiles in rings, and a star that has had a lot of people thrown at it
	var f := DeckFloor.lay(14.0)
	var tiles := [Color(0.3, 0.2, 0.36), Color(0.25, 0.16, 0.31), Color(0.35, 0.23, 0.4)].map(func(k): return Build.mat(k, 0.45, 0.25, 0.0, "slabs"))
	f.ring(Build.mat(Color(0.1, 0.06, 0.12), 0.8), 0.0, 14.0, 0.0, TAU, 0.02)
	for i in 6:
		var n := 8 + i * 8
		for k in n:
			var gap := 0.05 / (i * 2.25 + 1.6)
			f.ring(tiles[(k * 5 + i * 3) % 3], i * 2.25 + 0.4, i * 2.25 + 2.58, k * TAU / n + gap, (k + 1) * TAU / n - gap, 0.045)
	for k in 8:
		var a := k * TAU / 8.0
		var far := 5.6 if k % 2 == 0 else 3.7
		for s in [-1.0, 1.0]:
			f.shape(Build.mat(Color(0.95, 0.72, 0.36) if s > 0.0 else Color(0.86, 0.3, 0.55), 0.4, 0.4), PackedVector2Array([Vector2.ZERO,
				Vector2(sin(a), cos(a)) * far, Vector2(sin(a + s * TAU / 16.0), cos(a + s * TAU / 16.0)) * 1.7]), 0.058)
	f.done(parent, c)
	var ring := Build.torus(parent, 13.8, 14.3, Build.glow(Color(1.0, 0.3, 0.6), 3.0), c + Vector3(0, 0.07, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out["ring"] = ring
	# Stands on the far side from the bridge
	var body := StaticBody3D.new()
	parent.add_child(body)
	for i in 9:
		var a := bridge_angle + PI + (i - 4) * 0.22
		for step in 3:
			var rr := 16.0 + step * 1.3
			var p := c + Vector3(sin(a) * rr, 0.4 + step * 0.8, cos(a) * rr)
			var rot := Vector3(0, rad_to_deg(a), 0)
			var high := 0.8 + step * 0.8
			p.y = c.y + high * 0.5
			var wide := rr * 0.22 + 0.12
			Build.box(body, Vector3(wide, high, 1.34), Build.mat(Color(0.45, 0.3, 0.5), 0.7), p, rot)
			Build.collider_box(body, Vector3(wide, high, 1.34), p, rot)
			Build.box(body, Vector3(wide, 0.1, 0.16), Build.mat(Color(0.86, 0.62, 0.34), 0.4, 0.6),
				p + Vector3(-sin(a) * 0.66, high * 0.5, -cos(a) * 0.66), rot)
	# Floodlight towers
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		var tp := c + Vector3(sin(a) * 18.5, 0, cos(a) * 18.5)
		Build.cyl(parent, 0.25, 9.0, m_steel(), tp + Vector3(0, 4.5, 0))
		Build.box(parent, Vector3(1.8, 0.8, 0.6), Build.glow(Color(1.0, 0.85, 0.95), 2.5), tp + Vector3(0, 9.2, 0))
		Build.light(parent, tp + Vector3(0, 8.5, 0), Color(1.0, 0.7, 0.9), 2.0, 22.0)
	var bp := c + Vector3(sin(bridge_angle), 0, cos(bridge_angle)) * 18.0
	var banner := Node3D.new()
	banner.position = bp
	banner.rotation.y = bridge_angle + PI
	parent.add_child(banner)
	for side in [-1, 1]:
		Build.cyl(banner, 0.2, 6.0, m_gold(), Vector3(3.2 * side, 3.0, 0))
	Build.box(banner, Vector3(6.6, 1.4, 0.15), Build.mat(Color(0.5, 0.15, 0.35), 0.6), Vector3(0, 5.4, 0))
	var title := Build.label(banner, "THE HALCYON GAUNTLET", Vector3(0, 5.4, -0.1), Color(1.0, 0.85, 0.95), 52, false)
	title.rotation.y = PI
	out["centre"] = c
	return out
