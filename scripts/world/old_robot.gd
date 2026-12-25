class_name OldRobot
extends Node3D
## A robot that has stopped working for Krell: the same models that Jax fights, faded, with something of its own to do and to say.
## It is nobody's enemy and nothing hits it. It turns its head to whoever comes by, breathes a little, and nods while it talks.

static var faces := {}           # name -> [model, colours, how high its face is, how far off to look at it from]: for the picture in a conversation
static var here := {}            # name -> the robot

var head: Node3D
var body: Node3D
var arms: Array[Node3D] = []
var rotors: Array[Node3D] = []
var busy := 0.0                  # how fast its hands go
var _t := randf() * 9.0
var _look := 0.0
var _tall := 1.5
var _rest := {}
var _name: Label3D
var _w: Node3D

static func make(parent: Node3D, w: Node3D, id: String, who: String, what: String, pos: Vector3, yaw: float, size: float,
		palette: Dictionary, talk: Callable) -> OldRobot:
	var r := OldRobot.new()
	r._w = w
	parent.add_child(r)
	r.global_position = pos
	r.rotation_degrees.y = yaw
	var m := Models.make(id, palette)
	m.scale = Vector3.ONE * size
	r.add_child(m)
	r.body = m.find_child("body", true, false) as Node3D
	r.head = m.find_child("head", true, false) as Node3D
	for n in ["arm_l", "arm_r"]:
		if m.find_child(n, true, false):
			r.arms.append(m.find_child(n, true, false))
	for n in ["rotor_l", "rotor_r"]:
		if m.find_child(n, true, false):
			r.rotors.append(m.find_child(n, true, false))
	for n: Node3D in [r.body, r.head] + r.arms:
		if n:
			r._rest[n] = n.transform
	var box := AABB()
	for g: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var b := r.global_transform.affine_inverse() * g.global_transform * g.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	var solid := StaticBody3D.new()
	r.add_child(solid)
	Build.collider_cyl(solid, maxf(0.45, box.size.x * 0.32), maxf(box.end.y, 0.8), Vector3(0, maxf(box.end.y, 0.8) * 0.5, 0))
	var tall := box.end.y / size
	faces[who] = [id, palette, tall * 0.72, 1.3 + tall * 0.75]
	here[who] = r
	r._tall = box.end.y
	r._name = Build.label(r, "%s\n%s" % [who, what], Vector3(0, box.end.y + 0.45, 0), Color(1, 1, 1), 36)
	r._name.visible = false
	Interactable.create(r, Vector3(0, 1.0, 0), "Talk to " + who, talk, box.size.x * 0.4 + 2.2)
	return r

func face_at() -> Vector3:
	return global_position + Vector3.UP * _tall * 0.72

func _process(delta: float) -> void:
	_t += delta
	var player: Node3D = _w.get("player")
	if player == null:
		return
	var to := to_local(player.global_position)
	var near := to.length() < 9.0
	_name.visible = near and not _w.dialogue.active
	if to.length() > 60.0:
		return
	var want := clampf(atan2(to.x, to.z), -1.1, 1.1) if near and to.z > -2.0 else sin(_t * 0.23) * 0.35
	_look = lerpf(_look, want, clampf(delta * 3.0, 0.0, 1.0))
	if body:
		var b: Transform3D = _rest[body]
		body.transform = b.translated(Vector3(0, sin(_t * 1.5) * 0.018, 0))
		body.rotation.y = b.basis.get_euler().y + _look * (0.25 if head else 0.6)
	if head:
		var h: Transform3D = _rest[head]
		head.transform = h.rotated_local(Vector3.UP, _look * 0.75).rotated_local(Vector3.RIGHT,
			sin(_t * 0.7) * 0.04 + (sin(_t * 9.0) * 0.05 if near and _w.dialogue.active else 0.0))
	for i in arms.size():
		var a: Transform3D = _rest[arms[i]]
		arms[i].transform = a.rotated_local(Vector3.RIGHT, sin(_t * (1.1 + busy * 6.0) + i * PI) * (0.05 + busy * 0.16) - busy * 0.7)
	for r in rotors:
		r.rotate_y(delta * (1.2 + busy * 4.0))
