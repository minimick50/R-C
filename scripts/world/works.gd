class_name Works
## Heavy plant that the Krell lay down in a hurry, worked out in code: piers of steel plate, and pipelines that follow the ground on legs.

static func _tone(k: int) -> Material:
	return Build.mat([Color(0.36, 0.38, 0.43), Color(0.31, 0.33, 0.38), Color(0.41, 0.41, 0.44)][k % 3], 0.55, 0.5, 0.0, "plates")

static func _paint() -> Material:
	return Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.3, 0.0, "paint")

static func _dark() -> Material:
	return Build.mat(Color(0.12, 0.12, 0.14), 0.55, 0.5)

## A pier from one place to another, its top at `y`: plates on beams, a striped kerb, bollards, and lamps down one side.
static func pier(parent: Node3D, from: Vector2, to: Vector2, y: float, wide := 4.0, deep := 5.0) -> StaticBody3D:
	var long := from.distance_to(to)
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.position = Vector3((from.x + to.x) * 0.5, y, (from.y + to.y) * 0.5)
	b.rotation.y = atan2(to.x - from.x, to.y - from.y)
	Build.collider_box(b, Vector3(wide, 0.5, long), Vector3(0, -0.25, 0))
	var rows := int(round(long / 2.8))
	var step := long / rows
	for i in rows:
		var z := -long * 0.5 + (i + 0.5) * step
		for k in 2:
			Build.box(b, Vector3(wide * 0.5 - 0.34, 0.12, step - 0.07), _tone(i * 2 + k * 5 + i / 3), Vector3((k - 0.5) * (wide * 0.5 - 0.26), -0.06, z))
		for s in [-1.0, 1.0]:
			Build.box(b, Vector3(0.24, 0.24, step * 0.5 - 0.03), _paint(), Vector3(s * (wide * 0.5 - 0.12), 0.05, z - step * 0.25))
			Build.box(b, Vector3(0.24, 0.24, step * 0.5 - 0.03), _dark(), Vector3(s * (wide * 0.5 - 0.12), 0.05, z + step * 0.25))
	for x in [-wide * 0.36, wide * 0.36]:
		Build.box(b, Vector3(0.3, 0.46, long), _dark(), Vector3(x, -0.36, 0))
	var legs := int(long / 7.0) + 1
	for i in legs:
		var z := -long * 0.5 + 0.8 + i * (long - 1.6) / (legs - 1)
		Build.box(b, Vector3(wide + 0.5, 0.36, 0.42), _dark(), Vector3(0, -0.72, z))
		for s in [-1.0, 1.0]:
			Build.cyl(b, 0.24, deep, _tone(1), Vector3(s * (wide * 0.5 + 0.02), -0.6 - deep * 0.5, z), Vector3.ZERO, -1.0, 14)
			Build.torus(b, 0.23, 0.34, _paint(), Vector3(s * (wide * 0.5 + 0.02), -1.25, z))
			if i % 2 == 1:
				Build.cyl(b, 0.17, 0.42, _dark(), Vector3(s * (wide * 0.5 - 0.5), 0.2, z), Vector3.ZERO, 0.13, 14)
				Build.cyl(b, 0.27, 0.12, _dark(), Vector3(s * (wide * 0.5 - 0.5), 0.45, z), Vector3.ZERO, 0.22, 14)
			else:
				Build.torus(b, 0.2, 0.52, Build.mat(Color(0.07, 0.07, 0.08), 0.9, 0.0, 0.0, "rubber"),
					Vector3(s * (wide * 0.5 + 0.18), -0.5, z + 0.9), Vector3(0, 0, 90))
		if i % 2 == 0 and i > 0:
			Build.cyl(b, 0.05, 2.6, _dark(), Vector3(-wide * 0.5 + 0.14, 1.3, z), Vector3.ZERO, 0.04, 10)
			Build.box(b, Vector3(0.6, 0.08, 0.16), _dark(), Vector3(-wide * 0.5 + 0.4, 2.6, z))
			Build.box(b, Vector3(0.34, 0.06, 0.13), Build.glow(Color(1.0, 0.82, 0.5), 3.0), Vector3(-wide * 0.5 + 0.5, 2.54, z))
	return b

