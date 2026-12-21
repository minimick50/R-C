extends RefCounted
## Helpers for building cel-shaded meshes out of primitives.

const TOON_SHADER = preload("res://shaders/toon.gdshader")
const DOUBLE_SHADER = preload("res://shaders/toon_double.gdshader")
const OUTLINE_SHADER = preload("res://shaders/outline.gdshader")

const OUTLINES := false
const EYE := Color(0.08, 0.06, 0.1)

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
	m.set_shader_parameter("surface", surface_of(color))
	if outline and OUTLINES:
		var o := ShaderMaterial.new()
		o.shader = OUTLINE_SHADER
		o.set_shader_parameter("thickness", width)
		m.next_pass = o
	return m


static func surface_of(c: Color) -> int:
	## Guess what a colour is painting so the shader can add the right detail:
	## 1 grass, 2 sand, 3 stone, 4 wood, 0 plain.
	var h := c.h
	if c.s > 0.28 and h > 0.18 and h < 0.45 and c.v > 0.25:
		return 1
	if c.s > 0.12 and c.s < 0.42 and h > 0.07 and h < 0.17 and c.v > 0.6:
		return 2
	if c.s < 0.13 and c.v > 0.3 and c.v < 0.85:
		return 3
	if c.s > 0.3 and h > 0.03 and h < 0.12 and c.v > 0.18 and c.v < 0.62:
		return 4
	return 0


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
	if m is SphereMesh and (m as SphereMesh).radius <= 0.08 and color.is_equal_approx(EYE):
		_dress_eye(mi, (m as SphereMesh).radius)
	return mi


static func maybe_eye(mi: MeshInstance3D, color: Color) -> void:
	## For part-builders that don't go through add(): dress dark bead eyes.
	if mi.mesh is SphereMesh and (mi.mesh as SphereMesh).radius <= 0.08 and color.is_equal_approx(EYE):
		_dress_eye(mi, (mi.mesh as SphereMesh).radius)


static func _dress_eye(eye: MeshInstance3D, r: float) -> void:
	## Turn a plain dark bead into a lively eye: a white behind it and a catchlight.
	var white := MeshInstance3D.new()
	white.mesh = sphere(r * 1.22, 12, 6)
	white.material_override = mat(Color(0.97, 0.96, 0.93), false)
	white.position = Vector3(0, 0, r * 0.6)
	white.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(white)
	var glint := MeshInstance3D.new()
	glint.mesh = sphere(r * 0.32, 6, 3)
	glint.material_override = unshaded(Color(1, 1, 1))
	glint.position = Vector3(r * 0.35, r * 0.4, -r * 0.8)
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(glint)
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func mat_sway(color: Color, amount := 0.25, floor_y := 0.0) -> ShaderMaterial:
	## Like mat(), but the mesh bends in the wind, more toward its top.
	var key := "sway|%s|%s|%s" % [color, amount, floor_y]
	if _cache.has(key):
		return _cache[key]
	var m := mat_unique(color, false)
	m.set_shader_parameter("sway", amount)
	m.set_shader_parameter("sway_floor", floor_y)
	_cache[key] = m
	return m


static func mat_double_sway(color: Color, amount: float, floor_y: float) -> ShaderMaterial:
	var key := "dsway|%s|%s|%s" % [color, amount, floor_y]
	if _cache.has(key):
		return _cache[key]
	var m := mat_double(color)
	m.set_shader_parameter("sway", amount)
	m.set_shader_parameter("sway_floor", floor_y)
	_cache[key] = m
	return m


