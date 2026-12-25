class_name StarFloor
## A round floor of cut stone with the sky let into it: rings of slabs, brass between them, and constellations of small lamps.
## Two or three meshes in all, however big it is. It has no collider: the ground under it does that.

const TOP := 0.032

static var _laid := []           # [the floor, its middle, its radius]: nothing grows through one
static var _rise := Callable()   # the lie of the land under the one being made, for those that follow it

static func covers(p: Vector2, more := 0.0) -> bool:
	for f in _laid:
		if is_instance_valid(f[0]) and p.distance_to(f[1]) < f[2] + more:
			return true
	return false

static func keep_clear(of: Node, at: Vector2, radius: float) -> void:
	_laid = _laid.filter(func(f): return is_instance_valid(f[0]))
	_laid.append([of, at, radius])

## The same place, moved out to `margin` metres beyond the edge of any floor wide enough to fight on.
static func beyond(at: Vector2, margin: float) -> Vector2:
	for f in _laid:
		if is_instance_valid(f[0]) and float(f[2]) > 9.0:
			var from := at - (f[1] as Vector2)
			if from.length() < float(f[2]) + margin:
				at = (f[1] as Vector2) + from.normalized() * (float(f[2]) + margin)
	return at

## How far it is to the edge of the nearest of those. Less than nothing on it.
static func gap(at: Vector2) -> float:
	var out := INF
	for f in _laid:
		if is_instance_valid(f[0]) and float(f[2]) > 9.0:
			out = minf(out, at.distance_to(f[1]) - float(f[2]))
	return out

static func _lay(parent: Node3D, c: Vector3, radius: float, parts: Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for g in parts:
		var st: SurfaceTool = g[0]
		st.index()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, g[1])
	var m := MeshInstance3D.new()
	m.name = "StarFloor"
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = c
	keep_clear(m, Vector2(c.x, c.z), radius + 0.4)
	m.set_meta("arena", radius)
	m.add_to_group("star_floor")
	return m

static func _tools(n: int) -> Array:
	return range(n).map(func(_i):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		return st)

## A landing pad: slabs in rings, a dark band of arrows pointing in, a bright rim and a lamp every few steps round it. It lies
## along the ground, so it does not mind a slope.
static func pad(parent: Node3D, c: Vector3, radius: float, light: Material, dark: Material, bright: Material, lamp: Color) -> MeshInstance3D:
	_rise = func(x: float, z: float) -> float: return Terrain.height_at(c.x + x, c.z + z) - c.y
	var t := _tools(4)
	var pale: SurfaceTool = t[0]
	var deep: SurfaceTool = t[1]
	var trim: SurfaceTool = t[2]
	var lamps: SurfaceTool = t[3]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.x * 7.0 + c.z)
	var edges := [0.0, 1.9, 3.8, 5.7, radius - 3.0, radius - 0.5]
	for i in edges.size() - 1:
		for r0 in range(int(edges[i] * 10.0), int(edges[i + 1] * 10.0), 19):
			_ring(deep, r0 * 0.1, minf(r0 * 0.1 + 1.9, edges[i + 1]), 0.0, TAU, 0.012)
	for i in range(1, 4):
		var a: float = edges[i]
		var b: float = edges[i + 1]
		var n := 8 * (i + 1)
		var rows := int(ceil((b - a) / 2.0))
		for row in rows:
			var u := lerpf(a, b, float(row) / rows)
			var v := lerpf(a, b, float(row + 1) / rows)
			for k in n:
				var from := (k + (0.5 if (i + row) % 2 == 1 else 0.0)) * TAU / n
				_ring(pale, u + 0.04, v - 0.04, from + 0.045 / a, from + TAU / n - 0.045 / a, TOP + rng.randf_range(-0.012, 0.0))
	_ring(pale, 0.0, 1.86, 0.0, TAU, TOP)
	for g in [[1.86, 2.08], [5.6, 5.82], [radius - 3.1, radius - 2.86], [radius - 0.5, radius]]:
		_ring(trim, g[0], g[1], 0.0, TAU, TOP + 0.012)
	var arrows := int(radius * 2.4)
	for k in arrows:
		var a := k * TAU / arrows
		var f := Vector3(sin(a), 0, cos(a))
		var s := Vector3(f.z, 0, -f.x)
		_quad(trim, f * (radius - 2.3), f * (radius - 1.75), f * (radius - 1.05) + s * 0.55, f * (radius - 1.6) + s * 0.55, TOP + 0.01)
		_quad(trim, f * (radius - 2.3), f * (radius - 1.75), f * (radius - 1.05) - s * 0.55, f * (radius - 1.6) - s * 0.55, TOP + 0.01)
	for k in 24:
		var a := (k + 0.5) * TAU / 24.0
		_spark(lamps, Vector3(sin(a), 0, cos(a)) * (radius - 0.25), 0.17, TOP + 0.022)
	_rise = Callable()
	return _lay(parent, c, radius, [[pale, light], [deep, dark], [trim, bright], [lamps, Build.glow(lamp, 2.4)]])

