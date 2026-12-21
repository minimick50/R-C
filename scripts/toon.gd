extends RefCounted
## Helpers for building cel-shaded meshes out of primitives.

const TOON_SHADER = preload("res://shaders/toon.gdshader")
const OUTLINE_SHADER = preload("res://shaders/outline.gdshader")

static var _cache := {}


static func mat(color: Color, outline := true, width := 0.035, emission := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [color, outline, width, emission]
	if _cache.has(key):
		return _cache[key]
	var m := mat_unique(color, outline, width, emission)
	_cache[key] = m
	return m


static func mat_unique(color: Color, outline := true, width := 0.035, emission := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("emission_color", emission)
	if outline:
		var o := ShaderMaterial.new()
		o.shader = OUTLINE_SHADER
		o.set_shader_parameter("thickness", width)
		m.next_pass = o
	return m


static func add(parent: Node, m: Mesh, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE, outline := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(color, outline)
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	# Small details stop drawing far away; big shapes stay visible across the sea.
	var extent := m.get_aabb().size.length() * maxf(absf(scl.x), maxf(absf(scl.y), absf(scl.z)))
	mi.visibility_range_end = clampf(extent * 70.0, 110.0, 650.0)
	mi.visibility_range_end_margin = 8.0
	mi.set_meta("vr", mi.visibility_range_end)
	mi.add_to_group("vr")
	if extent < 0.7:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func sphere(r: float, segments := 16, rings := 8) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segments
	s.rings = rings
	return s


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func torus(inner: float, outer: float, rings := 16, sides := 8) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = rings
	t.ring_segments = sides
	return t


static func cyl(top: float, bottom: float, h: float, segments := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segments
	c.rings = 1
	return c


static func capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 16
	c.rings = 4
	return c


static func unshaded(color: Color, transparent := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
