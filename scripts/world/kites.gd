class_name Kites
extends Node3D
## Kites on long strings from the top of a mast, never still.

var _all: Array = []             # [the kite, its string, the way it leans, how long the string is, how it goes, tail beads]
var _t := 0.0

static func fly(parent: Node3D, from: Vector3, list: Array) -> Kites:
	var k := Kites.new()
	parent.add_child(k)
	k.position = from
	for g in list:
		k._make(g[0], g[1], g[2], g[3])
	return k

func _make(c: Color, two: Color, lean: float, long: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = c
	skin.roughness = 0.9
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.backlight_enabled = true
	skin.backlight = c * 0.5
	var other := skin.duplicate() as StandardMaterial3D
	other.albedo_color = two
	other.backlight = two * 0.5
	# Four leaves of a diamond, alternate colours
	for k in 4:
		var sx := 1.0 if k % 2 == 0 else -1.0
		var top := k < 2
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3.ZERO, Vector3(sx * 0.75, 0, 0), Vector3(0, 0.7 if top else -1.25, 0)]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = skin if (k == 0 or k == 3) else other
		n.add_child(m)
	var stick := Build.mat(Color(0.5, 0.36, 0.22), 0.8)
	Build.box(n, Vector3(1.5, 0.03, 0.03), stick)
	Build.box(n, Vector3(0.03, 1.95, 0.03), stick, Vector3(0, -0.27, 0))
	var tail: Array = []
	for k in 6:
		tail.append(Build.box(self, Vector3(0.26, 0.09, 0.03), skin if k % 2 == 0 else other))
	var line := Build.cyl(self, 0.012, 1.0, Build.mat(Color(0.92, 0.9, 0.84), 0.9), Vector3.ZERO, Vector3.ZERO, -1.0, 4)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_all.append([n, line, lean, long, randf() * 10.0, tail])

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 160.0:
		return
	_t += delta
	for k in _all:
		var t: float = _t * 0.8 + k[4]
		var a: float = k[2] + sin(t * 0.63) * 0.16 + sin(t * 1.7) * 0.05
		var up: float = 0.72 + sin(t * 0.9) * 0.09 + sin(t * 2.3) * 0.03
		var at := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up)) * float(k[3])
		var n: Node3D = k[0]
		n.position = at
		n.rotation = Vector3(-0.5 + sin(t * 1.9) * 0.12, a + PI, sin(t * 1.3) * 0.35)
		var line: MeshInstance3D = k[1]
		line.position = at * 0.5
		line.basis = Basis(Quaternion(Vector3.UP, at.normalized())).scaled_local(Vector3(1, at.length(), 1))
		var last := n.transform * Vector3(0, -1.25, 0)
		var tail: Array = k[5]
		for i in tail.size():
			last += Vector3(sin(t * 3.0 - i * 0.8) * 0.12, -0.3, cos(t * 2.4 - i * 0.7) * 0.12)
			(tail[i] as Node3D).position = last
			(tail[i] as Node3D).rotation = Vector3(0, t + i, sin(t * 3.0 - i) * 0.5)