static func make(parent: Node3D, c: Vector3, radius: float, light: Material, dark: Material, brass: Material, star: Color, salt := 7) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var t := _tools(4)
	var pale: SurfaceTool = t[0]
	var deep: SurfaceTool = t[1]
	var gold: SurfaceTool = t[2]
	var lamps: SurfaceTool = t[3]
	_ring(deep, 0.0, radius, 0.0, TAU, 0.012)
	# Slabs, more of them the further out it goes
	var bands := [2.6]
	while bands[-1] < radius - 3.4:
		bands.append(bands[-1] + 2.0 + 0.35 * (bands.size() % 3))
	bands.append(radius)
	for i in bands.size() - 1:
		var a: float = bands[i]
		var b: float = bands[i + 1]
		var n := int(round(TAU * (a + b) * 0.5 / 3.1 / 8.0)) * 8
		n = maxi(n, 8)
		var chart := i % 4 == 2
		for k in n:
			var from := (k + (0.5 if i % 2 == 1 else 0.0)) * TAU / n
			var gap := 0.045 / a
			_ring(deep if chart else pale, a + 0.05, b - 0.05, from + gap, from + TAU / n - gap, TOP + rng.randf_range(-0.012, 0.0))
		if chart:
			for k in int(TAU * (a + b) * 0.5 * (b - a) * 0.32):
				var round_ := rng.randf() * TAU
				_spark(lamps, Vector3(sin(round_), 0, cos(round_)) * rng.randf_range(a + 0.3, b - 0.3), rng.randf_range(0.04, 0.17), TOP + 0.022)
		if chart or (i > 0 and (i - 1) % 4 == 2):
			_ring(gold, a - 0.13, a + 0.13, 0.0, TAU, TOP + 0.012)
	_ring(gold, radius - 0.5, radius, 0.0, TAU, TOP + 0.02)
	# The rose in the middle
	_ring(pale, 0.0, 2.5, 0.0, TAU, TOP)
	for k in 16:
		var a := k * TAU / 16.0
		var long := 7.4 if k % 4 == 0 else (4.6 if k % 2 == 0 else 2.4)
		var wide := 0.62 if k % 2 == 0 else 0.4
		var tip := Vector3(sin(a), 0, cos(a)) * long
		var side := Vector3(cos(a), 0, -sin(a)) * wide
		var root := Vector3(sin(a), 0, cos(a)) * 1.1
		_tri(gold, root - side, tip, Vector3.ZERO, TOP + 0.016)
		_tri(deep, Vector3.ZERO, tip, root + side, TOP + 0.016)
	_ring(gold, 2.4, 2.6, 0.0, TAU, TOP + 0.022)
	# Constellations, each a handful of stars and the lines somebody once drew between them
	for g in 9:
		var a := (g + 0.5) * TAU / 9.0 + rng.randf_range(-0.12, 0.12)
		var r := radius * rng.randf_range(0.42, 0.8)
		var here := Vector3(sin(a), 0, cos(a)) * r
		var last := here
		var turn := rng.randf() * TAU
		for k in rng.randi_range(4, 6):
			if here.length() > radius - 1.6 or here.length() < 8.0:
				here = here.normalized() * clampf(here.length(), 8.2, radius - 1.8)
			_spark(lamps, here, rng.randf_range(0.26, 0.5), TOP + 0.022)
			if k > 0:
				var d := (here - last).normalized()
				var s := d.cross(Vector3.UP) * 0.075
				_quad(gold, last + d * 0.4 - s, last + d * 0.4 + s, here - d * 0.4 + s, here - d * 0.4 - s, TOP + 0.02)
			last = here
			turn += rng.randf_range(-1.1, 1.1)
			here += Vector3(sin(turn), 0, cos(turn)) * rng.randf_range(1.8, 3.4)
	return _lay(parent, c, radius, [[pale, light], [deep, dark], [gold, brass], [lamps, Build.glow(star, 1.8)]])

