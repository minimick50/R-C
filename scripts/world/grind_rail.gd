class_name GrindRail
extends Node3D
## A rail that Jax can ride once he has the Spark Boots: jump onto it and he sticks, slides along it, hops over what is in the
## way, and leaps across to a rail beside it. The riding itself is in player.gd; this is the shape, the look and the obstacles.

const BAR := 0.13

var curve := Curve3D.new()
var length := 0.0
var loop := false
var speed := 18.0
var color := Color(0.35, 0.9, 1.0)
var blocks: Array = []        # [distance along, node, still standing]
var landing := Vector3.INF    # where the end of the rail throws you, if anywhere
var enabled := true
var free := false             # anyone can ride it: a vine or a rope, no spark boots needed
static var free_ones := 0

## points are in world space. opts: loop, speed, color, track (sleepers and side rails, like a coaster), posts, landing.
static func make(parent: Node3D, points: Array, opts := {}) -> GrindRail:
	var r := GrindRail.new()
	parent.add_child(r)
	r.global_transform = Transform3D.IDENTITY
	r.loop = opts.get("loop", false)
	r.speed = opts.get("speed", 18.0)
	r.color = opts.get("color", r.color)
	r.landing = opts.get("landing", Vector3.INF)
	r.free = opts.get("free", false)
	if r.free:
		free_ones += 1
		r.tree_exited.connect(func(): free_ones -= 1)
	r.add_to_group("grind_rail")
	var n := points.size()
	r.curve.bake_interval = 0.4
	for i in n:
		var a: Vector3 = points[(i - 1 + n) % n] if r.loop else points[maxi(i - 1, 0)]
		var b: Vector3 = points[(i + 1) % n] if r.loop else points[mini(i + 1, n - 1)]
		var t := (b - a) / 6.0
		r.curve.add_point(points[i], -t, t)
	if r.loop:
		var t := ((points[1] as Vector3) - (points[n - 1] as Vector3)) / 6.0
		r.curve.add_point(points[0], -t, t)
	r.length = r.curve.get_baked_length()
	r._build(opts)
	return r

func at(s: float) -> Vector3:
	return curve.sample_baked(fposmod(s, length) if loop else clampf(s, 0.0, length), true)

func along(s: float) -> Vector3:
	var d := at(s + 0.4) - at(s - 0.4)
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD

func nearest(p: Vector3) -> float:
	return curve.get_closest_offset(p)

func ends_at(s: float) -> bool:
	return not loop and (s <= 0.0 or s >= length)

## Something to jump over: a striped barrier across the rail at this distance.
func add_block(s: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var p := at(s)
	var d := along(s)
	n.global_position = p
	n.look_at(p + Vector3(d.x, 0, d.z), Vector3.UP)
	Build.box(n, Vector3(2.2, 0.5, 0.25), Build.mat(Color(0.95, 0.93, 0.86), 0.4), Vector3(0, 0.55, 0))
	for k in 4:
		Build.box(n, Vector3(0.28, 0.52, 0.27), Build.mat(Color(0.86, 0.16, 0.2), 0.4), Vector3(-0.8 + k * 0.54, 0.55, 0), Vector3(0, 0, 0))
	for x in [-1.0, 1.0]:
		var l := Build.sphere(n, 0.13, Build.glow(Color(1.0, 0.4, 0.3), 4.0), Vector3(x, 0.92, 0), Vector3.ONE, 10)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blocks.append([s, n, true])

func break_block(b: Array) -> void:
	b[2] = false
	var n: Node3D = b[1]
	FX.debris(n.global_position + Vector3.UP * 0.6, Color(0.9, 0.3, 0.3), 12, 7.0, 0.2)
	n.visible = false
	get_tree().create_timer(6.0, false).timeout.connect(func():
		if is_instance_valid(n):
			n.visible = true
			b[2] = true)

func _tube(st: SurfaceTool, off: Vector2, r: float, step: float) -> void:
	var sides := 7
	var count := int(length / step)
	var rows := []
	for i in count + 1:
		var s := length * i / count
		var d := along(s)
		var x := d.cross(Vector3.UP).normalized()
		var y := x.cross(d).normalized()
		var c := at(s) + x * off.x + y * off.y
		var row := []
		for k in sides:
			var a := k * TAU / sides
			var o := x * cos(a) + y * sin(a)
			row.append([c + o * r, o])
		rows.append(row)
	for i in count:
		for k in sides:
			var q := [rows[i][k], rows[i][(k + 1) % sides], rows[i + 1][(k + 1) % sides], rows[i + 1][k]]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[j][1])
				st.add_vertex(q[j][0])

func _mesh(mat: Material, tubes: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tubes:
		_tube(st, t[0], t[1], 0.9)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.set_meta("no_detail", true)
	add_child(mi)
	return mi

func _build(opts: Dictionary) -> void:
	var steel := Build.mat(opts.get("bar", Color(0.86, 0.88, 0.95)), 0.32 if not free else 0.9, 0.35 if not free else 0.0)
	_mesh(steel, [[Vector2(0, -0.13), BAR]])
	var g := _mesh(Build.glow(color, 2.2), [[Vector2(0, -0.31), 0.045]])
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if opts.get("track", false):
		_mesh(Build.mat(opts.get("paint", Color(0.88, 0.2, 0.26)), 0.35, 0.2),
			[[Vector2(0.8, -0.32), 0.11], [Vector2(-0.8, -0.32), 0.11], [Vector2(0, -0.85), 0.2]])
		# Sleepers, as one batch
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = Vector3(1.7, 0.1, 0.24)
		mm.mesh = bm
		mm.instance_count = int(length / 1.7)
		for i in mm.instance_count:
			var s := (i + 0.5) * 1.7
			var d := along(s)
			mm.set_instance_transform(i, Transform3D(Basis.looking_at(d, Vector3.UP), at(s) - Vector3(0, 0.36, 0)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Build.mat(Color(0.95, 0.92, 0.84), 0.5)
		add_child(mi)
	if opts.get("posts", true):
		var paint := Build.mat(opts.get("paint", Color(0.88, 0.2, 0.26)), 0.4, 0.2)
		var body := StaticBody3D.new()
		add_child(body)
		var s := 6.0
		while s < length - 3.0:
			var p := at(s)
			var ground := Terrain.height_at(p.x, p.z)
			var h := p.y - ground
			if h > 1.0 and h < 60.0 and ground > -40.0:
				Build.cyl(self, 0.22, h - 0.4, paint, Vector3(p.x, ground + h * 0.5 - 0.4, p.z), Vector3.ZERO, 0.17, 10)
				Build.cyl(self, 0.55, 0.3, Build.mat(Color(0.6, 0.58, 0.62), 0.8), Vector3(p.x, ground + 0.1, p.z), Vector3.ZERO, 0.45, 12)
				Build.collider_cyl(body, 0.24, h - 0.6, Vector3(p.x, ground + h * 0.5 - 0.5, p.z))
			s += float(opts.get("gap", 15.0))
