class_name Homes
extends RefCounted
## The houses of the new quarters. Most are what that world's people have always built, some of them now with a flat on top; `town` is
## a tall townhouse with its gable to the street. Each comes back as [the house, where to stand to knock], both in the quarter's own space.

static func build(q: Quarter, kind: String, at: Vector3, face: float, size: Vector3, o: Dictionary) -> Array:
	match kind:
		"town": return town(q, at, face, size, o)
		"adobe", "module", "cabin", "shed": return local(q, kind, at, face, size, o)
		"above": return [null, q.get_meta("above", at)]
		"burrow": return burrow(q, at, face, size.x, o)
		"dome": return dome(q, at, face, size.x, o)
		"tent": return tent(q, at, face, size.x, o)
		"wagon": return wagon(q, at, face, o)
		"caravan": return caravan(q, at, face, o)
		"hut": return hut(q, at, face, size, o)
		"tower": return tower(q, at, face, size, o)
	push_error("No such house: " + kind)
	return [null, at]

static func _step(at: Vector3, face: float, x: float, z: float) -> Vector3:
	return at + Basis(Vector3.UP, deg_to_rad(face)) * Vector3(x, 0, z)

static func _hush(m: MeshInstance3D) -> MeshInstance3D:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 70.0
	return m

# ------------------------------------------------------------------ the townhouse
## o: floors (2), wall and wall_kind (the ground floor), upper and upper_kind, roof and roof_kind, door (colour), shop (words over the
## window), awning (colour), flowers, side (which side the door is on).
static func town(q: Node3D, at: Vector3, face: float, size: Vector3, o: Dictionary) -> Array:
	var b := StaticBody3D.new()
	b.add_to_group("house")
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = face
	var floors: int = o.get("floors", 2)
	var w := size.x
	var d := size.z
	var g := 3.15
	var u := 2.75
	var roof: Color = o.get("roof", Color(0.6, 0.3, 0.2))
	var kind: String = o.get("roof_kind", "tiles")
	var wood: Material = Build.mat(o.get("wood", Color(0.34, 0.22, 0.13)), 0.85, 0.0, 0.0, "planks_dark")
	var stone := Structures.m_stone()
	var door: Color = o.get("door", roof.lerp(Color(0.15, 0.3, 0.35), 0.5))
	var side: float = o.get("side", -1.0)
	var seed_ := absi(hash(at)) % 997
	var flowers: bool = o.get("flowers", true)
	Build.box(b, Vector3(w + 0.4, 1.0, d + 0.4), Structures.m_stone_dark(), Vector3(0, -0.2, 0))
	Build.box(b, Vector3(w, g, d), Build.mat(o.get("wall", Color(0.62, 0.44, 0.36)), 0.88, 0.0, 0.0, o.get("wall_kind", "bricks")),
		Vector3(0, 0.3 + g * 0.5, 0))
	var uw := w + 0.55
	var ud := d + 0.9
	var up := (floors - 1) * u
	var low := 0.3 + g
	var high := low + up
	Build.box(b, Vector3(uw, up, ud), Build.mat(o.get("upper", Color(0.88, 0.82, 0.68)), 0.88, 0.0, 0.0, o.get("upper_kind", "plaster")),
		Vector3(0, low + up * 0.5, 0))
	Build.collider_box(b, Vector3(w + 0.4, high + 0.6, d + 0.4), Vector3(0, high * 0.5 - 0.3, 0))
	# The floor above stands out over the street on the ends of its own beams
	var n := int(w / 0.75)
	for k in n + 1:
		_hush(Build.box(b, Vector3(0.17, 0.2, 0.62), wood, Vector3(-w * 0.5 + k * w / n, low - 0.1, ud * 0.5 - 0.22)))
	for s in 4:
		var wide := uw if s % 2 == 0 else ud
		var deep := ud if s % 2 == 0 else uw
		var f := Build.pivot(b, Vector3.ZERO, Vector3(0, s * 90.0, 0))
		var z := deep * 0.5 + 0.03
		Build.box(f, Vector3(wide + 0.16, 0.3, 0.16), wood, Vector3(0, low + 0.12, z))
		Build.box(f, Vector3(0.3, up, 0.3), wood, Vector3(-wide * 0.5, low + up * 0.5, deep * 0.5))
		for i in floors - 1:
			var y := low + (i + 0.5) * u
			if i > 0:
				Build.box(f, Vector3(wide, 0.2, 0.14), wood, Vector3(0, low + i * u, z))
			var bays := maxi(2, int(round(wide / 2.5)))
			var bw := wide / bays
			for k in bays:
				var x := -wide * 0.5 + (k + 0.5) * bw
				if k > 0:
					_hush(Build.box(f, Vector3(0.17, u, 0.12), wood, Vector3(x - bw * 0.5, y, z)))
				if s == 0 or (k + seed_ + s + i) % 2 == 0:
					Cottage._window(f, Vector3(x, y + 0.12, z), minf(bw * 0.4, 0.95), wood, door, flowers and s == 0, seed_ + k + i * 3)
				else:
					var run := Vector2(bw - 0.2, u - 0.5)
					_hush(Build.box(f, Vector3(0.15, run.length(), 0.1), wood, Vector3(x, y, z - 0.01),
						Vector3(0, 0, rad_to_deg(atan2(run.x, run.y)) * (1.0 if (k + i) % 2 == 0 else -1.0))))
	Build.box(b, Vector3(uw + 0.2, 0.24, ud + 0.2), wood, Vector3(0, high - 0.04, 0))
	Cottage._roof(b, Vector3(uw, 0, ud), high, roof, false, kind, 0.52)
	_front(b, w, d, low, wood, stone, door, side, roof, o)
	var cx := -side * uw * 0.26
	Build.box(b, Vector3(0.9, 4.4, 0.9), Build.mat(Color(0.6, 0.42, 0.34), 0.9, 0.0, 0.0, "bricks"), Vector3(cx, high + 1.9, -ud * 0.24))
	Build.box(b, Vector3(1.15, 0.24, 1.15), stone, Vector3(cx, high + 4.1, -ud * 0.24))
	for k in 2:
		_hush(Build.cyl(b, 0.18, 0.55, Build.mat(Color(0.72, 0.38, 0.26), 0.85), Vector3(cx - 0.2 + k * 0.4, high + 4.45, -ud * 0.24), Vector3.ZERO, 0.14, 12))
	if seed_ % 2 == 0:
		Cottage._smoke(b, Vector3(cx - 0.2, high + 4.8, -ud * 0.24))
	return [b, _step(at, face, side * w * 0.27, d * 0.5 + 1.35)]