## A showground ring: painted boards with a great pointed star on them, and a pale band round the outside for words to go on.
static func showring(parent: Node3D, c: Vector3, radius: float, inner: float, light: Material, dark: Material, bright: Material, lamp: Color) -> MeshInstance3D:
	_rise = func(x: float, z: float) -> float: return Terrain.height_at(c.x + x, c.z + z) - c.y
	var t := _tools(4)
	var pale: SurfaceTool = t[0]
	var deep: SurfaceTool = t[1]
	var trim: SurfaceTool = t[2]
	var lamps: SurfaceTool = t[3]
	var band := radius - 4.0
	var rows := int(ceil((band - inner) / 1.8))
	for i in rows:
		for k in 32:
			_ring(deep, lerpf(inner, band, float(i) / rows), lerpf(inner, band, float(i + 1) / rows) - 0.03, k * TAU / 32.0 + 0.001,
				(k + 1) * TAU / 32.0 - 0.001, 0.014)
	for k in 48:
		for i in 2:
			_ring(pale, band + 2.0 * i, band + 2.0 * i + 1.97, k * TAU / 48.0 + 0.0008, (k + 1) * TAU / 48.0 - 0.0008, TOP - 0.006)
	# Sixteen points, each half in the light and half gilded, cut into short lengths so that they lie along the ground
	var points := 16
	for k in points:
		var a := k * TAU / points
		var f := Vector3(sin(a), 0, cos(a))
		var s := Vector3(f.z, 0, -f.x)
		var far := band - 0.8 if k % 2 == 0 else lerpf(inner, band, 0.62)
		var broad := inner * tan(PI / points)
		for m in 8:
			var u := float(m) / 8.0
			var v := float(m + 1) / 8.0
			var p := f * lerpf(inner, far, u)
			var q := f * lerpf(inner, far, v)
			var w0 := s * broad * (1.0 - u)
			var w1 := s * broad * (1.0 - v)
			_quad(pale, p - w0, q - w1, q, p, TOP)
			_quad(trim, p, q, q + w1, p + w0, TOP)
		if k % 2 == 1:
			var at := f * lerpf(inner, band, 0.82)
			_quad(pale, at - f * 1.3, at - s * 0.65, at + f * 1.3, at + s * 0.65, TOP)
			_spark(lamps, f * (far + 0.6), 0.2, TOP + 0.022)
	for g in [[inner, inner + 0.35], [band - 0.35, band + 0.05], [radius - 0.4, radius]]:
		_ring(trim, g[0], g[1], 0.0, TAU, TOP + 0.012)
	for k in 40:
		var a := (k + 0.5) * TAU / 40.0
		_spark(lamps, Vector3(sin(a), 0, cos(a)) * (radius - 0.2), 0.17, TOP + 0.022)
	_rise = Callable()
	return _lay(parent, c, radius, [[pale, light], [deep, dark], [trim, bright], [lamps, Build.glow(lamp, 2.2)]])

