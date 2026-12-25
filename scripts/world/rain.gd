class_name Rain
extends Node3D
## Rain or snow about the camera, drawn by shaders/rain.gdshader and snow.gdshader. What is kept here is how high the first thing is that it meets,
## for every square metre around: so it is dry under a roof, and drops splash on the roof.

const GRID := 40
var emitting := true: set = _set_emitting
var _tops := PackedFloat32Array()
var _whose := PackedVector2Array()    # which square metre of the world each entry is for just now
var _img: Image
var _tex: ImageTexture
var _next := 0

static func create(w: Node3D, streaks := 3200, splashes := 2400) -> Rain:
	var r := _begin(w, "Rain")
	r._many(_sheet(), streaks, preload("res://shaders/rain.gdshader"), "lands", false)
	r._many(_drop(), splashes, preload("res://shaders/rain.gdshader"), "lands", true)
	return r

## Flakes swirling down, and loose snow blown along the ground.
static func snow(w: Node3D, flakes := 5200, wisps := 260) -> Rain:
	var r := _begin(w, "Snow")
	r._many(_sheet(), flakes, preload("res://shaders/snow.gdshader"), "blows", false)
	r._many(_sheet(), wisps, preload("res://shaders/snow.gdshader"), "blows", true)
	return r

static func _begin(w: Node3D, called: String) -> Rain:
	var r := Rain.new()
	r.name = called
	w.add_child(r)
	r._tops.resize(GRID * GRID)
	r._tops.fill(-1000.0)
	r._whose.resize(GRID * GRID)
	r._whose.fill(Vector2.INF)
	r._img = Image.create(GRID, GRID, false, Image.FORMAT_RF)
	r._tex = ImageTexture.create_from_image(r._img)
	return r

static func _sheet() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	return q

func _many(mesh: Mesh, n: int, shader: Shader, what: String, on: bool) -> void:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(what, on)
	m.set_shader_parameter("tops", _tex)
	m.set_shader_parameter("grid", float(GRID))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D())
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(mi)

## A ring lying down and a crown standing up, told apart by UV2.
static func _drop() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			st.set_uv(Vector2(c[0], c[1]))
			st.set_uv2(Vector2(k, 0))
			st.add_vertex(Vector3(c[0] - 0.5, 0, c[1] - 0.5) * 2.0 if k == 0 else Vector3((c[0] - 0.5) * 2.0, 0.5 - c[1], 0))
	return st.commit()

func _set_emitting(on: bool) -> void:
	emitting = on
	visible = on
	set_process(on)

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var space := get_world_3d().direct_space_state
	var rays := 0
	var changed := false
	for k in 400:
		var i := _next
		_next = (_next + 1) % (GRID * GRID)
		var x := i % GRID
		var z := i / GRID
		# The one square metre near the camera that this entry stands for
		var c := Vector2(at.x + wrapf(x + 0.5 - at.x, -GRID * 0.5, GRID * 0.5),
			at.z + wrapf(z + 0.5 - at.z, -GRID * 0.5, GRID * 0.5)).snapped(Vector2(0.5, 0.5))
		if _whose[i] == c:
			continue
		_whose[i] = c
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, at.y + 45.0, c.y), Vector3(c.x, at.y - 60.0, c.y), 1))
		_tops[i] = hit["position"].y if not hit.is_empty() else -1000.0
		changed = true
		rays += 1
		if rays >= 60:
			break
	if changed:
		_img.set_data(GRID, GRID, false, Image.FORMAT_RF, _tops.to_byte_array())
		_tex.update(_img)