static func _front(b: Node3D, w: float, d: float, low: float, wood: Material, stone: Material, door: Color, side: float, roof: Color, o: Dictionary) -> void:
	var z := d * 0.5
	var dx := side * w * 0.27
	Build.box(b, Vector3(1.72, 2.62, 0.18), wood, Vector3(dx, 1.6, z + 0.03))
	Build.box(b, Vector3(1.3, 2.1, 0.14), Build.mat(door, 0.45, 0.05, 0.0, "planks"), Vector3(dx, 1.38, z + 0.1))
	_hush(Build.box(b, Vector3(1.3, 0.34, 0.1), Surf.pane(Color(1.0, 0.82, 0.54), 1.2), Vector3(dx, 2.64, z + 0.1)))
	for y in [0.85, 1.9]:
		_hush(Build.box(b, Vector3(1.14, 0.08, 0.05), Structures.m_metal(), Vector3(dx, y, z + 0.18)))
	var brass := Build.mat(Color(0.84, 0.62, 0.28), 0.3, 0.9)
	_hush(Build.sphere(b, 0.07, brass, Vector3(dx - side * 0.46, 1.32, z + 0.21), Vector3.ONE, 10))
	_hush(Build.box(b, Vector3(0.42, 0.1, 0.04), brass, Vector3(dx, 1.5, z + 0.18)))
	_hush(Build.torus(b, 0.09, 0.12, brass, Vector3(dx, 1.95, z + 0.2), Vector3(90, 0, 0)))
	Build.box(b, Vector3(1.9, 0.2, 0.9), stone, Vector3(dx, 0.215, z + 0.45))
	_hush(Build.box(b, Vector3(1.0, 0.05, 0.6), Build.mat(door.darkened(0.4), 0.95, 0.0, 0.0, "canvas"), Vector3(dx, 0.332, z + 0.42)))
	_hush(Build.box(b, Vector3(0.07, 0.07, 0.5), Structures.m_metal(), Vector3(dx + side * 1.12, 2.5, z + 0.25)))
	_hush(Build.sphere(b, 0.16, Build.glow(Color(1.0, 0.78, 0.45), 2.4), Vector3(dx + side * 1.12, 2.24, z + 0.45), Vector3(1, 1.25, 1), 12))
	# A bow window, or a shop's
	var wx := -side * w * 0.2
	var ww := w * 0.46
	var paint := Build.mat(door, 0.5, 0.05, 0.0, "planks")
	var glass := Surf.pane(Color(1.0, 0.86, 0.62), 1.0)
	Build.box(b, Vector3(ww + 0.2, 0.85, 0.62), paint, Vector3(wx, 0.72, z + 0.28))
	Build.box(b, Vector3(ww + 0.44, 0.12, 0.84), wood, Vector3(wx, 1.2, z + 0.3))
	Build.box(b, Vector3(ww, 1.35, 0.1), glass, Vector3(wx, 1.92, z + 0.5))
	for s in [-1.0, 1.0]:
		Build.box(b, Vector3(0.1, 1.35, 0.5), glass, Vector3(wx + s * ww * 0.5, 1.92, z + 0.27))
		Build.box(b, Vector3(0.13, 1.4, 0.13), wood, Vector3(wx + s * ww * 0.5, 1.92, z + 0.5))
	for k in 3:
		_hush(Build.box(b, Vector3(0.06, 1.35, 0.1), wood, Vector3(wx - ww * 0.25 + k * ww * 0.25, 1.92, z + 0.54)))
	_hush(Build.box(b, Vector3(ww, 0.06, 0.1), wood, Vector3(wx, 2.15, z + 0.54)))
	Build.box(b, Vector3(ww + 0.4, 0.14, 0.86), Build.mat(roof, 0.7, 0.0, 0.0, "tiles"), Vector3(wx, 2.74, z + 0.32), Vector3(14, 0, 0))
	if o.has("shop"):
		var c: Color = o.get("awning", door)
		var strips := int((ww + 0.8) / 0.42)
		for k in strips:
			var m := Build.mat(c if k % 2 == 0 else Color(0.95, 0.92, 0.84), 0.85)
			Build.box(b, Vector3(0.42, 0.05, 1.5), m, Vector3(wx - (strips - 1) * 0.21 + k * 0.42, 2.72, z + 1.05), Vector3(20, 0, 0))
			_hush(Build.box(b, Vector3(0.42, 0.24, 0.04), m, Vector3(wx - (strips - 1) * 0.21 + k * 0.42, 2.36, z + 1.76)))
		Cottage.board(b, o["shop"], Vector3(0, low + 0.16, z + 0.62), door.darkened(0.55), "planks_dark", Color(1.0, 0.88, 0.62), w * 1.05)