## Any other round floor, for a place where something happens. `how` may hold: "inner", a hole in the middle; "bands", how deep
## each ring of slabs is; "motif", what is let into it ("gear", "petals", "bolts", "launch", "atlas"); "worn", how many of the slabs have gone; and "salt".
static func arena(parent: Node3D, c: Vector3, radius: float, light: Material, dark: Material, bright: Material, lamp: Color, how := {}) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(how.get("salt", 5))
	var t := _tools(4)
	var pale: SurfaceTool = t[0]
	var deep: SurfaceTool = t[1]
	var trim: SurfaceTool = t[2]
	var lamps: SurfaceTool = t[3]
	var inner: float = how.get("inner", 0.0)
	var deepness: float = how.get("bands", 2.6)
	_ring(deep, inner, radius, 0.0, TAU, 0.01)
	var rows := int(round((radius - 0.6 - inner) / deepness))
	for i in rows:
		var a := lerpf(inner, radius - 0.6, float(i) / rows)
		var b := lerpf(inner, radius - 0.6, float(i + 1) / rows)
		if a < 0.1:
			_ring(pale, 0.0, b - 0.05, 0.0, TAU, TOP)
			continue
		var n := maxi(8, int(round(TAU * (a + b) * 0.5 / 3.0 / 4.0)) * 4)
		for k in n:
			# A slab is missing here and there, or cracked across
			if rng.randf() < float(how.get("worn", 0.035)):
				continue
			var from := (k + (0.5 if i % 2 == 1 else 0.0)) * TAU / n
			var gap := 0.045 / a
			var y := TOP - rng.randf_range(0.0, 0.011)
			if rng.randf() < 0.12:
				var cut := from + TAU / n * rng.randf_range(0.35, 0.65)
				_ring(pale, a + 0.05, b - 0.05, from + gap, cut - gap * 0.7, y)
				_ring(pale, a + 0.05, b - 0.05, cut + gap * 0.7, from + TAU / n - gap, y - 0.004)
			else:
				_ring(pale, a + 0.05, b - 0.05, from + gap, from + TAU / n - gap, y)
	_ring(trim, radius - 0.5, radius, 0.0, TAU, TOP + 0.016)
	if inner > 0.0:
		_ring(trim, inner, inner + 0.35, 0.0, TAU, TOP + 0.016)
	for k in 24:
		var a := (k + 0.5) * TAU / 24.0
		_spark(lamps, Vector3(sin(a), 0, cos(a)) * (radius - 0.25), 0.2, TOP + 0.022)
	match how.get("motif", ""):
		"gear":
			for g in [[radius * 0.66, 30, 1.2], [radius * 0.27, 14, 0.9]]:
				var at: float = g[0]
				_ring(trim, at - 0.32, at, 0.0, TAU, TOP + 0.01)
				for k in g[1]:
					var a: float = k * TAU / g[1]
					var half: float = TAU / g[1] * 0.25
					_ring(trim, at, at + g[2], a - half, a + half, TOP + 0.01)
			for k in 6:
				var a := k * TAU / 6.0
				_ring(trim, radius * 0.27 + 0.9, radius * 0.66 - 0.3, a - 0.018, a + 0.018, TOP + 0.008)
		"petals":
			for g in [[radius * 0.82, radius * 0.4, 12, 1.0], [radius * 0.44, radius * 0.12, 12, 0.5]]:
				for k in g[2]:
					var a: float = (k + (0.5 if g[1] < 6.0 else 0.0)) * TAU / g[2]
					var last_in := Vector3.ZERO
					var last_out := Vector3.ZERO
					for side in [-1.0, 1.0]:
						for m in 9:
							var u := m / 8.0
							var far: float = lerpf(g[1], g[0], u)
							var wide: float = sin(u * PI) * TAU / g[2] * 0.46 * side
							var p := Vector3(sin(a + wide), 0, cos(a + wide)) * far
							var q := Vector3(sin(a + wide * 0.86), 0, cos(a + wide * 0.86)) * lerpf(far, (g[0] + g[1]) * 0.5, 0.05)
							if m > 0:
								_quad(trim, last_out, p, q, last_in, TOP + 0.01)
							last_out = p
							last_in = q
					_spark(lamps, Vector3(sin(a), 0, cos(a)) * (g[0] + 0.7), 0.26, TOP + 0.022)
		"flake":
			# One great snowflake
			var y := TOP + 0.01
			for k in 6:
				var turn := Basis(Vector3.UP, k * TAU / 6.0)
				var bar := func(st: SurfaceTool, from: Vector3, to: Vector3, wide: float):
					var side := (to - from).cross(Vector3.UP).normalized() * wide * 0.5
					_quad(st, turn * (from - side), turn * (to - side), turn * (to + side), turn * (from + side), y)
				bar.call(trim, Vector3(0, 0, radius * 0.13), Vector3(0, 0, radius * 0.8), 0.24)
				_spark(lamps, turn * Vector3(0, 0, radius * 0.86), 0.62, y + 0.01)
				for g in [[0.3, 0.13], [0.46, 0.2], [0.62, 0.14]]:
					for s in [-1.0, 1.0]:
						var from := Vector3(0, 0, radius * float(g[0]))
						var to := from + Vector3(sin(PI / 3.0) * s, 0, cos(PI / 3.0)) * radius * float(g[1])
						bar.call(trim, from, to, 0.17)
						_spark(lamps, turn * to, 0.24, y + 0.01)
				# Its shadow, turned by half a step
				var half := Basis(Vector3.UP, (k + 0.5) * TAU / 6.0)
				for r in [0.36, 0.58, 0.78]:
					var u: Vector3 = half * Vector3(0, 0, radius * float(r))
					var o: Vector3 = half * Vector3(radius * 0.035 * (1.0 + float(r)), 0, 0)
					var up: Vector3 = half * Vector3(0, 0, radius * 0.07 * (1.0 + float(r)))
					_quad(deep, u - up, u + o, u + up, u - o, y)
			_ring(trim, radius * 0.115, radius * 0.135, 0.0, TAU, y)
			_spark(lamps, Vector3.ZERO, radius * 0.09, y + 0.01)
		"bolts":
			for k in 8:
				var a := (k + 0.5) * TAU / 8.0
				var from := inner + 1.6
				var last := Vector3(sin(a), 0, cos(a)) * from
				for m in range(1, 8):
					var far := lerpf(from, radius - 1.4, m / 7.0)
					var turn := a + (0.09 if m % 2 else -0.09) * rng.randf_range(0.6, 1.2) * (1.0 if m < 7 else 0.0)
					var p := Vector3(sin(turn), 0, cos(turn)) * far
					var s := (p - last).normalized().cross(Vector3.UP) * lerpf(0.26, 0.1, m / 7.0)
					_quad(trim, last - s * 1.2, last + s * 1.2, p + s, p - s, TOP + 0.01)
					last = p
				_spark(lamps, last, 0.34, TOP + 0.022)
		"atlas":
			# The dial of an astrolabe: a scale of degrees, two orbits with their planets, and eight charts of stars between them
			var mid := (inner + radius) * 0.5
			if inner < 1.0:
				for k in 16:
					var a := k * TAU / 16.0
					var far := (mid - 4.2) * (1.0 if k % 4 == 0 else (0.72 if k % 2 == 0 else 0.46))
					for s in [-1.0, 1.0]:
						_tri(trim if s > 0.0 else deep, Vector3.ZERO, Vector3(sin(a), 0, cos(a)) * far,
							Vector3(sin(a + s * TAU / 32.0), 0, cos(a + s * TAU / 32.0)) * far * 0.34, TOP + 0.012 + 0.002 * (k % 4))
			for g in [[mid - 3.3, 0.14], [mid + 3.3, 0.14], [radius - 1.6, 0.08]]:
				_ring(trim, g[0], g[0] + g[1], 0.0, TAU, TOP + 0.01)
			for k in 180:
				var a := k * TAU / 180.0
				var long := 0.85 if k % 15 == 0 else (0.5 if k % 5 == 0 else 0.26)
				_ring(trim, radius - 1.6 + 0.08, radius - 1.52 + long, a - 0.0016, a + 0.0016, TOP + 0.01)
			for k in 8:
				var a := (k + 0.5) * TAU / 8.0
				var at := Vector3(sin(a), 0, cos(a)) * mid
				_disc(deep, at, 2.75, TOP + 0.004)
				for g in [[2.75, 2.95], [2.3, 2.36]]:
					_disc_ring(trim, at, g[0], g[1], TOP + 0.012)
				var here := at + Vector3(rng.randf_range(-1.4, -0.6), 0, rng.randf_range(-1.5, 1.5))
				var turn := rng.randf() * TAU
				for q in 5 + k % 3:
					_spark(lamps, here, rng.randf_range(0.17, 0.32), TOP + 0.024)
					var next := here
					for go in 12:
						turn += rng.randf_range(-1.6, 1.6)
						next = here + Vector3(sin(turn), 0, cos(turn)) * rng.randf_range(0.85, 1.5)
						if next.distance_to(at) < 2.0:
							break
					if next.distance_to(at) >= 2.0:
						break
					var d := (next - here).normalized()
					var s := d.cross(Vector3.UP) * 0.03
					if q < 4 + k % 3:
						_quad(trim, here + d * 0.3 - s, here + d * 0.3 + s, next - d * 0.3 + s, next - d * 0.3 - s, TOP + 0.016)
					here = next
				var b := k * TAU / 8.0
				for g in [[mid - 3.23, 0.3 + 0.06 * (k % 3)], [mid + 3.37, 0.46 - 0.07 * (k % 4)]]:
					var p := Vector3(sin(b + g[1]), 0, cos(b + g[1])) * float(g[0])
					_disc(trim, p, g[1], TOP + 0.013)
		"launch":
			for g in [[radius * 0.3, 0.5], [radius * 0.62, 0.35]]:
				_ring(trim, g[0], g[0] + g[1], 0.0, TAU, TOP + 0.01)
			for k in 4:
				var a := k * TAU / 4.0 + PI * 0.25
				_ring(trim, radius * 0.3, radius * 0.62, a - 0.03, a + 0.03, TOP + 0.009)
			for k in 48:
				var a := k * TAU / 48.0
				if k % 2 == 0:
					_ring(trim, radius - 2.0, radius - 0.9, a, a + TAU / 48.0, TOP + 0.009)
	return _lay(parent, c, radius, [[pale, light], [deep, dark], [trim, bright], [lamps, Build.glow(lamp, 1.8)]])

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, y: float) -> void:
	var up := Vector3.UP * y
	if (b - a).cross(c - a).y > 0.0:
		var t := b
		b = c
		c = t
	for p in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p.x, p.z))
		st.add_vertex(p + up + (Vector3.UP * float(_rise.call(p.x, p.z)) if _rise.is_valid() else Vector3.ZERO))

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, y: float) -> void:
	_tri(st, a, b, c, y)
	_tri(st, a, c, d, y)

