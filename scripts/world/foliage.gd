class_name Foliage
extends RefCounted
## Builds vegetation meshes (merged primitives with vertex colours) and scatters them with MultiMesh.

static var foliage_shader: Shader = preload("res://shaders/foliage.gdshader")

## Appends a primitive mesh to a SurfaceTool with a transform and vertex colour.
static func append(st: SurfaceTool, m: PrimitiveMesh, xf: Transform3D, color: Color) -> void:
	var arrays := m.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var basis := xf.basis
	for idx in indices:
		st.set_color(color)
		st.set_normal((basis * normals[idx]).normalized())
		st.add_vertex(xf * verts[idx])

static func _cyl(r_bottom: float, r_top: float, h: float, sides := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	return c

static func _sph(r: float, seg := 10) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	return s

static func _leaf_quad(w: float, l: float) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = Vector3(w, 0.06, l)
	p.left_to_right = 0.5
	return p

static func _commit(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()

static func make_material(emission := 0.0, sway := 0.12) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = foliage_shader
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("emission_strength", emission)
	return m

# ------------------------------------------------------------------ meshes
## Tall rainforest tree with buttress roots and layered umbrella canopy.
static func canopy_tree() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.36, 0.27, 0.2)
	st.set_smooth_group(0)
	append(st, _cyl(0.75, 0.45, 14.0), Transform3D(Basis(), Vector3(0, 7, 0)), bark)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5)
		append(st, _cyl(0.35, 0.1, 3.0, 5), Transform3D(b, Vector3(cos(a) * 0.7, 1.0, sin(a) * 0.7)), bark.darkened(0.1))
	var leaf := Color(0.2, 0.5, 0.18)
	var leaf2 := Color(0.14, 0.4, 0.2)
	append(st, _sph(4.6, 12), Transform3D(Basis().scaled(Vector3(1.0, 0.38, 1.0)), Vector3(0, 14.2, 0)), leaf)
	append(st, _sph(3.2, 10), Transform3D(Basis().scaled(Vector3(1.0, 0.45, 1.0)), Vector3(2.2, 13.2, 1.3)), leaf2)
	append(st, _sph(3.0, 10), Transform3D(Basis().scaled(Vector3(1.0, 0.45, 1.0)), Vector3(-2.3, 13.5, -1.2)), leaf2)
	append(st, _sph(2.4, 10), Transform3D(Basis().scaled(Vector3(1.0, 0.5, 1.0)), Vector3(0.5, 15.6, -0.6)), leaf.lightened(0.1))
	# Hanging vines
	for i in 6:
		var a2 := i * TAU / 6.0
		append(st, _cyl(0.04, 0.04, 3.5, 3), Transform3D(Basis(), Vector3(cos(a2) * 3.4, 11.5, sin(a2) * 3.4)), Color(0.2, 0.45, 0.15))
	return _commit(st)

## Alien palm with drooping fronds.
static func palm_tree() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.5, 0.4, 0.28)
	for i in 6:
		var y := i * 1.4
		append(st, _cyl(0.32 - i * 0.02, 0.28 - i * 0.02, 1.5, 7), Transform3D(Basis(Vector3.FORWARD, i * 0.03), Vector3(i * i * 0.025, y + 0.75, 0)), bark.lerp(Color(0.4, 0.32, 0.22), i % 2))
	var top := Vector3(0.9, 8.4, 0)
	for i in 9:
		var a := i * TAU / 9.0
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.55)
		append(st, _leaf_quad(1.1, 4.6), Transform3D(b, top + b * Vector3(0, 0, 2.1)), Color(0.24, 0.62, 0.3) if i % 2 == 0 else Color(0.18, 0.55, 0.38))
	append(st, _sph(0.5, 8), Transform3D(Basis(), top), Color(0.95, 0.55, 0.2))
	return _commit(st)

## Giant fern / bush cluster.
static func fern() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a := i * TAU / 8.0
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.75 + (i % 2) * 0.2)
		append(st, _leaf_quad(0.6, 2.0), Transform3D(b, b * Vector3(0, 0, 0.9) + Vector3(0, 0.35, 0)), Color(0.22, 0.52, 0.2) if i % 2 == 0 else Color(0.3, 0.6, 0.2))
	return _commit(st)

static func bush() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	append(st, _sph(1.0, 8), Transform3D(Basis().scaled(Vector3(1.2, 0.8, 1.2)), Vector3(0, 0.6, 0)), Color(0.16, 0.42, 0.16))
	append(st, _sph(0.7, 8), Transform3D(Basis(), Vector3(0.7, 0.8, 0.3)), Color(0.2, 0.48, 0.18))
	append(st, _sph(0.6, 8), Transform3D(Basis(), Vector3(-0.6, 0.7, -0.4)), Color(0.13, 0.38, 0.2))
	return _commit(st)

static func grass_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := i * TAU / 9.0 + (i % 3) * 0.4
		var tilt := 0.2 + (i % 4) * 0.08
		var length := 0.45 + (i % 3) * 0.12
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tilt)
		var shade := Color(0.2, 0.45, 0.14).lerp(Color(0.3, 0.55, 0.18), float(i % 3) / 2.0)
		append(st, _leaf_quad(0.06, length), Transform3D(b * Basis(Vector3.RIGHT, -1.45), Vector3(cos(a) * 0.08, length * 0.45, sin(a) * 0.08)), shade)
	return _commit(st)

## Glowing alien flower: stalk and a bulb that emits light.
static func glow_flower(petal: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	append(st, _cyl(0.05, 0.04, 1.2, 5), Transform3D(Basis(), Vector3(0, 0.6, 0)), Color(0.2, 0.45, 0.2))
	for i in 5:
		var a := i * TAU / 5.0
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.5)
		append(st, _leaf_quad(0.3, 0.55), Transform3D(b, Vector3(0, 1.25, 0) + b * Vector3(0, 0, 0.22)), petal)
	append(st, _sph(0.12, 6), Transform3D(Basis(), Vector3(0, 1.27, 0)), Color(1, 0.95, 0.6))
	return _commit(st)

static func mushroom() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	append(st, _cyl(0.15, 0.12, 0.9, 6), Transform3D(Basis(), Vector3(0, 0.45, 0)), Color(0.9, 0.88, 0.8))
	append(st, _sph(0.5, 10), Transform3D(Basis().scaled(Vector3(1, 0.45, 1)), Vector3(0, 0.95, 0)), Color(0.3, 0.7, 0.95))
	return _commit(st)

static func rock() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := _sph(1.0, 7)
	append(st, s, Transform3D(Basis().scaled(Vector3(1.3, 0.7, 1.0)), Vector3(0, 0.25, 0)), Color(0.42, 0.42, 0.38))
	append(st, s, Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3(0.7, 0.6, 0.8)), Vector3(0.8, 0.2, 0.3)), Color(0.36, 0.38, 0.33))
	append(st, _sph(0.9, 6), Transform3D(Basis().scaled(Vector3(1.1, 0.3, 1.0)), Vector3(0, 0.62, 0)), Color(0.2, 0.42, 0.18))
	st.generate_normals()
	return _commit(st)

# ------------------------------------------------------------------ scatter
static func scatter(parent: Node3D, m: Mesh, transforms: Array, material: Material, colors: Array = [], shadows := true, visibility_end := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i] if i < colors.size() else Color.WHITE)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if visibility_end > 0.0:
		mmi.visibility_range_end = visibility_end
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return mmi