# ------------------------------------------------------------------ what each world has always built
## The world's own kind of house. With "up" it has somebody living on the roof: a smaller one turned side on, a terrace in front of it,
## and a stair up the outside. Their step is left for the plan's next line, which is of the kind "above".
static func local(q: Quarter, kind: String, at: Vector3, face: float, size: Vector3, o: Dictionary) -> Array:
	var c: Color = o.get("door", Color(0.7, 0.4, 0.2))
	var words: String = o.get("shop", "")
	var up: bool = o.get("up", false)
	_make(q, kind, at, face, size, c, words, up)
	if up:
		_upstairs(q, kind, at, face, size, o)
	return [null, _step(at, face, 0, size.z * 0.5 + 1.7)]

const SILL := {"adobe": 0.0, "module": 0.0, "cabin": 0.6, "shed": 0.4}

static func _make(q: Quarter, kind: String, at: Vector3, face: float, size: Vector3, c: Color, words: String, flat: bool) -> void:
	var p := q.to_global(at)
	var yaw := deg_to_rad(face)
	match kind:
		"adobe": Dunes.house(q, p, yaw, size, c, words, flat)
		"module": Glacier.module(q, p, yaw, size, c, words, flat)
		"cabin": Ashlands.cabin(q, p, yaw, size, c, words, flat)
		"shed": Foundry.shed(q, p, yaw, size, c, words, flat)

