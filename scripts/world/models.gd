class_name Models
extends RefCounted
## Loads the Blender models in assets/models and dresses them in the game's materials.
## A material's name in Blender decides its surface: "<kind>_<anything>", such as paint_body, leather_strap or glow_eye.
## The kinds are the ones in Surf.KINDS, plus glow, glass, holo and lens. The Blender colour, roughness and metalness are the
## defaults; a palette can change a colour by full material name or by kind: {"paint_body": Color.RED, "glow": Color.CYAN}.
## Palette keys ending in "2" (such as "skin_body2") set the second colour, used where the model's blue vertex mask is painted.

const DIR := "res://assets/models/"
const ALIAS := {
	"dark": "plastic", "gold": "brass", "bronze": "brass", "chrome": "steel", "iron": "metal", "stone": "rock", "fabric": "cloth",
	"wool": "canvas", "tooth": "bone", "horn": "bone", "claw": "bone", "shell": "chitin", "eye": "enamel", "ceramic": "enamel",
	"porcelain": "enamel", "crystal": "ice", "leafy": "leaf", "fin": "skin", "trim": "canvas",
	"coral": "bone", "paper": "canvas", "feather": "fur", "adobe": "plaster", "tile": "tiles", "whale": "skin",
}

static var _scenes := {}
static var _glass := {}
static var _kits := {}
static var _shades := {}          # model mesh -> its one-piece shadow shape
static var _joined := {}         # the same for many() at once, by the name of the model
static var _waiting := {}
static var _tasks := {}

static func has(id: String) -> bool:
	return ResourceLoader.exists(DIR + id + ".glb")

## Makes one copy of a model. opts are passed on to every material (see Surf.make), plus shadow (bool).
const CRYSTALS := ["dress/crystals"]
const PANES := ["town/window_desert", "town/window_forge", "post/sash", "post/hatch", "post/bay", "post/rotunda"]

static func make(id: String, palette := {}, opts := {}) -> Node3D:
	if id in PANES:
		opts = opts.merged({"pane": true})
	if id in CRYSTALS:
		opts = opts.merged({"crystal": true})
	if not _scenes.has(id):
		_scenes[id] = load(DIR + id + ".glb")
	var ps: PackedScene = _scenes[id]
	var n: Node3D = ps.instantiate()
	n.name = id.get_file().to_pascal_case()
	dress(n, palette, opts)
	if id == "props/prop_campfire":
		Fire.put(n, Vector3(0, 0.2, 0), 1.35, 1.05, "warm", true)
	return n

## Makes a model and puts it in the world in one go.
static func place(parent: Node, id: String, pos := Vector3.ZERO, yaw_deg := 0.0, scale: Variant = 1.0, palette := {}, opts := {}) -> Node3D:
	var n := make(id, palette, opts)
	n.position = pos
	n.rotation.y = deg_to_rad(yaw_deg)
	n.scale = scale if scale is Vector3 else Vector3.ONE * float(scale)
	parent.add_child(n)
	return n

## Many copies of a one-part model, drawn together as one: rows of windows, streams of parcels.
static func many(parent: Node, id: String, at: Array, palette := {}, opts := {}) -> MultiMeshInstance3D:
	var one := make(id, palette, opts)
	var part := one.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var shape := part.mesh.duplicate() as ArrayMesh
	for i in shape.get_surface_count():
		shape.surface_set_material(i, part.get_active_material(i))
	one.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shape
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	if not opts.get("shadow", true):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif opts.get("one_shadow", false):
		# One plain mesh of the same shape casts it, in place of every surface by itself
		if not _joined.has(id):
			var im := _one_piece(shape)
			im.generate_lods(25.0, 60.0, [])
			var whole := im.get_mesh()
			var arr := whole.surface_get_arrays(0)
			var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			# A shadow is an outline: this many triangles show it as well as all of them
			arr[Mesh.ARRAY_INDEX] = OneShadow._thin(whole, 0, index, minf(1.0, 7000.0 / index.size()))
			var thin := ArrayMesh.new()
			thin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			_joined[id] = thin
		var dark := MultiMesh.new()
		dark.transform_format = MultiMesh.TRANSFORM_3D
		dark.mesh = _joined[id]
		dark.instance_count = at.size()
		for i in at.size():
			dark.set_instance_transform(i, at[i])
		var s := MultiMeshInstance3D.new()
		s.multimesh = dark
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(s)
	parent.add_child(m)
	return m

