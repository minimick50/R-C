class_name Danger
## What warns him, the same in every fight: a circle that fills up until something lands in it, a wave to jump, a lane to get out of, and a
## beam. Each is one mesh and is thrown away by whoever asked for it.

const SHADER := preload("res://shaders/danger.gdshader")

static var _meshes := {}
static var _mats := {}

## Something lands at `at` in `time` seconds. With no time it only marks the place.
static func circle(parent: Node, at: Vector3, radius: float, color: Color, time := 0.0) -> MeshInstance3D:
	var m := _put(parent, "circle", 0, color, at)
	m.scale = Vector3(radius, 1.0, radius)
	_run(m, time)
	return m

## What is under a place: a floor, a step or a block, or the bare ground where there is nothing. A warning lies on that, and whatever falls lands on it.
static func under(who: Node3D, at: Vector3) -> Vector3:
	var ask := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN * 14.0, 1)
	var hit := who.get_world_3d().direct_space_state.intersect_ray(ask)
	return hit["position"] if not hit.is_empty() else Vector3(at.x, Terrain.height_at(at.x, at.z), at.z)

## A ring that whoever made it widens by setting its scale to (radius, height, radius).
static func wave(parent: Node, at: Vector3, color: Color) -> MeshInstance3D:
	return _put(parent, "wave", 1, color, at)

## How far a ring from `at` has to run before it has crossed the whole arena, since whoever made it need not stand in the middle.
static func reach(at: Vector3, middle: Vector3, radius: float) -> float:
	return radius + 2.0 + Vector2(at.x - middle.x, at.z - middle.z).length()

## From one place to another, `width` across.
static func lane(parent: Node, from: Vector3, to: Vector3, width: float, color: Color, time := 0.0) -> MeshInstance3D:
	var m := _put(parent, "lane", 2, color, (from + to) * 0.5)
	var way := to - from
	m.rotation.y = atan2(way.x, way.z)
	m.scale = Vector3(width * 0.5, 1.0, maxf(way.length(), 0.1) * 0.5)
	_run(m, time)
	return m

## A round beam, `long` metres of it along its own Z with a white-hot middle. live() says whether it burns or only shows where it will.
static func beam(parent: Node, long: float, thick: float, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _rod(thick * 0.5, long, 14)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("tint", color)
	parent.add_child(m)
	var core := MeshInstance3D.new()
	core.name = "Core"
	core.mesh = _rod(thick * 0.2, long, 8)
	core.material_override = Build.glow(color.lerp(Color(1, 1, 1), 0.75), 6.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(core)
	live(m, true)
	return m

static func live(m: MeshInstance3D, on: bool) -> void:
	var c: Color = m.get_meta("tint")
	m.material_override = Build.glow(Color(c, 0.62 if on else 0.22), 3.2 if on else 1.2)
	(m.get_node("Core") as MeshInstance3D).visible = on

static func _run(m: MeshInstance3D, time: float) -> void:
	if time > 0.0:
		m.create_tween().tween_method(func(k: float): m.set_instance_shader_parameter("fill", k), 0.02, 1.0, time)

static func _put(parent: Node, shape: String, kind: int, color: Color, at: Vector3) -> MeshInstance3D:
	var key := "%d%s" % [kind, color.to_html(false)]
	if not _mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("tint", Color(color, 1.0))
		mat.set_shader_parameter("kind", kind)
		mat.render_priority = 2
		_mats[key] = mat
	if not _meshes.has(shape):
		_meshes[shape] = _plate(shape)
	var m := MeshInstance3D.new()
	m.mesh = _meshes[shape]
	m.material_override = _mats[key]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	parent.add_child(m)
	return m

## One metre in every direction, with the curtain that stands on its edge.
static func _plate(shape: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(p: Vector3, up: float) -> void:
		st.set_uv2(Vector2(up, 0.0))
		st.add_vertex(p)
	var tall := 0.55 if shape != "wave" else 0.6
	if shape == "lane":
		for k in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			put.call(k, 0.0)
		for s in [-1.0, 1.0]:
			for k in [[-1.0, 0.0], [1.0, 0.0], [1.0, 1.0], [-1.0, 0.0], [1.0, 1.0], [-1.0, 1.0]]:
				put.call(Vector3(s, k[1] * tall, k[0]), maxf(k[1], 0.001))
		return st.commit()
	var n := 72
	for i in n:
		var a := Vector3(cos(i * TAU / n), 0, sin(i * TAU / n))
		var b := Vector3(cos((i + 1) * TAU / n), 0, sin((i + 1) * TAU / n))
		if shape == "circle":
			for p in [Vector3.ZERO, a, b]:
				put.call(p, 0.0)
		else:
			for p in [a * 0.4, a, b, a * 0.4, b, b * 0.4]:
				put.call(p, 0.0)
		var t := Vector3.UP * tall
		for p in [[a, 0.001], [b, 0.001], [b + t, 1.0], [a, 0.001], [b + t, 1.0], [a + t, 1.0]]:
			put.call(p[0], p[1])
	return st.commit()

static func _rod(r: float, long: float, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := long * 0.5
	for i in sides:
		var a := Vector3(cos(i * TAU / sides), sin(i * TAU / sides), 0) * r
		var b := Vector3(cos((i + 1) * TAU / sides), sin((i + 1) * TAU / sides), 0) * r
		var e := Vector3(0, 0, h)
		for p in [a - e, a + e, b + e, a - e, b + e, b - e, a + e, e, b + e, a - e, b - e, -e]:
			st.set_normal(Vector3(p.x, p.y, 0).normalized() if Vector2(p.x, p.y).length() > 0.0001 else Vector3(0, 0, signf(p.z)))
			st.add_vertex(p)
	return st.commit()