static func _upstairs(q: Quarter, kind: String, at: Vector3, face: float, size: Vector3, o: Dictionary) -> void:
	var s: float = o.get("side", 1.0)          # which side the terrace and the stair are on
	var top: float = SILL[kind] + size.y
	var deck: Material = {"adobe": Dunes.m_adobe_dark(), "module": Build.mat(Color(0.5, 0.36, 0.24), 0.85, 0.0, 0.0, "planks"),
		"cabin": Build.mat(Color(0.3, 0.3, 0.33), 0.6, 0.5, 0.0, "plates"),
		"shed": Build.mat(Color(0.46, 0.32, 0.22), 0.85, 0.0, 0.0, "planks")}[kind]
	var rail: Material = {"adobe": Build.mat(Color(0.4, 0.26, 0.15), 0.85, 0.0, 0.0, "planks_dark"),
		"module": Build.mat(Color(0.34, 0.36, 0.4), 0.45, 0.75), "cabin": Build.mat(Color(0.34, 0.36, 0.4), 0.45, 0.75),
		"shed": Build.mat(Color(0.72, 0.5, 0.26), 0.4, 0.8)}[kind]
	var b := StaticBody3D.new()
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = face
	var y := top + 0.3
	var w := size.x + 0.7
	var d := size.z + 0.7
	Build.box(b, Vector3(w, 0.3, d), deck, Vector3(0, top + 0.15, 0))
	Build.collider_box(b, Vector3(w, 0.3, d), Vector3(0, top + 0.15, 0))
	var small := Vector3(size.z * 0.84, minf(size.y, 3.0), size.x * 0.52)
	var home := Vector3(-s * (w - small.z - 0.5) * 0.5, y, 0)
	_make(q, kind, at + Basis(Vector3.UP, deg_to_rad(face)) * home, face + 90.0 * s, small, (o.get("above", o.get("door", Color.GRAY)) as Color), "", false)
	q.set_meta("above", at + Basis(Vector3.UP, deg_to_rad(face)) * (home + Vector3(s * (small.z * 0.5 + 1.25), 0, 0)))
	# The stair: up along the wall from the street, and in at the back of the terrace
	var landing := -d * 0.5 + 0.95
	var z0 := d * 0.5 + 1.0
	var long := z0 - landing - 0.65
	var n := int(ceil(y / 0.27))
	var sx := s * (w * 0.5 + 0.7)
	for k in n:
		var u := (k + 0.5) / n
		Build.box(b, Vector3(1.3, 0.1, long / n + 0.08), deck, Vector3(sx, y * (k + 1.0) / n - 0.05, z0 - u * long))
	for e in [-0.68, 0.68]:
		var beam := Build.box(b, Vector3(0.1, 0.3, sqrt(long * long + y * y)), rail, Vector3(sx + e, y * 0.5 - 0.12, z0 - long * 0.5),
			Vector3(rad_to_deg(atan2(y, long)), 0, 0))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Build.collider_box(b, Vector3(1.4, 0.3, sqrt(long * long + y * y) + 0.3), Vector3(sx, y * 0.5 - 0.15, z0 - long * 0.5),
		Vector3(rad_to_deg(atan2(y, long)), 0, 0))
	Build.solid_box(b, Vector3(1.5, 0.3, 1.4), deck, Vector3(sx, y - 0.15, landing))
	for e in [-0.6, 0.6]:
		Build.box(b, Vector3(0.14, y, 0.14), rail, Vector3(sx + s * 0.55, y * 0.5 - 0.15, landing + e))
	q.stairs.append([b.to_global(Vector3(sx, 0.2, z0 + 1.2)), b.to_global(Vector3(sx, y + 0.2, landing)),
		b.to_global(Vector3(s * (w * 0.5 - 0.9), y + 0.2, landing))])
	_rail(b, Vector3(sx + s * 0.68, 0, z0 - 0.1), Vector3(sx + s * 0.68, y, z0 - long), rail)
	_rail(b, Vector3(sx + s * 0.68, y, z0 - long), Vector3(sx + s * 0.68, y, landing - 0.65), rail)
	_rail(b, Vector3(sx + s * 0.68, y, landing - 0.65), Vector3(s * w * 0.5, y, landing - 0.65), rail)
	_rail(b, Vector3(s * (w * 0.5 - 0.08), y, landing + 0.75), Vector3(s * (w * 0.5 - 0.08), y, d * 0.5 - 0.08), rail)
	_rail(b, Vector3(s * (w * 0.5 - 0.08), y, d * 0.5 - 0.08), Vector3(home.x + s * small.z * 0.5, y, d * 0.5 - 0.08), rail)
	_rail(b, Vector3(s * (w * 0.5 - 0.08), y, -d * 0.5 + 0.08), Vector3(home.x + s * small.z * 0.5, y, -d * 0.5 + 0.08), rail)
	var pot := Models.place(b, "dress/planter", Vector3(s * (w * 0.5 - 0.9), y, d * 0.5 - 0.7), 0.0, 0.7)
	pot.name = "Pot"

