class_name StarFloor
## A round floor of cut stone with the sky let into it: rings of slabs, brass between them, and constellations of small lamps.
## Two or three meshes in all, however big it is. It has no collider: the ground under it does that.

const TOP := 0.045

static func make(parent: Node3D, c: Vector3, radius: float, light: Material, dark: Material, brass: Material, star: Color, salt := 7) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var pale := SurfaceTool.new()
	var deep := SurfaceTool.new()
	var gold := SurfaceTool.new()
	var lamps := SurfaceTool.new()
	for st in [pale, deep, gold, lamps]:
		(st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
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
				var t := rng.randf() * TAU
				_spark(lamps, Vector3(sin(t), 0, cos(t)) * rng.randf_range(a + 0.3, b - 0.3), rng.randf_range(0.04, 0.17), TOP + 0.03)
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
			_spark(lamps, here, rng.randf_range(0.26, 0.5), TOP + 0.03)
			if k > 0:
				var d := (here - last).normalized()
				var s := d.cross(Vector3.UP) * 0.075
				_quad(gold, last + d * 0.4 - s, last + d * 0.4 + s, here - d * 0.4 + s, here - d * 0.4 - s, TOP + 0.02)
			last = here
			turn += rng.randf_range(-1.1, 1.1)
			here += Vector3(sin(turn), 0, cos(turn)) * rng.randf_range(1.8, 3.4)
	var mesh := ArrayMesh.new()
	for g in [[pale, light], [deep, dark], [gold, brass], [lamps, Build.glow(star, 1.8)]]:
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
	return m

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, y: float) -> void:
	var up := Vector3.UP * y
	if (b - a).cross(c - a).y > 0.0:
		var t := b
		b = c
		c = t
	for p in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p.x, p.z))
		st.add_vertex(p + up)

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

static func _spark(st: SurfaceTool, at: Vector3, r: float, y: float) -> void:
	for k in 8:
		var a := k * TAU / 8.0
		var u := Vector3(sin(a), 0, cos(a)) * (r if k % 2 == 0 else r * 0.42)
		var v := Vector3(sin(a + TAU / 8.0), 0, cos(a + TAU / 8.0)) * (r if k % 2 == 1 else r * 0.42)
		_tri(st, at, at + u, at + v, y)
