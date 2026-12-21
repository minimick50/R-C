extends RefCounted
## Irregular, faceted land meshes: jagged banks, shorelines and rock lumps,
## so islands don't read as neat round tiers.


static func _wobble(a: float, rseed: float, amount: float) -> float:
	return (sin(a * 3.0 + rseed) * 0.5 + sin(a * 7.0 + rseed * 2.3) * 0.3 + sin(a * 13.0 + rseed * 4.1) * 0.2) * amount


## A frustum whose top and bottom edges wander in and out.
## Centred on the origin: y runs from -h/2 to h/2. Optional flat top cap.
static func bank(r_top: float, r_bot: float, h: float, segs: int, jitter: float, rseed: float, cap := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0xFFFFFFFF)
	var top: Array[Vector3] = []
	var bot: Array[Vector3] = []
	for i in segs:
		var a := TAU * i / segs
		var d := Vector3(cos(a), 0, sin(a))
		var rt := r_top + _wobble(a, rseed, jitter)
		var rb := r_bot + _wobble(a + 0.4, rseed + 1.7, jitter * 1.3)
		top.append(d * rt + Vector3(0, h * 0.5 + _wobble(a, rseed + 3.0, jitter * 0.12), 0))
		bot.append(d * rb + Vector3(0, -h * 0.5, 0))
	for i in segs:
		var j := (i + 1) % segs
		st.add_vertex(top[i])
		st.add_vertex(bot[i])
		st.add_vertex(bot[j])
		st.add_vertex(top[i])
		st.add_vertex(bot[j])
		st.add_vertex(top[j])
		if cap:
			st.add_vertex(Vector3(0, h * 0.5, 0))
			st.add_vertex(top[i])
			st.add_vertex(top[j])
	st.generate_normals()
	return st.commit()


## One of the chiselled Blender rocks (radius about 1, flat base at y -0.35).
static func rock_mesh(rseed: float) -> Mesh:
	var names := ["rock_a", "rock_b", "rock_c", "rock_d", "rock_a", "rock_b"]
	return load("res://scripts/toon.gd").model(names[int(absf(rseed) * 7.0) % names.size()])


## A low, faceted boulder with a flattened base.
static func boulder(size: float, rseed: float) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 7
	sm.rings = 4
	var arrays := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in verts.size():
		var v := verts[k]
		var n := sin(v.x * 3.1 + rseed) * cos(v.z * 2.7 + rseed * 1.3) * 0.22 + sin(v.y * 4.0 + rseed * 0.7) * 0.1
		v *= 1.0 + n
		v.y = maxf(v.y, -size * 0.35)
		verts[k] = v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0xFFFFFFFF)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for k in idx.size():
		st.add_vertex(verts[idx[k]])
	st.generate_normals()
	return st.commit()