## Two bars on posts from one place to another, and nobody can walk through it.
static func _rail(b: StaticBody3D, from: Vector3, to: Vector3, mat: Material) -> void:
	var d := to - from
	var long := d.length()
	if long < 0.3:
		return
	var flat := Vector2(d.x, d.z)
	var yaw := rad_to_deg(atan2(d.x, d.z))
	var tilt := -rad_to_deg(atan2(d.y, flat.length()))
	for y in [0.5, 1.0]:
		Build.box(b, Vector3(0.07, 0.07, long), mat, (from + to) * 0.5 + Vector3(0, y, 0), Vector3(tilt, yaw, 0))
	var n := maxi(1, int(long / 1.5))
	for k in n + 1:
		Build.box(b, Vector3(0.09, 1.06, 0.09), mat, from.lerp(to, float(k) / n) + Vector3(0, 0.53, 0))
	Build.collider_box(b, Vector3(0.12, 1.1, long), (from + to) * 0.5 + Vector3(0, 0.55, 0), Vector3(tilt, yaw, 0))

# ------------------------------------------------------------------ Mossgate
static func burrow(q: Quarter, at: Vector3, face: float, s: float, o: Dictionary) -> Array:
	var b := StaticBody3D.new()
	b.add_to_group("house")
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = face
	Models.place(b, "outlands/burrow", Vector3.ZERO, 0.0, s, {"plaster_cream": o.get("wall", Color(0.9, 0.86, 0.76)),
		"planks_wood": o.get("door", Color(0.5, 0.34, 0.2)), "moss_green": Mossgate.MOSS})
	Build.collider_cyl(b, 3.15 * s, 3.2 * s, Vector3(0, 1.6 * s, 0))
	Build.box(b, Vector3(1.5, 0.05, 1.0), Build.mat((o.get("door", Color(0.5, 0.34, 0.2)) as Color).darkened(0.35), 0.95, 0.0, 0.0,
		"canvas"), Vector3(0, 0.06, 4.1 * s))
	if o.has("shop"):
		Cottage.board(b, o["shop"], Vector3(0, 3.5 * s, 3.3 * s), Color(0.3, 0.2, 0.12), "planks_dark", Color(1.0, 0.88, 0.6), 6.0)
	return [b, _step(at, face, 0, 4.3 * s)]

# ------------------------------------------------------------------ Lumen Reach
static func dome(q: Quarter, at: Vector3, face: float, r: float, o: Dictionary) -> Array:
	Tidelands.dome(q, q.to_global(at), deg_to_rad(face), r, o.get("door", Color(0.9, 0.6, 0.6)), o.get("shop", ""))
	return [null, _step(at, face, 0, r * 0.95 + 1.5)]