static func mat_double(color: Color, emission := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DOUBLE_SHADER
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("surface", surface_of(color))
	m.set_shader_parameter("emission_color", emission)
	return m


static func mat_cloth(color: Color, emblem := Color(0, 0, 0, 0), emission := Color(0, 0, 0, 0), seams := 7.0, kind := 0, emblem2 := Color(0.1, 0.09, 0.11), band := true) -> ShaderMaterial:
	## Double-sided sailcloth: stitched panels, hem, reef points and a painted
	## emblem (0 gull crest, 1 crossed bones, 2 diamond, 3 disc, 4 ring and cross).
	var m := mat_double(color, emission)
	m.set_shader_parameter("surface", 5)
	m.set_shader_parameter("emblem_color", emblem)
	m.set_shader_parameter("emblem_color2", emblem2)
	m.set_shader_parameter("emblem_kind", kind)
	m.set_shader_parameter("band_on", 1.0 if band else 0.0)
	m.set_shader_parameter("seam_count", seams)
	if kind != 0:
		m.set_shader_parameter("emblem_at", Vector2(0.5, 0.42))
	return m


static func flag(parent: Node3D, size: Vector2, color: Color, pos := Vector3.ZERO, yaw_deg := 0.0, emblem := Color(0, 0, 0, 0), kind := -1, emblem2 := Color(0.1, 0.09, 0.11), taper := 0.0, notch := 0.0) -> MeshInstance3D:
	## A rippling flag flying along its own +x from the pole edge at pos.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 12
	var rows := 4
	for i in cols:
		for j in rows:
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u := float(i + c[0]) / cols
				var v := float(j + c[1]) / rows
				var x := u * size.x * (1.0 - notch * u * (1.0 - absf(v * 2.0 - 1.0)))
				st.set_uv(Vector2(u, v))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3(x, (0.5 - v) * size.y * (1.0 - taper * u), 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := mat_cloth(color, emblem, Color(0, 0, 0, 0), 2.0, kind, emblem2, false)
	m.set_shader_parameter("flutter", size.x * 0.09)
	m.set_shader_parameter("emblem_at", Vector2(0.45, 0.5))
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func mat_bank(earth: Color, grass: Color, line_y: float) -> ShaderMaterial:
	## An island bank: grass hangs over the edge, layered earth below line_y (world).
	var key := "bank|%s|%s|%s" % [earth, grass, line_y]
	if _cache.has(key):
		return _cache[key]
	var m := mat_unique(earth, false)
	m.set_shader_parameter("surface", 6)
	m.set_shader_parameter("albedo2", grass)
	m.set_shader_parameter("grass_line", line_y)
	_cache[key] = m
	return m


static func mat_pal(colors: Array, face := {}) -> ShaderMaterial:
	## For sculpted models: one colour per palette slot, and face settings
	## (see shaders/face.gdshaderinc) when the model has a head.
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	var list := PackedColorArray()
	for c in colors:
		list.append(c)
	while list.size() < 16:
		list.append(Color(1, 0, 1))
	m.set_shader_parameter("use_pal", true)
	m.set_shader_parameter("pal", list)
	m.set_shader_parameter("grain", 0.0)
	if not face.is_empty():
		m.set_shader_parameter("has_face", true)
		for k in face:
			m.set_shader_parameter(k, face[k])
	return m


static func sculpt(parent: Node3D, model_name: String, colors: Array, pos := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	## A sculpted, many-coloured model from tools/blender (no joints).
	var mi := MeshInstance3D.new()
	mi.mesh = model(model_name)
	mi.material_override = mat_pal(colors)
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func mat_surface(color: Color, surface: int) -> ShaderMaterial:
	## A unique toon material with the detail type chosen by hand.
	var m := mat_unique(color, false)
	m.set_shader_parameter("surface", surface)
	return m


static func part(parent: Node3D, model_name: String, color: Color, pos := Vector3.ZERO, surface := -1, shadow := true) -> MeshInstance3D:
	## A Blender model already built in its parent's coordinates.
	var mi := MeshInstance3D.new()
	mi.mesh = model(model_name)
	mi.material_override = mat(color, false) if surface < 0 else mat_surface(color, surface)
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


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


static var _models := {}


static func model(model_name: String) -> Mesh:
	## A mesh made in Blender (see tools/blender/make_models.py), loaded once.
	if _models.has(model_name):
		return _models[model_name]
	var scene: PackedScene = load("res://models/%s.glb" % model_name)
	var mesh: Mesh = null
	if scene:
		var inst := scene.instantiate()
		var stack: Array = [inst]
		while not stack.is_empty() and mesh == null:
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				mesh = (n as MeshInstance3D).mesh
			stack.append_array(n.get_children())
		inst.free()
	if mesh == null:
		mesh = sphere(0.5)
	_models[model_name] = mesh
	return mesh


static func ship_parts(parent: Node3D, beam: float, height: float, length: float, center: Vector3, hull_col: Color, rail_col: Color, deck_col: Color) -> Array:
	## The smooth Blender hull with its deck and raised rail, sized to fit.
	## Returns [hull, deck, rail, band] MeshInstance3Ds (each with its own material).
	var out: Array = []
	for pair in [["ship_hull", hull_col], ["ship_deck", deck_col], ["ship_rail", rail_col], ["ship_band", rail_col.darkened(0.08)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = model(pair[0])
		mi.material_override = mat_unique(pair[1], false)
		if pair[0] != "ship_band" and surface_of(pair[1]) == 0 and pair[1].h > 0.03 and pair[1].h < 0.12 and pair[1].s > 0.3:
			mi.material_override.set_shader_parameter("surface", 4)
		mi.position = center
		mi.scale = Vector3(beam, height, length)
		parent.add_child(mi)
		out.append(mi)
	return out


static func sail_mesh() -> Mesh:
	## A cloth sail with a belly: x width, y height, bulging toward -z. Unit size.
	return model("sail_billow")


static func sphere(r: float, segments := 16, rings := 8) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segments
	s.rings = rings
	return s


static func body(top_r: float, bottom_r: float, h: float, segments := 18) -> ArrayMesh:
	## A soft torso: rounded shoulders, a slight belly and a smooth hem.
	## Same footprint as cyl(top_r, bottom_r, h), centred on the origin.
	var key := "body|%s|%s|%s|%s" % [top_r, bottom_r, h, segments]
	if _models.has(key):
		return _models[key]
	var prof: Array = []
	var hy := h * 0.5
	var steps := 7
	for i in steps + 1:
		var k := float(i) / steps
		var r := lerpf(bottom_r, top_r, k) + sin(k * PI) * 0.06 * maxf(top_r, bottom_r)
		prof.append(Vector2(r, lerpf(-hy + h * 0.04, hy - h * 0.16, k)))
	prof.push_front(Vector2(bottom_r * 0.96, -hy))
	prof.push_front(Vector2(0.0, -hy))
	for a in [0.35, 0.65, 0.88]:
		prof.append(Vector2(top_r * cos(a * PI * 0.5), hy - h * 0.16 + h * 0.16 * sin(a * PI * 0.5)))
	prof.append(Vector2(0.0, hy))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in prof.size() - 1:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[i + 1]
		for j in segments:
			var a0 := TAU * j / segments
			var a1 := TAU * (j + 1) / segments
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			st.add_vertex(v00)
			st.add_vertex(v11)
			st.add_vertex(v01)
			st.add_vertex(v00)
			st.add_vertex(v10)
			st.add_vertex(v11)
	st.generate_normals()
	var mesh := st.commit()
	_models[key] = mesh
	return mesh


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
