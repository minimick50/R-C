class_name Foliage
extends RefCounted
## Plants and rocks: loads the Blender models and scatters them with MultiMesh.

static var foliage_shader: Shader = preload("res://shaders/foliage.gdshader")

static var _plants := {}
static var _mats := {}

## A plant or rock from assets/models/plants (made by tools/blender/plants.py). petal recolours the pale parts of a flower.
static func plant(id: String, petal := Color(0, 0, 0, 0)) -> Mesh:
	var key := id + (petal.to_html() if petal.a > 0.0 else "")
	if _plants.has(key):
		return _plants[key]
	var root: Node = (load("res://assets/models/plants/" + id + ".glb") as PackedScene).instantiate()
	var mi := (root if root is MeshInstance3D else root.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	var m := mi.mesh
	if petal.a > 0.0:
		var arr := m.surface_get_arrays(0)
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for i in cols.size():
			if cols[i].a < 0.3 and absf(cols[i].r - cols[i].b) < 0.2:
				cols[i] = Color(cols[i].r * petal.r, cols[i].g * petal.g, cols[i].b * petal.b, 0.0)
		arr[Mesh.ARRAY_COLOR] = cols
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m = am
	root.free()
	_plants[key] = m
	return m

static func make_material(emission := 0.0, sway := 0.12, push := 0.0) -> ShaderMaterial:
	var key := "%.2f|%.2f|%.2f" % [emission, sway, push]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = foliage_shader
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("push", push)
	m.set_shader_parameter("emission_strength", emission)
	m.set_shader_parameter("leaf_tex", Surf.texture("clover"))
	m.set_shader_parameter("sprig_tex", load("res://assets/fx/sprig.png"))
	m.set_shader_parameter("bark_tex", Surf.texture("bark"))
	m.set_shader_parameter("stone_tex", Surf.texture("rock"))
	_mats[key] = m
	return m

static func canopy_tree() -> Mesh: return plant("canopy")
static func palm_tree() -> Mesh: return plant("palm")
static func fern() -> Mesh: return plant("fern")
static func bush() -> Mesh: return plant("bush")
static func grass_tuft() -> Mesh: return plant("grass")
static func glow_flower(petal: Color) -> Mesh: return plant("flower", petal)
static func mushroom() -> Mesh: return plant("mushroom")
static func rock() -> Mesh: return plant("rock")

## Only the leafy top of a tree, everything above `from`, set down so that it starts at 0: for planting on the boughs of giants.
static func crown(id: String, from: float) -> Mesh:
	var key := "%s crown %.1f" % [id, from]
	if not _plants.has(key):
		var src := plant(id)
		var out := ArrayMesh.new()
		for k in src.get_surface_count():
			var arr := src.surface_get_arrays(k)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				if minf(v[idx[i]].y, minf(v[idx[i + 1]].y, v[idx[i + 2]].y)) > from:
					keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
			for i in v.size():
				v[i].y -= from
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_INDEX] = keep
			if not keep.is_empty():
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(k))
		_plants[key] = out
	return _plants[key]

## One plant on its own.
static func single(parent: Node3D, id: String, pos: Vector3, s: float, yaw := 0.0, tint := Color.WHITE, sway := 0.1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = plant(id)
	mi.material_override = make_material(0.0, sway) if tint == Color.WHITE else tinted(tint, sway)
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	parent.add_child(mi)
	if TRUNKS.has(id) and s >= 0.45:
		var body := StaticBody3D.new()
		body.position = pos
		body.set_meta("plant", mi)
		parent.add_child(body)
		var tall := (1.1 if id == "coral" else 3.2) * s
		Build.collider_cyl(body, TRUNKS[id] * s, tall, Vector3(0, tall * 0.5, 0))
	return mi

## How thick a tree is where somebody would walk into it.
const TRUNKS := {"copperleaf": 0.26, "blossom": 0.24, "pine": 0.24, "palm": 0.2, "canopy": 0.55, "coral": 0.5}

static func tinted(tint: Color, sway := 0.1, emission := 0.0) -> ShaderMaterial:
	var key := "t%s|%.2f|%.2f" % [tint.to_html(), sway, emission]
	if not _mats.has(key):
		var m := make_material(emission, sway).duplicate() as ShaderMaterial
		m.set_shader_parameter("tint", tint)
		_mats[key] = m
	return _mats[key]

## Boulders for transforms that were written for a unit sphere squashed to (1.3, 0.8, 1).
static func rocks(parent: Node3D, transforms: Array, tint: Color) -> void:
	var fixed := []
	for t in transforms:
		fixed.append(Transform3D((t as Transform3D).basis.scaled_local(Vector3(0.78, 1.1, 0.95)), t.origin))
	scatter(parent, plant("rock_bare"), fixed, tinted(tint, 0.0))

# ------------------------------------------------------------------ scatter
## Many copies of one mesh. Large sets are split into areas so that only the ones in view are drawn.
static func scatter(parent: Node3D, m: Mesh, transforms: Array, material: Material, colors: Array = [], shadows := true,
		visibility_end := 0.0, apart := false) -> MultiMeshInstance3D:
	if RockSolids.knows(m):
		if RockSolids.loose(m) and parent.is_inside_tree() and parent.global_transform.is_equal_approx(Transform3D.IDENTITY):
			transforms = RockSolids.settle(RockSolids.name_of(m), transforms)
		RockSolids.add(parent, m, transforms)
	var cell := 45.0
	var areas := {}
	var span := Rect2(Vector2(transforms[0].origin.x, transforms[0].origin.z), Vector2.ZERO) if not transforms.is_empty() else Rect2()
	for t in transforms:
		span = span.expand(Vector2(t.origin.x, t.origin.z))
	# How far off a batch is gets measured from its middle, so one that has a range must not be wide
	var wide := maxf(span.size.x, span.size.y) > cell * 1.6 and (transforms.size() > 40 or visibility_end > 0.0 or apart)
	for i in transforms.size():
		var o: Vector3 = transforms[i].origin
		var k := Vector2i(int(floor(o.x / cell)), int(floor(o.z / cell))) if wide else Vector2i.ZERO
		if not areas.has(k):
			areas[k] = []
		areas[k].append(i)
	var last: MultiMeshInstance3D = null
	for k in areas:
		var ids: Array = areas[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = m
		mm.instance_count = ids.size()
		for i in ids.size():
			mm.set_instance_transform(i, transforms[ids[i]])
			var c: Color = colors[ids[i]] if ids[i] < colors.size() else Color.WHITE
			c.a = 1.0
			mm.set_instance_color(i, c)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = material
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if visibility_end > 0.0:
			mmi.visibility_range_end = visibility_end
			mmi.visibility_range_end_margin = 8.0
		parent.add_child(mmi)
		last = mmi
	return last