# ------------------------------------------------------------------ the Wayfarers
static func tent(q: Quarter, at: Vector3, face: float, r: float, o: Dictionary) -> Array:
	Twilight.tent(q, q.to_global(at), deg_to_rad(face), r, o.get("door", Color(0.7, 0.4, 0.3)), "")
	return [null, _step(at, face, 0, r + 1.3)]

## A bow-topped wagon that has not gone anywhere for a while: chocks, steps down at the back, an awning on poles and a rug under it.
static func wagon(q: Quarter, at: Vector3, face: float, o: Dictionary) -> Array:
	var c: Color = o.get("door", Color(0.6, 0.25, 0.2))
	var b := StaticBody3D.new()
	b.add_to_group("house")
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = face
	Models.place(b, "outlands/bow_wagon", Vector3(0, 0, -0.9), 180.0, 1.0, {"canvas_sail": o.get("sail", Color(0.92, 0.86, 0.74)), "paint_red": c})
	Build.collider_box(b, Vector3(2.7, 3.8, 5.0), Vector3(0, 1.9, -1.0))
	var wood := Build.mat(Color(0.42, 0.29, 0.19), 0.85, 0.0, 0.0, "planks")
	for k in 3:
		Build.box(b, Vector3(1.1, 0.1, 0.34), wood, Vector3(0, 0.26 + k * 0.28, 2.75 - k * 0.32))
	var cloth := Build.mat(c.lerp(Color(0.95, 0.88, 0.7), 0.3), 0.9, 0.0, 0.0, "quilt")
	Build.box(b, Vector3(3.4, 0.05, 2.7), cloth, Vector3(0, 2.92, 3.0), Vector3(9, 0, 0))
	for x in [-1.6, 1.6]:
		Build.cyl(b, 0.05, 2.7, wood, Vector3(x, 1.35, 4.25), Vector3.ZERO, -1.0, 8)
	Build.box(b, Vector3(3.0, 0.04, 2.4), Build.mat(c.darkened(0.2), 0.95, 0.0, 0.0, "quilt"), Vector3(0, 0.04, 3.7))
	for x in [-1.25, 1.25]:
		Build.box(b, Vector3(0.2, 0.22, 0.4), wood, Vector3(x, 0.1, 0.9))
	Build.light(b, Vector3(0, 2.4, 3.2), Color(1.0, 0.75, 0.45), 1.0, 6.0)
	Build.sphere(b, 0.14, Build.glow(Color(1.0, 0.78, 0.45), 2.4), Vector3(1.0, 2.55, 3.1), Vector3(1, 1.3, 1), 12)
	return [b, _step(at, face, 0, 4.0)]

