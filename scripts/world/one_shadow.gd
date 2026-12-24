class_name OneShadow
extends RefCounted
## A house is made of a hundred boards and shutters, and the sun's shadow map is drawn several times over, so every board was
## being drawn again for each. This gives a house a single shadow of the same shape: the boards stop casting their own, and one
## unseen mesh made of all of them does it instead. Anything in the "house" group is done as its level loads.

const CORNERS := [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1), Vector3(1, -1, 1),
	Vector3(1, 1, 1), Vector3(-1, 1, 1)]
const FACES := [0, 1, 2, 0, 2, 3, 5, 4, 7, 5, 7, 6, 4, 0, 3, 4, 3, 7, 1, 5, 6, 1, 6, 2, 3, 2, 6, 3, 6, 7, 4, 5, 1, 4, 1, 0]

static func run(scene: Node) -> void:
	if scene == null:
		return
	for h in scene.get_tree().get_nodes_in_group("house"):
		if not (h as Node).has_meta("one_shadow"):
			of(h)

static func of(root: Node3D) -> void:
	root.set_meta("one_shadow", true)
	var parts: Array[MeshInstance3D] = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or not (m.mesh is BoxMesh or m.mesh.has_meta("box")) or m.get_script() != null or not m.is_visible_in_tree():
			continue
		var skin := m.material_override as BaseMaterial3D
		if skin and skin.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		parts.append(m)
	if parts.size() < 4:
		return
	var verts := PackedVector3Array()
	var index := PackedInt32Array()
	var home := root.global_transform.affine_inverse()
	for m in parts:
		var t := home * m.global_transform
		var box := m.mesh.get_aabb()
		var mid := box.get_center()
		var half := box.size * 0.5
		var base := verts.size()
		for c in CORNERS:
			verts.append(t * (mid + half * c))
		for i in FACES:
			index.append(base + i)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var out := MeshInstance3D.new()
	out.name = "OneShadow"
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(out)

static var _made := {}
static var _both_sides: StandardMaterial3D
static var _thinned := {}

## The same for a jointed figure: one unseen skin made of all the given pieces, shared by everybody who wears the same ones.
static func of_figure(parts: Array[MeshInstance3D], fine := 0.12) -> MeshInstance3D:
	if parts.size() < 3:
		return null
	var key := ""
	for m in parts:
		key += m.name + " "
	if not _made.has(key):
		_made[key] = _join(parts, fine)
	var out := MeshInstance3D.new()
	out.name = "OneShadow"
	out.mesh = _made[key]
	if _both_sides == null:
		_both_sides = StandardMaterial3D.new()
		_both_sides.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.material_override = _both_sides
	out.skin = _all_skins(parts)
	parts[0].get_parent().add_child(out)
	out.skeleton = out.get_path_to(parts[0].get_node(parts[0].skeleton))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for m in parts:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## A head and a body hang on the same bones in different ways. One piece made of both needs the two lists end to end, and every vertex
## of a part has to count from where its own list begins.
static func _all_skins(parts: Array) -> Skin:
	var seen: Array[Skin] = []
	for m: MeshInstance3D in parts:
		if not m.skin in seen:
			seen.append(m.skin)
	if seen.size() == 1:
		return seen[0]
	var out := Skin.new()
	for s in seen:
		for i in s.get_bind_count():
			out.add_named_bind(s.get_bind_name(i), s.get_bind_pose(i))
	return out

static func _first_bone(parts: Array, of_part: MeshInstance3D) -> int:
	var seen: Array[Skin] = []
	var n := 0
	for m: MeshInstance3D in parts:
		if m.skin == of_part.skin:
			return n
		if not m.skin in seen:
			seen.append(m.skin)
			n += m.skin.get_bind_count()
	return n