static func _ring(st: SurfaceTool, r0: float, r1: float, from: float, to: float, y: float) -> void:
	var n := maxi(1, int(ceil((to - from) * r1 / 1.3)))
	for k in n:
		var a := lerpf(from, to, float(k) / n)
		var b := lerpf(from, to, float(k + 1) / n)
		var u := Vector3(sin(a), 0, cos(a))
		var v := Vector3(sin(b), 0, cos(b))
		if r0 > 0.0:
			_quad(st, u * r0, u * r1, v * r1, v * r0, y)
		else:
			_tri(st, Vector3.ZERO, u * r1, v * r1, y)

static func _disc(st: SurfaceTool, at: Vector3, r: float, y: float) -> void:
	for k in 28:
		_tri(st, at, at + Vector3(sin(k * TAU / 28.0), 0, cos(k * TAU / 28.0)) * r,
			at + Vector3(sin((k + 1) * TAU / 28.0), 0, cos((k + 1) * TAU / 28.0)) * r, y)

static func _disc_ring(st: SurfaceTool, at: Vector3, r0: float, r1: float, y: float) -> void:
	for k in 40:
		var u := Vector3(sin(k * TAU / 40.0), 0, cos(k * TAU / 40.0))
		var v := Vector3(sin((k + 1) * TAU / 40.0), 0, cos((k + 1) * TAU / 40.0))
		_quad(st, at + u * r0, at + u * r1, at + v * r1, at + v * r0, y)

static func _spark(st: SurfaceTool, at: Vector3, r: float, y: float) -> void:
	for k in 8:
		var a := k * TAU / 8.0
		var u := Vector3(sin(a), 0, cos(a)) * (r if k % 2 == 0 else r * 0.42)
		var v := Vector3(sin(a + TAU / 8.0), 0, cos(a + TAU / 8.0)) * (r if k % 2 == 1 else r * 0.42)
		_tri(st, at, at + u, at + v, y)