# ------------------------------------------------------------------ the show people
## A showman's living wagon: a barrel roof with a fretted edge, gilt, a bright door up three steps, wheels nearly as tall as he is.
static func caravan(q: Quarter, at: Vector3, face: float, o: Dictionary) -> Array:
	var c: Color = o.get("door", Color(0.7, 0.2, 0.24))
	var c2: Color = o.get("trim", Color(0.95, 0.9, 0.78))
	var b := StaticBody3D.new()
	b.add_to_group("house")
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = face
	var body := Build.mat(c, 0.42, 0.08, 0.0, "paint")
	var trim := Build.mat(c2, 0.45, 0.05, 0.0, "paint")
	var gold := Build.mat(Color(0.92, 0.7, 0.3), 0.3, 0.8)
	var wood := Build.mat(Color(0.44, 0.3, 0.2), 0.8, 0.0, 0.0, "planks")
	var long := 5.6
	var wide := 3.0
	Build.box(b, Vector3(wide, 2.3, long), body, Vector3(0, 2.15, 0))
	Build.box(b, Vector3(wide + 0.2, 0.24, long + 0.3), wood, Vector3(0, 0.92, 0))
	Build.collider_box(b, Vector3(wide + 0.3, 4.2, long + 0.3), Vector3(0, 2.1, 0))
	# The roof: nine boards bent over
	for k in 9:
		var a := lerpf(-1.15, 1.15, k / 8.0)
		Build.box(b, Vector3(0.52, 0.09, long + 0.9), trim if k % 2 == 0 else body, Vector3(sin(a) * 1.86, 2.48 + cos(a) * 1.55, 0),
			Vector3(0, 0, -rad_to_deg(a) * 0.82))
	for z in [-1.0, 1.0]:
		Build.cyl(b, 1.6, 0.12, body, Vector3(0, 3.12, z * (long * 0.5 - 0.02)), Vector3(90, 0, 0), -1.0, 28)
		Build.torus(b, 1.5, 1.64, gold, Vector3(0, 3.12, z * (long * 0.5 + 0.03)), Vector3(90, 0, 0))
	for s in [-1.0, 1.0]:
		for k in 9:
			_hush(Build.prism(b, Vector3(0.6, 0.32, 0.06), trim, Vector3(s * (wide * 0.5 + 0.22), 3.04, -long * 0.5 + 0.35 + k * 0.62), Vector3(180, 90, 0)))
		Build.box(b, Vector3(0.08, 0.1, long), gold, Vector3(s * (wide * 0.5 + 0.02), 1.12, 0))
		Build.box(b, Vector3(0.08, 0.1, long), gold, Vector3(s * (wide * 0.5 + 0.02), 3.2, 0))
		for k in 4:
			_hush(Build.box(b, Vector3(0.08, 2.0, 0.1), gold, Vector3(s * (wide * 0.5 + 0.02), 2.15, -long * 0.5 + 0.06 + k * (long - 0.12) / 3.0)))
		for z in [-1.0, 1.0]:
			var f := Build.pivot(b, Vector3(s * wide * 0.5, 2.3, z * long * 0.31), Vector3(0, 90.0 * s, 0))
			Cottage._window(f, Vector3(0, 0, 0.05), 0.85, trim, c.lerp(Color(0.1, 0.4, 0.45), 0.5), true, int(absf(at.x)) + int(z))
			var big := 0.86 if z < 0.0 else 0.68
			var hub := Vector3(s * (wide * 0.5 + 0.16), big, z * long * 0.32)
			Build.torus(b, big - 0.13, big, gold, hub, Vector3(0, 0, 90))
			Build.torus(b, big - 0.2, big - 0.1, body, hub, Vector3(0, 0, 90))
			for j in 6:
				_hush(Build.box(b, Vector3(0.07, big * 1.8, 0.09), trim, hub, Vector3(j * 30.0, 0, 0)))
			Build.cyl(b, 0.17, 0.26, gold, hub, Vector3(0, 0, 90), -1.0, 14)
	var fz := long * 0.5
	Build.box(b, Vector3(1.2, 1.95, 0.12), trim, Vector3(0, 2.0, fz + 0.04))
	Build.box(b, Vector3(0.95, 1.78, 0.12), Build.mat(c.lerp(Color(0.1, 0.4, 0.45), 0.6), 0.45, 0.05, 0.0, "planks"), Vector3(0, 1.94, fz + 0.09))
	_hush(Build.box(b, Vector3(0.6, 0.5, 0.06), Surf.pane(Color(1.0, 0.82, 0.54), 1.2), Vector3(0, 2.4, fz + 0.15)))
	_hush(Build.sphere(b, 0.06, gold, Vector3(0.36, 1.85, fz + 0.18), Vector3.ONE, 10))
	for k in 3:
		Build.box(b, Vector3(1.2, 0.1, 0.36), wood, Vector3(0, 0.26 + k * 0.28, fz + 1.05 - k * 0.32))
	for x in [-1.2, 1.2]:
		_hush(Build.sphere(b, 0.15, Build.glow(Color(1.0, 0.8, 0.45), 2.8), Vector3(x, 3.0, fz + 0.24), Vector3.ONE, 12))
	Build.light(b, Vector3(0, 2.8, fz + 1.0), Color(1.0, 0.8, 0.5), 1.0, 6.0)
	Build.cyl(b, 0.13, 1.0, Structures.m_metal(), Vector3(-0.8, 4.4, -1.2), Vector3.ZERO, -1.0, 10)
	_hush(Build.cyl(b, 0.24, 0.1, Structures.m_metal(), Vector3(-0.8, 4.95, -1.2), Vector3.ZERO, 0.08, 10))
	return [b, _step(at, face, 0, fz + 1.7)]

