extends MeshInstance3D
## A ribbon of foam laid along a hull's path: it spreads and breaks up as it
## ages. Also owns the foam collar around the hull at the waterline.

const FOAM_SHADER = preload("res://shaders/wake_foam.gdshader")
const LIFE := 7.0
const STEP := 0.7

var main: Node
var src: Node3D
var back := 2.8
var width := 0.8
var spread := 1.0
var pts: Array = []
var mat: ShaderMaterial
var collar_mat: ShaderMaterial
var am := ArrayMesh.new()
var last_pos := Vector3.ZERO
var speed := 0.0
var collar_scale := 1.0


static func attach(main_node: Node, ship: Node3D, stern_back: float, half_width: float, outline: PackedVector2Array, collar := 1.0) -> Node:
	## outline: the hull's waterline, right side from bow to stern (x, z), local.
	var tr = load("res://scripts/wake_trail.gd").new()
	tr.main = main_node
	tr.src = ship
	tr.back = stern_back
	tr.width = half_width
	tr.collar_scale = collar
	ship.add_child(tr)
	tr._build_collar(outline)
	return tr


static func ship_outline(half_len: float, half_beam: float, center_z := 0.0, bow_frac := 0.45) -> PackedVector2Array:
	## A plain hull waterline: a pointed bow at -z, a rounded stern at +z.
	var out := PackedVector2Array()
	for i in 17:
		var z := lerpf(-half_len, half_len, float(i) / 16.0)
		var k := (z + half_len) / (2.0 * half_len)
		var w: float
		if k < bow_frac:
			w = half_beam * sin(k / bow_frac * PI * 0.5)
		else:
			w = half_beam * lerpf(1.0, 0.8, (k - bow_frac) / (1.0 - bow_frac))
		out.append(Vector2(w, z + center_z))
	return out


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = am
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat = ShaderMaterial.new()
	mat.shader = FOAM_SHADER
	mat.set_shader_parameter("mode", 0)
	material_override = mat
	_register(mat)
	last_pos = src.global_position


func _register(m: ShaderMaterial) -> void:
	if main and "foam_mats" in main:
		main.foam_mats.append(m)


func _exit_tree() -> void:
	if main and "foam_mats" in main:
		main.foam_mats.erase(mat)
		main.foam_mats.erase(collar_mat)


func _build_collar(outline: PackedVector2Array) -> void:
	if outline.size() < 2:
		return
	var loop: Array = []
	for p in outline:
		loop.append(p)
	for i in range(outline.size() - 1, -1, -1):
		loop.append(Vector2(-outline[i].x, outline[i].y))
	var n := loop.size()
	var zmin: float = outline[0].y
	var zmax: float = outline[outline.size() - 1].y
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n + 1:
		var p: Vector2 = loop[i % n]
		var a: Vector2 = loop[(i - 1 + n) % n]
		var b: Vector2 = loop[(i + 1) % n]
		var tan := (b - a).normalized()
		var nrm := Vector2(tan.y, -tan.x)
		if nrm.dot(p - Vector2(0, (zmin + zmax) * 0.5)) < 0.0:
			nrm = -nrm
		var bow := clampf(1.0 - (p.y - zmin) / maxf(zmax - zmin, 0.01) * 1.6, 0.0, 1.0)
		var reach := (0.7 + bow * 1.1) * collar_scale
		verts.append(Vector3(p.x - nrm.x * 0.05, 0, p.y - nrm.y * 0.05))
		verts.append(Vector3(p.x + nrm.x * reach, 0, p.y + nrm.y * reach))
		uvs.append(Vector2(float(i) / n, 0.0))
		uvs.append(Vector2(float(i) / n, 1.0))
		cols.append(Color(bow, 0, 0, 1))
		cols.append(Color(bow, 0, 0, 1))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	var cm := ArrayMesh.new()
	cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	collar_mat = ShaderMaterial.new()
	collar_mat.shader = FOAM_SHADER
	collar_mat.set_shader_parameter("mode", 1)
	mi.material_override = collar_mat
	src.add_child.call_deferred(mi)
	_register(collar_mat)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(src):
		queue_free()
		return
	var pos := src.global_position
	var moved := Vector3(pos.x - last_pos.x, 0, pos.z - last_pos.z)
	last_pos = pos
	var fwd := -src.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var v := moved.dot(fwd) / maxf(delta, 0.0001)
	if moved.length() > 6.0:
		pts.clear()
		v = 0.0
	speed = lerpf(speed, v, clampf(delta * 4.0, 0.0, 1.0))
	var k := clampf((absf(speed) - 1.5) / 8.0, 0.0, 1.0)
	if collar_mat:
		collar_mat.set_shader_parameter("speed_k", k)
	var stern := pos - fwd * back
	stern.y = 0.0
	for p in pts:
		p[2] += delta
	while not pts.is_empty() and pts[0][2] > LIFE:
		pts.pop_front()
	if k > 0.02 and (pts.is_empty() or (pts[-1][0] as Vector3).distance_to(stern) > STEP):
		pts.append([stern, fwd.cross(Vector3.UP).normalized(), 0.0, k])
	_rebuild(stern, fwd, k)


func _rebuild(stern: Vector3, fwd: Vector3, k: float) -> void:
	am.clear_surfaces()
	var list: Array = pts.duplicate()
	if k > 0.02:
		list.append([stern, fwd.cross(Vector3.UP).normalized(), 0.0, k])
	if list.size() < 2:
		return
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for p in list:
		var age: float = p[2]
		var hw: float = width + age * spread
		var r: Vector3 = p[1]
		var a: float = clampf(age / LIFE, 0.0, 1.0)
		verts.append(p[0] - r * hw)
		verts.append(p[0] + r * hw)
		uvs.append(Vector2(0.0, a))
		uvs.append(Vector2(1.0, a))
		cols.append(Color(1, 1, 1, p[3]))
		cols.append(Color(1, 1, 1, p[3]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arr)
