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
## `lean` says how far each named blend shape is pushed: over half, and it is baked in.
static func of_figure(parts: Array[MeshInstance3D], lean: Dictionary, fine := 0.12) -> MeshInstance3D:
	if parts.size() < 3:
		return null
	var key := ""
	for m in parts:
		key += m.name + " "
	for n in lean:
		key += "%s " % n if lean[n] > 0.5 else ""
	if not _made.has(key):
		_made[key] = _join(parts, lean, fine)
	var out := MeshInstance3D.new()
	out.name = "OneShadow"
	out.mesh = _made[key]
	if _both_sides == null:
		_both_sides = StandardMaterial3D.new()
		_both_sides.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.material_override = _both_sides
	out.skin = parts[0].skin
	parts[0].get_parent().add_child(out)
	out.skeleton = out.get_path_to(parts[0].get_node(parts[0].skeleton))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for m in parts:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

static func _join(parts: Array[MeshInstance3D], lean: Dictionary, fine: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for m in parts:
		var src := m.mesh as ArrayMesh
		for i in src.get_surface_count():
			var arr := src.surface_get_arrays(i)
			for n in lean:
				var k := m.find_blend_shape_by_name(n)
				if lean[n] < 0.5 or k < 0 or src.blend_shape_mode != Mesh.BLEND_SHAPE_MODE_NORMALIZED or RenderingServer.mesh_get_blend_shape_count(src.get_rid()) == 0:
					continue
				var bent := src.surface_get_blend_shape_arrays(i)
				if k < bent.size():
					arr[Mesh.ARRAY_VERTEX] = bent[k][Mesh.ARRAY_VERTEX]
			var base := verts.size()
			verts.append_array(arr[Mesh.ARRAY_VERTEX])
			normals.append_array(arr[Mesh.ARRAY_NORMAL])
			bones.append_array(PackedInt32Array(arr[Mesh.ARRAY_BONES]))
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
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for m: MeshInstance3D in parts:
		var src := m.mesh as ArrayMesh
		if src == null or m.skin == null:
			return
		for i in src.get_surface_count():
			var arr := src.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var b := PackedInt32Array(arr[Mesh.ARRAY_BONES])
			var w := PackedFloat32Array(arr[Mesh.ARRAY_WEIGHTS])
			var c: Variant = arr[Mesh.ARRAY_COLOR]
			var each := b.size() / v.size()
			if each != 4:
				return
			var lean := []
			if src.get_blend_shape_count() > 0 and src.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				var bent := src.surface_get_blend_shape_arrays(i)
				for k in mini(bent.size(), src.get_blend_shape_count()):
					if m.get_blend_shape_value(k) > 0.03:
						lean.append([bent[k][Mesh.ARRAY_VERTEX], m.get_blend_shape_value(k)])
			var mat := m.get_active_material(i) as ShaderMaterial
			var one := Color(0.5, 0.5, 0.5)
			var two := Color(0.5, 0.5, 0.5, 0.0)
			var rough := 0.8
			if mat and mat.get_shader_parameter("tint") is Color:
				one = mat.get_shader_parameter("tint")
				if mat.shader == Surf.SHADER:
					two = mat.get_shader_parameter("tint2")
					rough = clampf(float(mat.get_shader_parameter("rough")), 0.3, 1.0)
			var at := {}
			for q in _thin(src, i, arr[Mesh.ARRAY_INDEX]):
				if not at.has(q):
					at[q] = verts.size()
					var p := v[q]
					for l in lean:
						p += ((l[0] as PackedVector3Array)[q] - v[q]) * float(l[1])
					verts.append(p)
					normals.append(n[q])
					var worn: Color = c[q] if c != null else Color(1, 0, 0)
					var t := one.lerp(Color(two, 1.0), worn.b * two.a) * lerpf(0.72, 1.0, worn.r)
					colours.append(Color(t.r, t.g, t.b, rough))
					for k in 4:
						bones.append(b[q * 4 + k])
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
	if _plain == null:
		_plain = ShaderMaterial.new()
		_plain.shader = preload("res://shaders/far_figure.gdshader")
	var first := parts[0] as MeshInstance3D
	var out := MeshInstance3D.new()
	out.name = "FarFigure"
	out.mesh = mesh
	out.material_override = _plain
	out.skin = first.skin
	first.get_parent().add_child(out)
	out.skeleton = out.get_path_to(first.get_node(first.skeleton))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_range_begin = AWAY
	for m: MeshInstance3D in parts:
		m.visibility_range_end = AWAY + 0.6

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