## The named part of a model (its origin is its hinge). Complains loudly if the model lost it.
static func part(root: Node, part_name: String) -> Node3D:
	var n := root.find_child(part_name, true, false) as Node3D
	if n == null:
		push_error("Model %s has no part called %s" % [root.name, part_name])
		n = Node3D.new()
		n.name = part_name
		root.add_child(n)
	return n

## Hangs one part of a many-part model on a node that a script moves (see tools/blender/bosses.py). Returns the mesh.
static func skin(parent: Node, id: String, part_name: String, palette := {}, pos := Vector3.ZERO) -> MeshInstance3D:
	if not _kits.has(id):
		var kit := make(id)
		_kits[id] = {}
		for n in kit.find_children("*", "MeshInstance3D", true, false):
			_kits[id][String(n.name)] = (n as MeshInstance3D).mesh
		kit.free()
	var m := MeshInstance3D.new()
	m.name = part_name.to_pascal_case()
	m.mesh = _kits[id].get(part_name)
	if m.mesh == null:
		push_error("Model %s has no part called %s" % [id, part_name])
	m.position = pos
	parent.add_child(m)
	dress(m, palette)
	return m

static var _rooms := {}

## For a model whose windows are all one piece of one material: a room behind each of them. `apart` is less than the gap between two
## windows and more than the width of one.
static func rooms(root: Node3D, part: String, color: Color, apart: float) -> void:
	for mi in Surf.meshes(root):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count() if m.mesh is ArrayMesh else 0:
			var src := m.mesh.surface_get_material(i)
			if src == null or src.resource_name != part:
				continue
			var key := "%d|%d" % [m.mesh.get_instance_id(), i]
			if not _rooms.has(key):
				_rooms[key] = _each_window(m.mesh.surface_get_arrays(i), apart)
			var glass := MeshInstance3D.new()
			glass.mesh = _rooms[key]
			glass.material_override = Surf.pane(color)
			glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.add_child(glass)

static func _each_window(a: Array, apart: float) -> ArrayMesh:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var found := []              # [a corner of it, sum of corners, how many]
	var of := PackedInt32Array()
	for p in v:
		var k := found.find_custom(func(f): return (f[0] as Vector3).distance_to(p) < apart)
		if k < 0:
			k = found.size()
			found.append([p, Vector3.ZERO, 0])
		found[k][1] += p
		found[k][2] += 1
		of.append(k)
	var home := PackedFloat32Array()
	var face := PackedFloat32Array()
	for i in v.size():
		var mid: Vector3 = found[of[i]][1] / float(found[of[i]][2])
		var out := Vector3(mid.x, mid.length() * 0.18, mid.z).normalized()
		home.append_array([mid.x, mid.y, mid.z, 1.0])
		face.append_array([out.x, out.y, out.z])
		v[i] += n[i] * 0.012
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	arr[Mesh.ARRAY_CUSTOM0] = home
	arr[Mesh.ARRAY_CUSTOM1] = face
	var out_mesh := ArrayMesh.new()
	out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return out_mesh

static func dress(root: Node, palette := {}, opts := {}) -> void:
	for mi in Surf.meshes(root):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			if src:
				m.set_surface_override_material(i, material_for(src, palette, opts))
		if not opts.get("shadow", true):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif m.mesh.get_surface_count() >= 3 and m.skin == null and m.mesh is ArrayMesh and (m.mesh as ArrayMesh).get_blend_shape_count() == 0 and not m.has_meta("shade"):
			give_shade(m)

