class_name OneShadow
extends RefCounted
## A house is made of a hundred boards and shutters, and the sun's shadow map is drawn several times over, so every board was
## being drawn again for each. This gives a house a single shadow of the same shape: the boards stop casting their own, and one
## unseen mesh made of all of them does it instead. Anything in the "house" group is done as its level loads.

const CORNERS := [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]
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
