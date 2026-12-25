class_name TrackRun
extends Node3D
## A caterpillar track that really goes round: links laid nose to tail along an oval, the wheels inside it, and roll(), which moves the lot by
## as many metres as the machine has gone. Its wheels are `half` to either side of its middle and turn on circles of `radius`.

var _half := 1.95
var _radius := 1.0
var _wheel_r := 0.8
var _links: MultiMesh
var _wheels: Array[Node3D] = []
var _rollers: Array[Node3D] = []
var _gone := 0.0

## kit: the model that has "link", "wheel" and "roller" in it.
static func make(parent: Node3D, kit: String, at: Vector3, half: float, radius: float, palette := {}) -> TrackRun:
	var t := TrackRun.new()
	parent.add_child(t)
	t.position = at
	t._half = half
	t._radius = radius
	for s in [-1.0, 1.0]:
		t._wheels.append(Models.skin(t, kit, "wheel", palette, Vector3(0, 0, half * s)))
	for z in [-half * 0.56, 0.0, half * 0.56]:
		t._rollers.append(Models.skin(t, kit, "roller", palette, Vector3(0, 0.42 - radius, z)))
	var one := Models.skin(t, kit, "link", palette)
	var mesh := one.mesh.duplicate() as ArrayMesh
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, one.get_active_material(i))
	one.free()
	t._links = MultiMesh.new()
	t._links.transform_format = MultiMesh.TRANSFORM_3D
	t._links.mesh = mesh
	t._links.instance_count = roundi(t._long() / 0.47)
	var m := MultiMeshInstance3D.new()
	m.multimesh = t._links
	t.add_child(m)
	t.roll(0.0)
	return t

func _long() -> float:
	return _half * 4.0 + TAU * _radius

## Where a link is after `s` metres along the oval, starting at the back of the top run and going forward: the way it faces lies along the run.
func _place(s: float) -> Transform3D:
	s = fposmod(s, _long())
	var side := _half * 2.0
	var bend := PI * _radius
	var a := 0.0
	var at := Vector3.ZERO
	if s < side:
		at = Vector3(0, _radius, s - _half)
	elif s < side + bend:
		a = (s - side) / _radius
		at = Vector3(0, cos(a) * _radius, _half + sin(a) * _radius)
	elif s < side * 2.0 + bend:
		a = PI
		at = Vector3(0, -_radius, _half - (s - side - bend))
	else:
		a = PI + (s - side * 2.0 - bend) / _radius
		at = Vector3(0, cos(a) * _radius, -_half + sin(a) * _radius)
	# The tread is modelled below a link, and has to point away from the wheels
	return Transform3D(Basis(Vector3.RIGHT, a) * Basis(Vector3.BACK, PI), at)

## Forward is towards +Z: the links on top run that way, twice as fast as the machine, and those on the ground stand still on it.
func roll(metres: float) -> void:
	_gone += metres
	var n := _links.instance_count
	for i in n:
		_links.set_instance_transform(i, _place(_gone + _long() * i / n))
	for w in _wheels:
		w.rotation.x = _gone / _radius
	for w in _rollers:
		w.rotation.x = _gone / 0.42
