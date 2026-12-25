class_name FarWorld
extends MeshInstance3D
## A moon or a planet in the sky of a level: always lit from the side where that level's sun is, though never so far round that
## there would be nothing to see.

var _mats: Array[ShaderMaterial] = []
var _t := 0.0
var _was := Vector3.ZERO
var _sun: DirectionalLight3D

## how: bands, haze (0 at night to 1 by day), salt; ring [from, to] in radii with ring_tone and ring_strength; cracks.
static func giant(parent: Node3D, pos: Vector3, radius: float, a: Color, b: Color, tilt := Vector3.ZERO, how := {}) -> FarWorld:
	var f := _make(parent, pos, radius, a, b, how)
	f.rotation_degrees = tilt
	var m := f._mats[0]
	m.set_shader_parameter("bands", how.get("bands", 9.0))
	if how.has("ring"):
		var reach := Vector2(how["ring"][0], how["ring"][1])
		m.set_shader_parameter("ring", reach)
		var r := ShaderMaterial.new()
		r.shader = preload("res://shaders/planet_ring.gdshader")
		r.set_shader_parameter("tone", how.get("ring_tone", a.lightened(0.45)))
		r.set_shader_parameter("ring", reach)
		r.set_shader_parameter("strength", how.get("ring_strength", 0.8))
		r.render_priority = -99
		var plate := MeshInstance3D.new()
		plate.mesh = _annulus(reach)
		plate.material_override = r
		plate.scale = Vector3.ONE * radius
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(plate)
		f._mats.append(r)
	return f

static func moon(parent: Node3D, pos: Vector3, radius: float, a: Color, b: Color, how := {}) -> FarWorld:
	var f := _make(parent, pos, radius, a, b, how)
	f._mats[0].set_shader_parameter("rock", 1.0)
	f._mats[0].set_shader_parameter("cracks", how.get("cracks", 0.0))
	return f

static func _make(parent: Node3D, pos: Vector3, radius: float, a: Color, b: Color, how: Dictionary) -> FarWorld:
	var f := FarWorld.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 96
	ball.rings = 48
	f.mesh = ball
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/planet.gdshader")
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("haze", how.get("haze", 0.6))
	m.set_shader_parameter("salt", how.get("salt", float(int(pos.x) % 17) * 0.7))
	# Before anything else that can be seen through, the rings after the ball
	m.render_priority = -100
	f.material_override = m
	f._mats = [m]
	f.position = pos
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(f)
	return f

## How much of the sky lies before it, from now on.
func veil(haze: float) -> void:
	_mats[0].set_shader_parameter("haze", haze)

static func _annulus(reach: Vector2) -> ArrayMesh:
	var v := PackedVector3Array()
	var index := PackedInt32Array()
	for k in 129:
		var a := k * TAU / 128.0
		var u := Vector3(sin(a), 0, cos(a))
		# A little wider than it is: the shader draws the edge
		v.append(u * reach.x * 0.999)
		v.append(u * reach.y * 1.001)
		if k < 128:
			index.append_array([k * 2, k * 2 + 1, k * 2 + 3, k * 2, k * 2 + 3, k * 2 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	if not is_instance_valid(_sun):
		var scene := get_tree().current_scene if get_tree().current_scene else get_parent()
		for n in scene.find_children("*", "DirectionalLight3D", false, false):
			if n.name != "Bounce" and (_sun == null or n.light_energy > _sun.light_energy):
				_sun = n
	var here := -global_position.normalized()
	var way := ((_sun.global_basis.z if _sun else Vector3(0.6, 0.3, 0.7)) + here * 0.75).normalized()
	if way.distance_to(_was) > 0.002:
		_was = way
		for m in _mats:
			m.set_shader_parameter("light_dir", way)