## A pipeline through `pts`, on legs, a step off the ground. `over` says how much higher it has to go at a place, to clear a road. Some lengths
## of it are glass, with the light showing.
static func pipeline(parent: Node3D, pts: Array, ground: Callable, r: float, light: Color, over := Callable()) -> void:
	var line: Array[Vector3] = []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(1, int(round(a.distance_to(b) / 5.0)))
		for k in n + (1 if i == pts.size() - 2 else 0):
			var q := a.lerp(b, float(k) / n)
			line.append(Vector3(q.x, float(ground.call(q.x, q.y)) + r + 0.65 + (float(over.call(q)) if over.is_valid() else 0.0), q.y))
	# No sharper than the ground needs it to be
	for go in 2:
		for i in range(1, line.size() - 1):
			line[i].y = maxf(line[i].y, (line[i - 1].y + line[i + 1].y) * 0.5)
	var body := StaticBody3D.new()
	parent.add_child(body)
	for i in line.size():
		var at := line[i]
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var yaw := rad_to_deg(atan2(way.x, way.z))
		var foot: float = ground.call(at.x, at.z)
		Build.box(body, Vector3(r * 3.0, 0.18, 0.6), _dark(), Vector3(at.x, foot + 0.05, at.z), Vector3(0, yaw, 0))
		for s: float in [-1.0, 1.0]:
			var side := Vector3(way.z, 0, -way.x).normalized() * s
			var top := at + side * r * 0.75 - Vector3(0, r * 0.4, 0)
			var low := Vector3(at.x, foot, at.z) + side * r * 1.25
			_strut(body, low, top, 0.09, _paint())
		_turned(Build.cyl(body, r * 1.28, 0.3, _dark(), at, Vector3.ZERO, -1.0, 20), way)
		_turned(Build.torus(body, r * 1.02, r * 1.2, _paint(), at), way)
		if i % 4 == 2:
			Build.cyl(body, 0.06, 0.7, _dark(), at + Vector3(0, r + 0.3, 0), Vector3.ZERO, -1.0, 8)
			Build.torus(body, 0.24, 0.33, Build.mat(Color(0.8, 0.2, 0.16), 0.45, 0.2), at + Vector3(0, r + 0.66, 0))
		if i == line.size() - 1:
			continue
		var next := line[i + 1]
		var go := next - at
		if i % 3 == 1:
			_turned(Build.cyl(body, r * 0.6, go.length(), Build.glow(light, 1.6), (at + next) * 0.5, Vector3.ZERO, -1.0, 14), go)
			_turned(Build.cyl(body, r * 0.93, go.length(), Build.plain(Color(light.lerp(Color.WHITE, 0.5), 0.3), 0.08, 0.1),
				(at + next) * 0.5, Vector3.ZERO, -1.0, 20), go)
			for k in 3:
				_turned(Build.torus(body, r * 0.9, r * 1.02, _dark(), at.lerp(next, (k + 1) / 4.0)), go)
		else:
			_turned(Build.cyl(body, r, go.length(), _tone(i), (at + next) * 0.5, Vector3.ZERO, -1.0, 20), go)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(r * 1.9, r * 1.9, go.length())
		cs.shape = box
		body.add_child(cs)
		cs.transform = Transform3D(Basis.looking_at(go.normalized()), (at + next) * 0.5)

static var _flag: ArrayMesh

## A company flag on a pole, blown out to one `side` and rather the worse for the weather.
static func banner(parent: Node3D, pos: Vector3, side: float, yaw := 0.0) -> void:
	var n := Build.pivot(parent, pos, Vector3(0, yaw, 0))
	Build.cyl(n, 0.42, 0.3, _dark(), Vector3(0, 0.1, 0), Vector3.ZERO, 0.34, 16)
	Build.cyl(n, 0.1, 5.6, _tone(1), Vector3(0, 2.8, 0), Vector3.ZERO, 0.07, 12)
	Build.sphere(n, 0.15, _paint(), Vector3(0, 5.68, 0), Vector3.ONE, 12)
	_strut(n, Vector3(0, 5.15, 0), Vector3(1.75 * side, 5.28, 0), 0.05, _dark())
	if _flag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var quad := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
		for i in 280:
			for back in 2:
				for t in 6:
					var q: Vector2 = quad[5 - t if back else t] + Vector2(i % 14, i / 14)
					var u := q.x / 14.0
					var v := q.y / 20.0
					var torn := 0.14 * absf(sin(u * 17.0)) * smoothstep(0.7, 1.0, v) + 0.1 * u * v
					# Black at the hem and down the middle, where the badge is
					var d := Vector2((u - 0.5) * 1.6, (v - 0.4) * 2.7)
					var hex := maxf(absf(d.x), absf(d.x) * 0.5 + absf(d.y) * 0.866)
					var ink := 1.0 if (hex < 0.52 and hex > 0.36) or (hex < 0.2) or v > 0.86 and v < 0.93 else 0.0
					st.set_color(Color(1.0 - 0.35 * absf(sin(u * 6.0 + v * 2.0)), 0.0, ink))
					st.add_vertex(Vector3(0.1 + u * 1.6, 5.12 + u * 0.12 - v * (2.7 - torn), 0.13 * sin(u * 6.0 + v * 2.0) * (0.4 + v) - back * 0.015))
		st.generate_normals()
		st.index()
		_flag = st.commit()
	var cloth := Surf.make("cloth", Color(0.93, 0.68, 0.14), 0.9, 0.0, {"tint2": Color(0.1, 0.09, 0.1), "model": true})
	Build.mesh(n, _flag, cloth).scale.x = side