# ------------------------------------------------------------------ Stormwatch
## Low, bolted down, and roped to the ground at every corner.
static func hut(q: Quarter, at: Vector3, face: float, size: Vector3, o: Dictionary) -> Array:
	var c: Color = o.get("door", Color(0.86, 0.6, 0.3))
	var b := StaticBody3D.new()
	q.add_child(b)
	b.position = at
	b.rotation_degrees.y = face
	Build.box(b, Vector3(size.x + 0.7, 0.5, size.z + 0.7), Build.mat(Color(0.36, 0.36, 0.4), 0.9, 0.0, 0.0, "stone"), Vector3(0, 0.05, 0))
	Build.box(b, size, Build.mat(o.get("wall", Color(0.5, 0.54, 0.6)), 0.5, 0.35, 0.0, "plates"), Vector3(0, 0.3 + size.y * 0.5, 0))
	Build.collider_box(b, Vector3(size.x + 0.3, size.y + 1.0, size.z + 0.3), Vector3(0, size.y * 0.5 + 0.3, 0))
	Cottage.module(b, size, 0.3, c, Color(1.0, 0.84, 0.58), false)
	var tin := Build.mat(c.lerp(Color(0.3, 0.32, 0.36), 0.45), 0.5, 0.5, 0.0, "plates")
	for s in [-1.0, 1.0]:
		Build.box(b, Vector3(size.x + 1.0, 0.12, size.z * 0.5 + 0.75), tin, Vector3(0, size.y + 0.72, s * (size.z * 0.25 + 0.18)), Vector3(13.0 * s, 0, 0))
	Build.cyl(b, 0.14, size.x + 1.1, tin, Vector3(0, size.y + 1.02, 0), Vector3(0, 0, 90), -1.0, 10)
	var front := size.z * 0.5
	Models.place(b, "town/door_forge", Vector3(0, 0.3, front), 0.0, 0.92, {"paint_accent": c})
	for s in [-1.0, 1.0]:
		Models.place(b, "town/window_forge", Vector3(s * size.x * 0.32, 1.95, front), 0.0, 1.15, {"glow_cool": Color(1.0, 0.82, 0.55)})
		for z in [-1.0, 1.0]:
			var peg := Vector3(s * (size.x * 0.5 + 1.5), 0.1, z * (size.z * 0.5 + 1.2))
			var top := Vector3(s * (size.x * 0.5 + 0.3), size.y + 0.5, z * size.z * 0.42)
			var rope := Build.cyl(b, 0.035, peg.distance_to(top), Build.mat(Color(0.8, 0.74, 0.6), 0.9), (peg + top) * 0.5, Vector3.ZERO, -1.0, 6)
			rope.basis = Basis(Quaternion(Vector3.UP, (top - peg).normalized()))
			_hush(rope)
			Build.sphere(b, 0.34, Build.mat(Color(0.5, 0.5, 0.54), 0.9, 0.0, 0.0, "stone"), peg, Vector3(1.2, 0.7, 1), 12)
	if o.has("shop"):
		Cottage.board(b, o["shop"], Vector3(0, size.y + 0.62, front + 0.7), Color(0.12, 0.16, 0.24), "metal", Color(1.0, 0.85, 0.55), size.x)
	Build.light(b, Vector3(0, 2.6, front + 1.3), Color(1.0, 0.8, 0.5), 1.2, 7.0)
	return [b, _step(at, face, 0, front + 1.6)]

# ------------------------------------------------------------------ Port Halcyon
## Tall, white and gilded, each with its own name over the door.
static func tower(q: Quarter, at: Vector3, face: float, size: Vector3, o: Dictionary) -> Array:
	var b := Skyport.building(q, at, deg_to_rad(face), size, o.get("wall", Color(0.94, 0.92, 0.88)), o.get("door", Color(0.6, 0.35, 0.65)),
		o.get("shop", "HOUSE"))
	b.add_to_group("house")
	return [b, _step(at, face, 0, size.z * 0.5 + 1.5)]