static func _join(parts: Array[MeshInstance3D], fine: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for m in parts:
		var src := m.mesh as ArrayMesh
		var first := _first_bone(parts, m)
		for i in src.get_surface_count():
			var arr := src.surface_get_arrays(i)
			var base := verts.size()
			verts.append_array(arr[Mesh.ARRAY_VERTEX])
			normals.append_array(arr[Mesh.ARRAY_NORMAL])
			var b := PackedInt32Array(arr[Mesh.ARRAY_BONES])
			if first > 0:
				for q in b.size():
					b[q] += first
			bones.append_array(b)
			weights.append_array(PackedFloat32Array(arr[Mesh.ARRAY_WEIGHTS]))
			for q in _thin(src, i, arr[Mesh.ARRAY_INDEX], fine):
				index.append(base + q)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = verts
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return mesh

const AWAY := 26.0               # from here on nobody can see a buckle

static var _queue: Array = []
static var _plain: ShaderMaterial

## Further off than that, a figure is drawn as one piece in the same colours instead of eighteen. Making one takes a moment, so they
## are made one a frame, in the order people were dressed.
static func far_figure(parts: Array[MeshInstance3D]) -> void:
	if parts.size() < 3 or DisplayServer.get_name() == "headless":
		return
	_queue.append(parts)
	if _queue.size() == 1:
		_make_far.call_deferred()

static func _make_far() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while not _queue.is_empty():
		await tree.process_frame
		var parts: Array = _queue[0]
		if parts.all(func(m): return is_instance_valid(m) and m.is_inside_tree()):
			_one_piece(parts)
		_queue.remove_at(0)

static func _one_piece(parts: Array) -> void:
	var mesh := _coloured(parts, 0.12)
	if mesh == null:
		return
	var first := parts[0] as MeshInstance3D
	var out := MeshInstance3D.new()
	out.name = "FarFigure"
	out.mesh = mesh
	out.material_override = _plain
	out.skin = _all_skins(parts)
	first.get_parent().add_child(out)
	out.skeleton = out.get_path_to(first.get_node(first.skeleton))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_range_begin = AWAY
	for m: MeshInstance3D in parts:
		m.visibility_range_end = AWAY + 0.6

## One figure just as it is standing now, as a thing that does not move: for crowds. It is drawn with plain().
static func still(parts: Array[MeshInstance3D], fine: float) -> ArrayMesh:
	var mesh := _coloured(parts, fine)
	if mesh == null:
		return null
	var first := parts[0]
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.skin = _all_skins(parts)
	first.get_parent().add_child(m)
	m.skeleton = m.get_path_to(first.get_node(first.skeleton))
	for i in 2:
		await m.get_tree().process_frame
		if not is_instance_valid(m) or not m.is_inside_tree():
			return null
	var out := m.bake_mesh_from_current_skeleton_pose()
	m.queue_free()
	return out

static func plain() -> ShaderMaterial:
	if _plain == null:
		_plain = ShaderMaterial.new()
		_plain.shader = preload("res://shaders/far_figure.gdshader")
	return _plain

## Every part of a figure in one mesh, with the colours worked into its corners.
static func _coloured(parts: Array, fine: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for m: MeshInstance3D in parts:
		var src := m.mesh as ArrayMesh
		if src == null or m.skin == null:
			return null
		var first_bone := _first_bone(parts, m)
		for i in src.get_surface_count():
			var arr := src.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var b := PackedInt32Array(arr[Mesh.ARRAY_BONES])
			var w := PackedFloat32Array(arr[Mesh.ARRAY_WEIGHTS])
			var c: Variant = arr[Mesh.ARRAY_COLOR]
			var each := b.size() / v.size()
			if each != 4:
				return null
			var uv: Variant = arr[Mesh.ARRAY_TEX_UV]
			var mat := m.get_active_material(i) as ShaderMaterial
			var one := Color(0.5, 0.5, 0.5)
			var two := Color(0.5, 0.5, 0.5, 0.0)
			var rough := 0.8
			var skin_like := mat != null and mat.shader == HeroRig.SHADER
			var belly := Color.WHITE
			var fin := Color.WHITE
			var eye := mat != null and mat.shader == HeroRig.EYE
			if eye:
				one = Color(0.90, 0.90, 0.88)
				two = mat.get_shader_parameter("iris")
				rough = 0.3
			elif skin_like:
				one = mat.get_shader_parameter("albedo")
				belly = mat.get_shader_parameter("belly_color")
				fin = mat.get_shader_parameter("fin_color")
				rough = 0.55
			elif mat and mat.get_shader_parameter("tint") is Color:
				one = mat.get_shader_parameter("tint")
				if mat.shader == Surf.SHADER:
					two = mat.get_shader_parameter("tint2")
					rough = clampf(float(mat.get_shader_parameter("rough")), 0.3, 1.0)
			var at := {}
			for q in _thin(src, i, arr[Mesh.ARRAY_INDEX], fine):
				if not at.has(q):
					at[q] = verts.size()
					verts.append(v[q])
					normals.append(n[q])
					var worn: Color = c[q] if c != null else Color(1, 0, 0)
					var t := one
					if eye:
						var off := ((uv as PackedVector2Array)[q] - Vector2(0.5, 0.5)).length() * 4.0
						t = Color(0.02, 0.02, 0.02) if off < 0.36 else two if off < 0.70 else one
					elif skin_like:
						t = one.lerp(belly, worn.g).lerp(fin, clampf(1.0 - (uv as PackedVector2Array)[q].y, 0.0, 1.0) * 0.92) * lerpf(0.72, 1.0, worn.r)
					else:
						t = one.lerp(Color(two, 1.0), worn.b * two.a) * lerpf(0.72, 1.0, worn.r)
					colours.append(Color(t.r, t.g, t.b, rough))
					for k in 4:
						bones.append(b[q * 4 + k] + first_bone)
						weights.append(w[q * 4 + k])
				index.append(at[q])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = verts
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_COLOR] = colours
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	plain()
	return mesh

## A shadow does not need every fold and finger. The simplest version of a surface, made when it was imported, that still has
## about an eighth of its triangles, or more of them (fine) for whoever is always close by.
static func _thin(src: ArrayMesh, i: int, whole: PackedInt32Array, fine := 0.12) -> PackedInt32Array:
	var key := "%d %d %.2f" % [src.get_instance_id(), i, fine]
	if _thinned.has(key):
		return _thinned[key]
	var best := whole
	var saved: Array = src.get("_surfaces")
	var lods: Array = saved[i].get("lods", []) if i < saved.size() else []
	for l in lods:
		if not l is PackedByteArray:
			continue
		var raw: PackedByteArray = l
		var wide := src.surface_get_array_len(i) > 65536
		var n := raw.size() / (4 if wide else 2)
		if n < best.size() and n >= whole.size() * fine:
			best = PackedInt32Array()
			best.resize(n)
			for k in n:
				best[k] = raw.decode_u32(k * 4) if wide else raw.decode_u16(k * 2)
	_thinned[key] = best
	return best
