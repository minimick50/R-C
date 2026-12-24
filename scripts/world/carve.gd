class_name Carve
extends RefCounted
## Shapes that nature made, worked out in code: hoodoos, arches, basalt columns, shards, bare trees, cacti and drifts. Each is one
## mesh, made once and drawn many times over. Vertex colours follow the modelled rock (R = how open to the sky, G = worn edges,
## B = second colour), so both cliff.gdshader and surf.gdshader can paint them.

static var _made := {}

static func get_mesh(kind: String, k: int) -> ArrayMesh:
	var key := "%s%d" % [kind, k]
	if not _made.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			"hoodoo": _hoodoo(st, rng)
			"arch": _arch(st, rng)
			"basalt": _basalt(st, rng)
			"shards": _shards(st, rng)
			"bare_tree": _tree(st, rng)
			"cactus": _cactus(st, rng)
			"drift": _drift(st, rng)
		st.generate_normals()
		st.index()
		var whole := ImporterMesh.new()
		whole.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		whole.generate_lods(60.0, 25.0, [])
		_made[key] = whole.get_mesh()
	return _made[key]

static func _noise(rng: RandomNumberGenerator, scale: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = scale
	n.fractal_octaves = 3
	return n

static func _quad(st: SurfaceTool, a: Array, b: Array, c: Array, d: Array) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_color(v[1])
		st.add_vertex(v[0])

## A skin over a run of rings, each a list of [point, colour] all the way round.
static func _skin(st: SurfaceTool, rings: Array, smooth := true) -> void:
	st.set_smooth_group(0 if smooth else -1)
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		var n := a.size()
		for j in n:
			var k := (j + 1) % n
			_quad(st, a[j], b[j], b[k], a[k])

## Rings round a line of points. `wide` gives the radius at each point, `rough` bends it by angle and place.
static func _tube(st: SurfaceTool, at: Array, wide: Array, sides: int, tint: Callable, rough := Callable(), smooth := true, cap := true) -> void:
	var rings := []
	var side := Vector3.RIGHT
	for i in at.size():
		var p: Vector3 = at[i]
		var dir: Vector3 = ((at[mini(i + 1, at.size() - 1)] as Vector3) - (at[maxi(i - 1, 0)] as Vector3)).normalized()
		side = (side - dir * side.dot(dir))
		side = side.normalized() if side.length() > 0.05 else dir.cross(Vector3.FORWARD).normalized()
		var up := side.cross(dir)
		var ring := []
		for j in sides:
			var a := -j * TAU / sides
			var out := side * cos(a) + up * sin(a)
			var r: float = wide[i]
			if rough.is_valid():
				r *= rough.call(p + out * r, a, float(i) / (at.size() - 1))
			ring.append([p + out * r, tint.call(p + out * r, out, float(i) / (at.size() - 1))])
		rings.append(ring)
	if cap:
		var last: Vector3 = at[-1]
		var tip := []
		for j in sides:
			tip.append([last + ((at[-1] as Vector3) - (at[-2] as Vector3)).normalized() * float(wide[-1]) * 0.35, rings[-1][j][1]])
		rings.append(tip)
	_skin(st, rings, smooth)

# ------------------------------------------------------------------ rock
## A pillar of soft rock with a hard hat on.
static func _hoodoo(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var n := _noise(rng, 0.22)
	var tall := rng.randf_range(7.0, 10.0)
	var at := []
	var wide := []
	var lean := Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
	var hat := rng.randf_range(0.70, 0.78)
	for i in 30:
		var u := i / 29.0
		at.append(Vector3(lean.x * u * u, -1.2 + (tall + 1.2) * u, lean.y * u * u))
		var body := lerpf(1.95, 0.85, pow(u / hat, 0.55)) + sin(u * 46.0) * 0.07 + sin(u * 19.0 + 1.0) * 0.12
		var brim := 1.72 * sqrt(maxf(0.0, 1.0 - pow((u - (hat + 0.08)) / 0.16, 2.0)))
		wide.append(maxf(body if u < hat else 0.12, brim))
	_tube(st, at, wide, 18, func(_p: Vector3, out: Vector3, u: float) -> Color:
		var under := 1.0 - smoothstep(hat - 0.22, hat, u) * (1.0 - smoothstep(hat, hat + 0.05, u))
		return Color(lerpf(0.45, 1.0, under) * lerpf(0.75, 1.0, smoothstep(0.0, 0.2, u)),
			0.75 if absf(u - hat - 0.13) < 0.05 else 0.2 + 0.2 * absf(out.y), 0.0),
		func(p: Vector3, _a: float, _u: float) -> float: return 1.0 + n.get_noise_3dv(p * 2.0) * 0.42)

const SPAN := 7.5               # an arch's feet stand this far either side of its middle
const RISE := 7.4

static func _bow(u: float) -> Vector3:
	var a := PI * (1.0 - u)
	return Vector3(cos(a) * SPAN * (1.0 + 0.10 * absf(cos(a))), sin(a) * RISE - 0.8 - 2.0 * pow(absf(cos(a)), 6.0), 0.0)

## Rock that the wind has been all the way through.
static func _arch(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var n := _noise(rng, 0.16)
	var at := []
	var wide := []
	for i in 37:
		var u := i / 36.0
		at.append(_bow(u) + Vector3(0, 0, n.get_noise_1d(u * 40.0) * 1.4))
		wide.append(lerpf(1.25, 2.7, pow(absf(u - 0.5) * 2.0, 2.2)) * (1.0 + n.get_noise_1d(u * 70.0 + 50.0) * 0.3))
	_tube(st, at, wide, 16, func(p: Vector3, out: Vector3, _u: float) -> Color:
		return Color(lerpf(0.55, 1.0, clampf(out.y * 0.6 + 0.6, 0.0, 1.0)) * lerpf(0.7, 1.0, smoothstep(-0.5, 2.0, p.y)),
			clampf(0.25 + out.y * 0.35, 0.1, 0.7), 0.0),
		func(p: Vector3, _a: float, _u: float) -> float: return 1.0 + n.get_noise_3dv(p * 2.4) * 0.5, true, false)

## A stand of six-sided columns, tallest in the middle.
static func _basalt(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var r := 0.56
	var peak := rng.randf_range(4.6, 6.4)
	for q in range(-3, 4):
		for s in range(-3, 4):
			var x := (q + s * 0.5) * r * 1.78
			var z := s * r * 1.54
			var d := Vector2(x, z).length()
			if d > 2.7 or (d > 1.6 and rng.randf() < 0.3):
				continue
			var tall := maxf(0.35, peak * (1.0 - d / 3.4) + rng.randf_range(-0.9, 0.7))
			var tip := Vector3(rng.randf_range(-0.10, 0.10), 0, rng.randf_range(-0.10, 0.10))
			var lean := Vector3(x, 0, z) * 0.05
			var low := []
			var high := []
			var rim := []
			for j in 6:
				var a := -j * TAU / 6.0
				var o := Vector3(cos(a), 0, sin(a))
				var c := Vector3(x, 0, z)
				low.append([c + o * r - Vector3(0, 0.8, 0), Color(0.35, 0.0, 0.0)])
				var y := tall + o.dot(tip) * 2.0
				high.append([c + lean + o * r + Vector3(0, y - 0.06, 0), Color(0.95, 0.85, 0.0)])
				rim.append([c + lean + o * (r - 0.07) + Vector3(0, y, 0), Color(1.0, 0.35, 0.0)])
			_skin(st, [low, high, rim], false)
			st.set_smooth_group(-1)
			var m := [Vector3(x, tall, z) + lean, Color(1.0, 0.1, 0.0)]
			for j in 6:
				for v in [rim[j], m, rim[(j + 1) % 6]]:
					st.set_color(v[1])
					st.add_vertex(v[0])

static func basalt(colour: Color) -> Material:
	return Surf.make("basalt", colour, 0.85, 0.0, {"model": true, "dress": 1.0, "rim": 0.12})

## One basalt column with its top at `high` and its foot a metre under the ground: six uneven sides, broken across into drums that have
## each slipped a little, the way it splits as it cools.
static func column(r: float, high: float, salt: int, sides := 6) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("column%d" % salt)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := []
	for j in sides:
		corner.append([-j * TAU / sides + rng.randf_range(-0.07, 0.07), rng.randf_range(0.95, 1.04)])
	var y := -1.0
	while y < high - 0.01:
		var top := y + rng.randf_range(0.8, 1.9) * clampf(r, 0.7, 1.3)
		if top > high - 0.6:
			top = high
		var last := top >= high - 0.01
		var at := Vector3.ZERO if last else Vector3(rng.randf_range(-0.045, 0.045), 0, rng.randf_range(-0.045, 0.045)) * r
		var turn := rng.randf_range(-0.03, 0.03)
		var wide := r * (1.0 if last else rng.randf_range(0.955, 1.02))
		var bow := rng.randf_range(0.965, 1.0)
		var tone := rng.randf_range(0.6, 0.95)
		var rings := []
		for row in [[y, 0.92, 0.12, 0.0], [y + 0.055, 1.0, tone * 0.8, 0.75], [(y + top) * 0.5, bow, tone, 0.12], [top - 0.06, 1.0, tone, 0.8],
				[top, 0.93, 0.9 if last else 0.2, 0.7 if last else 0.0]]:
			var ring := []
			for c in corner:
				var o := Vector3(cos(c[0] + turn), 0, sin(c[0] + turn)) * wide * float(c[1]) * float(row[1])
				ring.append([at + o + Vector3(0, row[0], 0), Color(row[2], row[3], 0.0)])
			rings.append(ring)
		_skin(st, rings, false)
		var m := [at + Vector3(0, top, 0), Color(0.95 if last else 0.2, 0.1, 0.0)]
		if last:
			for j in sides:
				for v in [rings[-1][j], m, rings[-1][(j + 1) % sides]]:
					st.set_color(v[1])
					st.add_vertex(v[0])
		y = top
	st.generate_normals()
	st.index()
	var whole := ImporterMesh.new()
	whole.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	whole.generate_lods(60.0, 25.0, [])
	return whole.get_mesh()

## Volcanic glass, ice or crystal: blades that came up all at once.
static func _shards(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var a := i * 2.4 + rng.randf() * 0.6
		var far := 0.0 if i == 0 else rng.randf_range(0.35, 1.25)
		var foot := Vector3(sin(a) * far, -0.4, cos(a) * far)
		var tall := (rng.randf_range(2.3, 3.0) if i == 0 else rng.randf_range(0.7, 2.0) * (1.4 - far * 0.5))
		var way := (Vector3(sin(a), 0, cos(a)) * (0.1 if i == 0 else rng.randf_range(0.3, 0.75)) + Vector3.UP).normalized()
		var fat := tall * rng.randf_range(0.11, 0.17)
		_tube(st, [foot, foot + way * tall * 0.62, foot + way * tall * 0.86, foot + way * tall], [fat * 0.8, fat, fat * 0.62, 0.012], 5, func(_p: Vector3, _o: Vector3, u: float) -> Color:
			return Color(lerpf(0.45, 1.0, smoothstep(0.0, 0.5, u)), lerpf(0.15, 0.9, u), 0.0), Callable(), false, false)

## One six-sided crystal standing on a node, a metre tall and two across the middle until it is scaled: thickest two thirds of the
## way up, then a point that is a little off centre.
static func crystal(parent: Node3D, wide: float, tall: float, mat: Material, pos: Vector3, turn: Vector3) -> MeshInstance3D:
	if not _made.has("prism"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tone := func(_p: Vector3, _o: Vector3, _u: float) -> Color: return Color(1, 0, 0)
		_tube(st, [Vector3(0, -0.5, 0), Vector3(0, 0.0, 0), Vector3(0, 0.22, 0), Vector3(0.12, 0.5, 0.05)], [0.62, 0.92, 1.0, 0.02], 6,
			tone, Callable(), false, false)
		st.generate_normals()
		st.index()
		_made["prism"] = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _made["prism"]
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = turn
	m.scale = Vector3(wide, tall, wide)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

## Five of them, leaning out of one spot.
static func crystals(parent: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	for k in 5:
		var h := rng.randf_range(1.0, 2.6) * s
		var at := pos + Vector3(rng.randf_range(-0.6, 0.6) * s, h * 0.45, rng.randf_range(-0.6, 0.6) * s)
		crystal(parent, 0.26 * s, h, Surf.crystal(Color(0.35, 0.9, 1.0)), at, Vector3(rng.randf_range(-25, 25), rng.randf() * 90.0, rng.randf_range(-25, 25)))
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	Build.collider_cyl(body, 0.7 * s, 1.5 * s, Vector3(0, 0.7 * s, 0))

# ------------------------------------------------------------------ plants
static func _limb(st: SurfaceTool, rng: RandomNumberGenerator, from: Vector3, way: Vector3, long: float, fat: float, deep: int) -> void:
	var at := [from]
	var wide := [fat]
	var p := from
	var d := way
	var n := 5 if deep == 0 else 4
	for i in n:
		d = (d + Vector3(rng.randf_range(-0.24, 0.24), rng.randf_range(-0.05, 0.2), rng.randf_range(-0.24, 0.24))).normalized()
		p += d * long / n
		at.append(p)
		wide.append(fat * lerpf(1.0, 0.42, (i + 1.0) / n))
	_tube(st, at, wide, 7 if deep == 0 else (5 if deep == 1 else 4), func(q: Vector3, _o: Vector3, _u: float) -> Color:
		return Color(lerpf(0.5, 1.0, smoothstep(0.0, 1.2, q.y)), 0.25, 1.0 - smoothstep(0.1, 1.1, q.y)))
	if deep >= 3:
		return
	for i in [4, 3, 2][deep]:
		var u := rng.randf_range(0.45, 1.0) if i > 0 else 1.0
		var k := clampi(int(u * n), 1, n)
		var a: float = i * 2.4 + rng.randf() * 1.2
		var out := Vector3(sin(a), rng.randf_range(0.25, 0.8), cos(a)).normalized()
		_limb(st, rng, at[k], (d * 0.4 + out).normalized(), long * rng.randf_range(0.48, 0.66), float(wide[k]) * 0.72, deep + 1)

static func _tree(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	_limb(st, rng, Vector3(0, -0.4, 0), Vector3(rng.randf_range(-0.12, 0.12), 1, rng.randf_range(-0.12, 0.12)).normalized(),
		rng.randf_range(2.4, 3.2), rng.randf_range(0.26, 0.36), 0)
	for i in 4:
		var a := i * TAU / 4.0 + rng.randf() * 0.7
		var o := Vector3(sin(a), 0, cos(a))
		_tube(st, [Vector3(0, 0.45, 0) + o * 0.12, o * 0.5 + Vector3(0, 0.12, 0), o * 0.95 - Vector3(0, 0.18, 0)], [0.17, 0.12, 0.05], 5,
			func(_p: Vector3, _q: Vector3, _u: float) -> Color: return Color(0.6, 0.25, 1.0))

static func _stem(st: SurfaceTool, at: Array, wide: Array, ribs: int) -> void:
	_tube(st, at, wide, ribs * 2, func(_p: Vector3, o: Vector3, _u: float) -> Color:
			var crown := 0.5 + 0.5 * cos(atan2(o.z, o.x) * ribs)
			return Color(lerpf(0.3, 1.0, crown), crown * 0.6, 0),
		func(_p: Vector3, a: float, _u: float) -> float: return 1.0 + 0.15 * cos(a * ribs))

static func _cactus(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var tall := rng.randf_range(3.0, 4.6)
	var fat := rng.randf_range(0.36, 0.46)
	var tips := []
	var stems := [[Vector3(0, -0.3, 0), Vector3(0, tall * 0.35, 0), Vector3(0.03, tall * 0.7, 0.02), Vector3(0.03, tall * 0.93, 0.02),
		Vector3(0.03, tall, 0.02)]]
	for i in rng.randi_range(1, 3):
		var a := i * 2.5 + rng.randf()
		var o := Vector3(sin(a), 0, cos(a))
		var y := tall * rng.randf_range(0.3, 0.52)
		var up := tall * rng.randf_range(0.26, 0.42)
		var r := rng.randf_range(0.72, 0.95)
		stems.append([Vector3(0, y, 0), o * r * 0.7 + Vector3(0, y + 0.06, 0), o * r + Vector3(0, y + 0.34, 0),
			o * r + Vector3(0, y + up * 0.8, 0), o * r + Vector3(0, y + up, 0)])
	for s in stems:
		var f: float = fat if s == stems[0] else fat * 0.66
		_stem(st, s, [f * 0.92, f, f, f * 0.8, f * 0.4], 9 if s == stems[0] else 7)
		tips.append((s[-1] as Vector3) + Vector3(0, f * 0.12, 0))
	for t in tips:
		for j in 5:
			var a := j * TAU / 5.0
			var o := Vector3(sin(a), 0.55, cos(a))
			_tube(st, [t, t + o * 0.13, t + o * 0.2], [0.03, 0.075, 0.02], 4, func(_p: Vector3, _q: Vector3, _u: float) -> Color: return Color(1, 0, 1))

## Snow, sand or ash that has blown up against nothing in particular: a steep lee side and two trailing horns.
static func _drift(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var n := _noise(rng, 0.3)
	var w := 22
	var h := 14
	var spot := func(i: int, j: int) -> Array:
		var x := (i / float(w - 1) - 0.5) * 7.0
		var z := (j / float(h - 1) - 0.5) * 4.6
		var bend := z - x * x * 0.10 + 0.7
		var body := exp(-x * x * 0.16) * (exp(-bend * bend * (0.45 if bend > 0.0 else 2.6)))
		var edge := (1.0 - pow(absf(x) / 3.5, 4.0)) * (1.0 - pow(absf(z) / 2.3, 4.0))
		var y := (body * 1.05 + n.get_noise_2d(x * 2.0, z * 2.0) * 0.12) * clampf(edge * 1.6, 0.0, 1.0) - 0.16 * (1.0 - clampf(edge * 2.0, 0.0, 1.0)) - 0.05
		return [Vector3(x, y, z), Color(1.0, 0.0, 0.0)]
	st.set_smooth_group(0)
	for i in w - 1:
		for j in h - 1:
			_quad(st, spot.call(i, j), spot.call(i + 1, j), spot.call(i + 1, j + 1), spot.call(i, j + 1))
