extends RefCounted
## Helpers for building cel-shaded meshes out of primitives.

const TOON_SHADER = preload("res://shaders/toon.gdshader")
const DOUBLE_SHADER = preload("res://shaders/toon_double.gdshader")
const OUTLINE_SHADER = preload("res://shaders/outline.gdshader")

const OUTLINES := false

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
	if outline and OUTLINES:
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


static func mat_double(color: Color, emission := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DOUBLE_SHADER
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("emission_color", emission)
	return m


static var _soft_tex: GradientTexture2D


static func soft(color: Color) -> StandardMaterial3D:
	## A round, soft-edged billboard for smoke, spray and flames.
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.55, Color(1, 1, 1, 0.85))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.albedo_texture = _soft_tex
	return m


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
