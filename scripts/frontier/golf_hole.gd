class_name GolfHole
extends Node3D
## One hole of crazy golf: a strip of felt along a line of points with a kerb all round it, a tee at one end and a cup at the other.

signal won(strokes: int)

var pts: Array = []              # Vector3s in the world, the height of the felt at each
var width := 4.6
var ball: GolfBall
var number := 1
var par := 3
var flag: Node3D
var _flat: Array = []            # the same points from above
var _body: StaticBody3D

static func make(parent: Node3D, p_number: int, p_par: int, points: Array, w: float, felt: Color, done := false) -> GolfHole:
	var h := GolfHole.new()
	h.pts = points
	h.width = w
	h.number = p_number
	h.par = p_par
	parent.add_child(h)
	for q in points:
		h._flat.append(Vector2(q.x, q.z))
	h._lay(felt)
	h._cup(done)
	if not done:
		h._ball()
	return h

func off_line(q: Vector2) -> float:
	var best := 1e9
	for i in _flat.size() - 1:
		var a: Vector2 = _flat[i]
		var ab: Vector2 = _flat[i + 1] - a
		best = minf(best, q.distance_to(a + ab * clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)))
	return best

func height_near(q: Vector2) -> float:
	var best := 1e9
	var h := 0.0
	for i in _flat.size() - 1:
		var a: Vector2 = _flat[i]
		var ab: Vector2 = _flat[i + 1] - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d := q.distance_to(a + ab * t)
		if d < best:
			best = d
			h = lerpf(pts[i].y, pts[i + 1].y, t)
	return h

func on_felt(at: Vector3) -> bool:
	var q := Vector2(at.x, at.z)
	return off_line(q) < width * 0.5 + 0.7 and at.y > height_near(q) - 0.6

func _lay(tint: Color) -> void:
	var felt := Build.mat(tint, 0.98, 0.0, 0.0, "cloth")
	var under := Build.mat(Color(0.93, 0.88, 0.78), 0.8)
	_body = StaticBody3D.new()
	add_child(_body)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.35
	_body.physics_material_override = pm
	for i in pts.size():
		var c: Vector3 = pts[i]
		var turns: bool = i > 0 and i < pts.size() - 1 and absf((_flat[i] - _flat[i - 1] as Vector2).normalized().cross((_flat[i + 1] - _flat[i] as Vector2).normalized())) > 0.02
		if i == 0 or i == pts.size() - 1 or turns:
			Build.cyl(self, width * 0.5, 0.36, felt, c - Vector3.UP * 0.18, Vector3.ZERO, -1.0, 36)
			Build.cyl(self, width * 0.5 + 0.22, 0.9, under, c - Vector3.UP * 0.62, Vector3.ZERO, -1.0, 36)
			Build.collider_cyl(_body, width * 0.5, 0.6, c - Vector3.UP * 0.3)
		if i == 0:
			continue
		var a: Vector3 = pts[i - 1]
		var d := c - a
		var b := Basis.looking_at(d.normalized(), Vector3.UP)
		var mid := (a + c) * 0.5
		for k in [[Vector3(width, 0.36, d.length() + 0.04), 0.18, felt], [Vector3(width + 0.44, 0.9, d.length() + 0.02), 0.64, under]]:
			var mi := Build.box(self, k[0], k[2], mid)
			mi.global_transform = Transform3D(b, mid - b.y * float(k[1]) - Vector3.UP * (0.004 if k[2] == felt else 0.0))
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(width, 0.6, d.length())
		cs.shape = bx
		_body.add_child(cs)
		cs.global_transform = Transform3D(b, mid - b.y * 0.3)
	# The kerb: every bit of the outline of the whole shape
	var spots := []
	var red := []
	var r := width * 0.5
	var n := 0
	var put := func(q: Vector2, along: Vector2, long: float):
		if off_line(q) < r - 0.03:
			return
		var y := height_near(q)
		var e := q + along * 0.4
		var f := Vector3(along.x, clampf((height_near(e) - y) / 0.4, -0.7, 0.7), along.y).normalized()
		var side := f.cross(Vector3.UP).normalized()
		var bb := Basis(side, side.cross(f), -f)
		var out := side * (0.14 if off_line(q + Vector2(side.x, side.z) * 0.2) > off_line(q) else -0.14)
		var t := Transform3D(bb * Basis.from_scale(Vector3(0.28, 0.62, long)), Vector3(q.x, y + 0.13, q.y) + out)
		(red if int(Vector2(q.x, q.y).length() * 0.9) % 2 == 0 else spots).append(t)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.28, 1.0, long)
		cs.shape = bx
		_body.add_child(cs)
		cs.global_transform = Transform3D(bb, Vector3(q.x, y + 0.02, q.y) + out)
	for i in _flat.size() - 1:
		var a: Vector2 = _flat[i]
		var b: Vector2 = _flat[i + 1]
		var f := (b - a).normalized()
		var s := f.orthogonal()
		n = maxi(1, int(ceil(a.distance_to(b) / 0.9)))
		for k in n:
			var m := a.lerp(b, (k + 0.5) / n)
			for e in [-1.0, 1.0]:
				put.call(m + s * r * e, f, a.distance_to(b) / n + 0.02)
	for i in _flat.size():
		n = int(ceil(TAU * r / 0.75))
		for k in n:
			var a := (k + 0.5) * TAU / n
			put.call(_flat[i] + Vector2(cos(a), sin(a)) * r, Vector2(-sin(a), cos(a)), TAU * r / n + 0.1)
	Timber._shapes()
	Timber._batch(self, Timber._plank, spots, Build.mat(Color(0.95, 0.92, 0.85), 0.6))
	Timber._batch(self, Timber._plank, red, Build.mat(Color(0.85, 0.22, 0.2), 0.6))
	# A way up on to it for Jax
	var t0: Vector3 = pts[0]
	Build.cyl(self, 0.7, 0.05, Build.mat(Color(0.95, 0.92, 0.85), 0.8), t0 + Vector3.UP * 0.02, Vector3.ZERO, -1.0, 24)