static func _turned(m: MeshInstance3D, way: Vector3) -> void:
	m.basis = Basis(Quaternion(Vector3.UP, way.normalized()))

static func _strut(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	_turned(Build.cyl(parent, r, a.distance_to(b), mat, (a + b) * 0.5, Vector3.ZERO, -1.0, 8), b - a)

## The lip of a drop, where the squares of the ground would show: worn stone from the grass out to the edge and down the face of it. `line`
## gives the edge at each step, as [where on the ground, which way is out over the drop]. Solid, so that nobody falls through what they can see.
static func bank(parent: Node3D, line: Array, colour: Color, kind: String, salt := 1) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = salt
	noise.frequency = 0.22
	# How far back from the edge, how high, and how open to the sky and how worn it is there
	const ROWS := [[5.4, -0.55, 0.8, 0.0], [3.7, -0.02, 0.95, 0.15], [1.3, 0.05, 1.0, 0.35], [0.25, 0.03, 1.0, 0.85],
		[-0.05, -0.3, 0.8, 0.8], [-0.2, -1.1, 0.6, 0.15],
		[0.15, -1.35, 0.35, 0.0], [-0.1, -2.6, 0.5, 0.25], [0.35, -5.0, 0.25, 0.0], [-0.2, -9.0, 0.15, 0.1]]
	var body := StaticBody3D.new()
	parent.add_child(body)
	var stone := Surf.make(kind, colour, 0.9, 0.0, {"model": true, "dress": 1.0, "rim": 0.1})
	var per := 24
	var from := 0
	while from < line.size() - 1:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var to := mini(from + per, line.size() - 1)
		var rows := []
		for k in range(from, to + 1):
			var at: Vector3 = line[k][0]
			var out: Vector3 = line[k][1]
			var row := []
			for q: Array in ROWS:
				# Every few steps a stone sticks out, or has gone
				var push := noise.get_noise_2d(at.x * 1.7 + at.z, float(q[1]) * 3.0) * (0.5 if q[1] < 0.02 else 0.22)
				var up := noise.get_noise_2d(at.x + 90.0, at.z * 1.3 + float(q[0]) * 2.0) * (0.14 if q[1] > -0.4 else 0.4)
				row.append([at + out * (push - float(q[0])) + Vector3(0, float(q[1]) + up, 0), Color(q[2], q[3], 0.0)])
			rows.append(row)
		st.set_smooth_group(-1)
		for k in rows.size() - 1:
			for q in ROWS.size() - 1:
				var f := [rows[k][q], rows[k + 1][q], rows[k + 1][q + 1], rows[k][q + 1]]
				var n: Vector3 = ((f[1][0] as Vector3) - (f[0][0] as Vector3)).cross((f[3][0] as Vector3) - (f[0][0] as Vector3))
				var open_: Vector3 = Vector3.UP * 0.6 + (line[from + k][1] as Vector3)
				for v in ([0, 2, 1, 0, 3, 2] if n.dot(open_) > 0.0 else [0, 1, 2, 0, 2, 3]):
					st.set_color(f[v][1])
					st.add_vertex(f[v][0])
		st.generate_normals()
		var m := Build.mesh(body, st.commit(), stone)
		var cs := CollisionShape3D.new()
		cs.shape = m.mesh.create_trimesh_shape()
		(cs.shape as ConcavePolygonShape3D).backface_collision = true
		body.add_child(cs)
		from = to