## A model in many colours is drawn once per colour, and once more per colour for every layer of shadow. The shadow needs no
## colours, so it gets a shape of its own that is all one piece. Working out the simpler far-off versions of that shape is slow,
## so it is done in the background; until it is ready the model casts its own shadow.
static func give_shade(m: MeshInstance3D) -> void:
	m.set_meta("shade", true)
	var src := m.mesh as ArrayMesh
	if _shades.has(src):
		_hang_shade(m, _shades[src])
		return
	if _waiting.has(src):
		_waiting[src].append(m.get_instance_id())
		return
	var piece := _one_piece(src)
	if piece == null:
		_shades[src] = null
		return
	_waiting[src] = [m.get_instance_id()]
	_tasks[src] = WorkerThreadPool.add_task(_simplify.bind(piece, src))

static func _simplify(piece: ImporterMesh, src: ArrayMesh) -> void:
	piece.generate_lods(60.0, 25.0, [])
	_shade_ready.call_deferred(piece, src)

## The engine will not close while work it was given is unfinished and nobody has asked for the result.
static func finish() -> void:
	for t in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()
	_waiting.clear()

static func _shade_ready(piece: ImporterMesh, src: ArrayMesh) -> void:
	if not _tasks.has(src):
		return
	WorkerThreadPool.wait_for_task_completion(_tasks[src])
	_tasks.erase(src)
	_shades[src] = piece.get_mesh()
	for id in _waiting[src]:
		var m := instance_from_id(id) as MeshInstance3D
		if m and m.mesh == src and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			_hang_shade(m, _shades[src])
	_waiting.erase(src)

static func _hang_shade(m: MeshInstance3D, shape: ArrayMesh) -> void:
	if shape == null:
		return
	var s := MeshInstance3D.new()
	s.name = "Shade"
	s.mesh = shape
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(s, false, Node.INTERNAL_MODE_BACK)

static func _one_piece(src: ArrayMesh) -> ImporterMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for i in src.get_surface_count():
		var made := src.surface_get_material(i)
		if made and made.resource_name.get_slice("_", 0) in ["glass", "holo"]:
			continue
		if src.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		st.append_from(src, i, Transform3D.IDENTITY)
		any = true
	if not any:
		return null
	var all := st.commit_to_arrays()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
		out[k] = all[k]
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, out)
	return im

static func material_for(src: BaseMaterial3D, palette: Dictionary, opts: Dictionary) -> Material:
	var name := src.resource_name
	var kind := name.get_slice("_", 0)
	var c: Color = palette.get(name, palette.get(kind, src.albedo_color))
	match kind:
		"glow":
			if opts.get("crystal", false):
				return Surf.crystal(c)
			var e: float = src.emission_energy_multiplier if src.emission_enabled else 2.5
			return Surf.glow(c, palette.get(name + ":energy", e)) if not opts.get("pane", false) else Surf.pane(c)
		"glass", "holo":
			return see_through(kind, c if c.a < 0.99 else Color(c, 0.42 if kind == "glass" else 0.5))
		"lens":
			return Surf.make("enamel", c, 0.06, 0.1, {"model": true, "wear": 0.0, "bump": 0.0, "vary": 0.0, "spec": 0.9})
	var o := {"model": true}
	for k in opts:
		if k != "shadow" and k != "pane":
			o[k] = opts[k]
	if palette.has(name + "2") or palette.has(kind + "2"):
		o["tint2"] = palette.get(name + "2", palette.get(kind + "2", c))
	if palette.has(name + ":blush"):
		o["blush"] = palette[name + ":blush"]
	return Surf.make(ALIAS.get(kind, kind), c, src.roughness, src.metallic, o)

static func see_through(kind: String, c: Color) -> StandardMaterial3D:
	var key := kind + c.to_html()
	if _glass.has(key):
		return _glass[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if kind == "holo":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		m.roughness = 0.05
		m.metallic = 0.1
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.8
		m.rim_tint = 0.3
	_glass[key] = m
	return m