func _cup(done: bool) -> void:
	var c: Vector3 = pts[-1]
	Build.cyl(self, 0.62, 0.05, Build.mat(Color(0.04, 0.04, 0.05), 1.0), c + Vector3.UP * 0.015, Vector3.ZERO, -1.0, 24)
	Build.torus(self, 0.6, 0.72, Build.mat(Color(0.95, 0.92, 0.85), 0.4), c + Vector3.UP * 0.02)
	flag = Node3D.new()
	add_child(flag)
	flag.global_position = c
	Build.cyl(flag, 0.05, 4.2, Build.mat(Color(0.95, 0.92, 0.85), 0.5), Vector3(0, 2.1, 0), Vector3.ZERO, -1.0, 8)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 4.1, 0), Vector3(1.5, 3.65, 0), Vector3(0, 3.2, 0)]:
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.8, 0.3) if done else Color(0.9, 0.25, 0.22)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	flag.add_child(mi)
	Build.label(flag, str(number), Vector3(0, 5.0, 0), Color(1.0, 0.95, 0.8), 90)

func _ball() -> void:
	ball = GolfBall.make(self, pts[0] + Vector3.UP * (GolfBall.R + 0.02), pts[-1],
		[Color(0.97, 0.96, 0.92), Color(1.0, 0.55, 0.4), Color(0.5, 0.8, 1.0), Color(1.0, 0.85, 0.35), Color(0.7, 0.95, 0.55),
		Color(0.95, 0.6, 0.9)][(number - 1) % 6])
	ball.on_course = on_felt
	ball.struck.connect(func(): Game.notify.emit("Hole %d: %s   (par %d)" % [number, "1 stroke" if ball.strokes == 1 else "%d strokes" % ball.strokes, par], Color(1.0, 0.95, 0.75)))
	ball.holed.connect(func():
		(flag.get_child(1) as MeshInstance3D).material_override.albedo_color = Color(1.0, 0.8, 0.3)
		won.emit(ball.strokes))
