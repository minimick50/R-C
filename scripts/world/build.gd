class_name Build
extends RefCounted
## Helpers for assembling models and level pieces from primitive meshes.

static var _mats := {}
static var _meshes := {}

## A solid material. kind names a surface from Surf.KINDS ("planks", "hull", "rock"...); left empty it is guessed from the
## roughness and metal numbers. Colours with an alpha below 1 come back as see-through glass instead.
static func mat(color: Color, roughness := 0.8, metallic := 0.0, emission := 0.0, kind := "") -> Material:
	if color.a < 1.0:
		return plain(color, roughness, metallic, emission)
	if kind == "":
		kind = Surf.guess(roughness, metallic)
	if emission > 0.0:
		return Surf.make(kind, color, roughness, metallic, {"glow": color, "glow_energy": emission})
	return Surf.make(kind, color, roughness, metallic)

## An untextured engine material whose properties can be edited, for glass, clouds, cloth and special cases.
static func plain(color: Color, roughness := 0.8, metallic := 0.0, emission := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f" % [color.to_html(), roughness, metallic, emission]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

## A light-giving material. See-through when the colour's alpha is below 1.
static func glow(color: Color, energy := 2.5) -> Material:
	if color.a >= 1.0:
		return Surf.glow(color, energy)
	var key := "glow|%s|%.2f" % [color.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var k := 0.85 + energy * 0.22
	m.albedo_color = Color(color.r * k, color.g * k, color.b * k, color.a)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

static func mesh(parent: Node, m: Mesh, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# ------------------------------------------------------------------ shapes with softened edges
static var _bx_sign: PackedVector3Array
static var _bx_in: PackedVector3Array
static var _bx_norm: PackedVector3Array
static var _bx_face: PackedInt32Array      # which axis a vertex's face looks along, or -1 on a bevel
static var _bx_index: PackedInt32Array

static func _bevel_template() -> void:
	var u_of := [1, 2, 0]
	var v_of := [2, 0, 1]
	var quads := []
	for a in 3:
		for s in [-1.0, 1.0]:
			var q := []
			for c in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var sg := Vector3.ZERO
				var inn := Vector3.ONE
				sg[a] = s
				inn[a] = 0.0
				sg[u_of[a]] = c[0]
				sg[v_of[a]] = c[1]
				var nn := Vector3.ZERO
				nn[a] = s
				q.append([sg, inn, nn, a])
			quads.append(q)
	for a in 3:
		var b: int = u_of[a]
		var c3: int = v_of[a]
		for sa in [-1.0, 1.0]:
			for sb in [-1.0, 1.0]:
				var q := []
				for k in [[0, -1.0], [0, 1.0], [1, 1.0], [1, -1.0]]:
					var sg := Vector3.ZERO
					sg[a] = sa
					sg[b] = sb
					sg[c3] = k[1]
					var inn := Vector3.ONE
					inn[a if k[0] == 0 else b] = 0.0
					var nn := Vector3.ZERO
					if k[0] == 0:
						nn[a] = sa
					else:
						nn[b] = sb
					q.append([sg, inn, nn, -1])
				quads.append(q)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var q := []
				for a in 3:
					var inn := Vector3.ONE
					inn[a] = 0.0
					var nn := Vector3.ZERO
					nn[a] = [sx, sy, sz][a]
					q.append([Vector3(sx, sy, sz), inn, nn, -1])
				quads.append(q)
	for q in quads:
		var base := _bx_sign.size()
		for v in q:
			_bx_sign.append(v[0])
			_bx_in.append(v[1])
			_bx_norm.append(v[2])
			_bx_face.append(v[3])
		# Godot draws clockwise faces: flip any quad that winds the other way
		var p := []
		for v in q:
			p.append((v[0] as Vector3) * (Vector3.ONE - (v[1] as Vector3) * 0.2))
		var out := Vector3.ZERO
		for v in q:
			out += v[2]
		var cw: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0.0
		var tris := [[0, 1, 2]] if q.size() == 3 else [[0, 1, 2], [0, 2, 3]]
		for t in tris:
			_bx_index.append_array([base + t[0], base + t[1], base + t[2]] if cw else [base + t[0], base + t[2], base + t[1]])

## A box whose edges are softly bevelled and shaded, so they catch the light.
static func bevel_box(size: Vector3, bevel := -1.0) -> Mesh:
	var lo := minf(size.x, minf(size.y, size.z))
	var hi := maxf(size.x, maxf(size.y, size.z))
	if bevel < 0.0:
		bevel = minf(lo * 0.22, clampf(0.012 + hi * 0.012, 0.012, 0.09))
	if lo < 0.008 or hi > 300.0:
		var b := BoxMesh.new()
		b.size = size
		return b
	var key := "b%.3f,%.3f,%.3f,%.3f" % [size.x, size.y, size.z, bevel]
	if _meshes.has(key):
		return _meshes[key]
	if _bx_sign.is_empty():
		_bevel_template()
	var h := size * 0.5
	var n := _bx_sign.size()
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	verts.resize(n)
	uv.resize(n)
	uv2.resize(n)
	for i in n:
		var v := _bx_sign[i] * (h - _bx_in[i] * bevel)
		verts[i] = v
		match _bx_face[i]:
			0:
				uv[i] = Vector2(v.z, -v.y)
				uv2[i] = Vector2(h.z - bevel, h.y - bevel)
			1:
				uv[i] = Vector2(v.x, v.z)
				uv2[i] = Vector2(h.x - bevel, h.z - bevel)
			2:
				uv[i] = Vector2(v.x, -v.y)
				uv2[i] = Vector2(h.x - bevel, h.y - bevel)
			_:
				uv2[i] = Vector2(-1.0, -1.0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = _bx_norm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = _bx_index
	var m := ArrayMesh.new()
	m.set_meta("box", true)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[key] = m
	return m

## A round post, drum, cone or prism with softened rims.
static func bevel_cyl(r_bottom: float, r_top: float, height: float, sides: int) -> Mesh:
	var key := "c%.3f,%.3f,%.3f,%d" % [r_bottom, r_top, height, sides]
	if _meshes.has(key):
		return _meshes[key]
	var big := maxf(r_bottom, r_top)
	var bev := minf(minf(big * 0.2, height * 0.22), clampf(0.008 + big * 0.03, 0.008, 0.08))
	var st_v := PackedVector3Array()
	var st_n := PackedVector3Array()
	var st_u := PackedVector2Array()
	var st_u2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var hh := height * 0.5
	var slope := atan2(r_bottom - r_top, height)
	var prism := sides <= 8
	# profile rows: [radius, y, normal out, normal up, uv2.x, uv2.y, uses arc uv]
	var rows := []
	var bt := bev if r_bottom > 0.004 else 0.0
	var tp := bev if r_top > 0.004 else 0.0
	var ro := cos(slope)
	var ru := sin(slope)
	if bt > 0.0:
		rows.append([0.0, -hh, 0.0, -1.0, r_bottom - bt, 1000.0, false])
		rows.append([r_bottom - bt, -hh, 0.0, -1.0, r_bottom - bt, 1000.0, false])
		rows.append([r_bottom - bt, -hh, 0.0, -1.0, -1.0, -1.0, false])
		rows.append([r_bottom - (r_bottom - r_top) * bt / height, -hh + bt, ro, ru, -1.0, -1.0, false])
	rows.append([r_bottom - (r_bottom - r_top) * bt / height, -hh + bt, ro, ru, 1000.0, hh - bev, true])
	rows.append([r_top + (r_bottom - r_top) * tp / height, hh - tp, ro, ru, 1000.0, hh - bev, true])
	if tp > 0.0:
		rows.append([r_top + (r_bottom - r_top) * tp / height, hh - tp, ro, ru, -1.0, -1.0, false])
		rows.append([r_top - tp, hh, 0.0, 1.0, -1.0, -1.0, false])
		rows.append([r_top - tp, hh, 0.0, 1.0, r_top - tp, 1000.0, false])
		rows.append([0.0, hh, 0.0, 1.0, r_top - tp, 1000.0, false])
	var per := sides * 2 if prism else sides + 1
	for r in rows:
		for k in per:
			var a: float
			var na: float
			if prism:
				a = TAU * ((k + 1) / 2) / sides
				na = TAU * (k / 2 + 0.5) / sides
			else:
				a = TAU * k / sides
				na = a
			var rad: float = r[0]
			st_v.append(Vector3(sin(a) * rad, r[1], cos(a) * rad))
			st_n.append(Vector3(sin(na) * r[2], r[3], cos(na) * r[2]).normalized())
			st_u.append(Vector2(0.0, r[1]) if r[6] else Vector2(rad, 0.0))
			st_u2.append(Vector2(r[4], r[5]))
	var breaks := []
	for i in rows.size() - 1:
		# rows that share a place but not a purpose (face against bevel) are not joined
		if absf(float(rows[i][0]) - float(rows[i + 1][0])) < 1e-6 and absf(float(rows[i][1]) - float(rows[i + 1][1])) < 1e-6:
			breaks.append(i)
	for i in rows.size() - 1:
		if i in breaks:
			continue
		var step := 2 if prism else 1
		for k in range(0, per - 1, step):
			var a := i * per + k
			var b := a + 1
			var c := a + per
			var d := c + 1
			idx.append_array([a, c, b, b, c, d])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st_v
	arr[Mesh.ARRAY_NORMAL] = st_n
	arr[Mesh.ARRAY_TEX_UV] = st_u
	arr[Mesh.ARRAY_TEX_UV2] = st_u2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[key] = m
	return m

static func box(parent: Node, size: Vector3, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	return mesh(parent, bevel_box(size.abs()), material, pos, rot)

static func cyl(parent: Node, radius: float, height: float, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, top := -1.0,
		sides := 16) -> MeshInstance3D:
	if sides == 16:
		sides = 10 if maxf(radius, top) < 0.04 else (18 if maxf(radius, top) < 0.4 else (28 if maxf(radius, top) < 2.0 else 40))
	return mesh(parent, bevel_cyl(radius, radius if top < 0.0 else top, height, sides), material, pos, rot)

static func sphere(parent: Node, radius: float, material: Material, pos := Vector3.ZERO, scale := Vector3.ONE, segments := 16) -> MeshInstance3D:
	if segments == 16:
		segments = 14 if radius < 0.06 else (24 if radius < 0.6 else 36)
	else:
		# Never so few that a ball shows its corners
		segments = maxi(segments, 12 if radius < 0.15 else (16 if radius < 0.6 else 24))
	var key := "s%.3f,%d" % [radius, segments]
	if not _meshes.has(key):
		var s := SphereMesh.new()
		s.radius = radius
		s.height = radius * 2.0
		s.radial_segments = segments
		s.rings = maxi(4, segments / 2)
		_meshes[key] = s
	var mi := mesh(parent, _meshes[key], material, pos)
	mi.scale = scale
	return mi

static func capsule(parent: Node, radius: float, height: float, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 20
	c.rings = 7
	return mesh(parent, c, material, pos, rot)

static func prism(parent: Node, size: Vector3, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var p := PrismMesh.new()
	p.size = size
	return mesh(parent, p, material, pos, rot)

static func torus(parent: Node, inner: float, outer: float, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 28 if outer < 1.0 else 48
	t.ring_segments = 12
	return mesh(parent, t, material, pos, rot)

static func pivot(parent: Node, pos := Vector3.ZERO, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	return n

## Adds a box collider to a StaticBody3D in the parent's local space.
static func collider_box(body: StaticBody3D, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	cs.rotation_degrees = rot
	body.add_child(cs)
	return cs

## A walkway along these points, all in one piece: where boxes meet at an angle there is a ledge, however small, for feet to catch on.
static func collider_way(body: StaticBody3D, along: PackedVector3Array, wide: float, deep: float) -> CollisionShape3D:
	var rows := []
	for i in along.size():
		var ahead := along[mini(i + 1, along.size() - 1)] - along[maxi(i - 1, 0)]
		var side := Vector3(-ahead.z, 0, ahead.x).normalized() * wide * 0.5
		rows.append([along[i] - side, along[i] + side, along[i] + side + Vector3.DOWN * deep, along[i] - side + Vector3.DOWN * deep])
	var faces := PackedVector3Array()
	for i in rows.size() - 1:
		for k in 4:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][(k + 1) % 4]
			var c: Vector3 = rows[i + 1][(k + 1) % 4]
			var e: Vector3 = rows[i + 1][k]
			faces.append_array([a, b, c, a, c, e])
	for row in [rows[0], rows[-1]]:
		faces.append_array([row[0], row[1], row[2], row[0], row[2], row[3]])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	return cs

static func collider_cyl(body: StaticBody3D, radius: float, height: float, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position = pos
	body.add_child(cs)
	return cs

## A visible box that is also solid.
static func solid_box(parent: Node3D, size: Vector3, material: Material, pos: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot
	parent.add_child(body)
	box(body, size, material)
	collider_box(body, size, Vector3.ZERO)
	return body

static func label(parent: Node, text: String, pos: Vector3, color := Color.WHITE, size := 48, billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.modulate = color
	l.font_size = size
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.pixel_size = 0.006
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.double_sided = billboard      # painted on something: no reading it backwards from behind
	l.no_depth_test = false
	parent.add_child(l)
	return l

static func light(parent: Node, pos: Vector3, color: Color, energy := 2.0, rng := 8.0, shadows := false) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = color
	o.light_energy = energy
	o.omni_range = rng
	o.shadow_enabled = shadows
	o.distance_fade_enabled = true
	o.distance_fade_begin = 50.0
	o.distance_fade_length = 15.0
	parent.add_child(o)
	return o
