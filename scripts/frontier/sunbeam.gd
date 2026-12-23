class_name SunBeam
extends Node3D
## A beam of sunlight that goes from mirror to mirror. Every mirror turns an eighth of a circle when it is struck. When the beam
## finds the eye it was meant for, `reached` is called, once.

signal reached
signal turned

const LONG := 90.0

var from := Vector3.ZERO
var way := Vector3.FORWARD
var goal := Vector3.ZERO
var mirrors: Array = []          # {node, head, at, step}
var done := false
var _legs: Array[MeshInstance3D] = []
var _spark: MeshInstance3D

static func make(parent: Node3D, p_from: Vector3, p_way: Vector3, p_goal: Vector3) -> SunBeam:
	var s := SunBeam.new()
	parent.add_child(s)
	s.global_transform = Transform3D.IDENTITY
	s.from = p_from
	s.way = p_way.normalized()
	s.goal = p_goal
	for i in 8:
		var leg := Build.cyl(s, 0.16, 1.0, Build.glow(Color(1.0, 0.86, 0.5, 0.8), 3.2), Vector3.ZERO, Vector3.ZERO, -1.0, 8)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s._legs.append(leg)
	s._spark = Build.sphere(s, 0.42, Build.glow(Color(1.0, 0.92, 0.7), 5.0), Vector3.ZERO)
	s._spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s

func add_mirror(pos: Vector3, step: int) -> void:
	var n := Models.place(self, "outlands/sun_mirror", pos)
	var b := StaticBody3D.new()
	n.add_child(b)
	Build.collider_cyl(b, 1.1, 1.0, Vector3(0, 0.5, 0))
	Build.collider_box(b, Vector3(0.5, 3.0, 0.5), Vector3(0, 2.0, 0))
	var m := {"node": n, "head": n.find_child("mirror", true, false), "at": pos + Vector3.UP * 2.2, "step": step}
	mirrors.append(m)
	Knock.make(self, pos + Vector3.UP * 2.0, 1.45, func():
		if done:
			return
		m["step"] = (int(m["step"]) + 1) % 4
		Sfx.play_at("crystal", m["at"], -2.0, 0.9 + 0.12 * m["step"])
		var t := create_tween()
		t.tween_property(m["head"], "rotation:y", (m["head"] as Node3D).rotation.y + PI / 4.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(draw)
		turned.emit(), {"once": false})
	(m["head"] as Node3D).rotation.y = step * PI / 4.0

## The way a mirror looks, for one of its four settings.
static func facing(step: int) -> Vector3:
	return Vector3(sin(step * PI / 4.0), 0, cos(step * PI / 4.0))

func draw() -> void:
	var p := from
	var d := way
	var used := 0
	var hit_goal := false
	var last = null
	while used < _legs.size():
		var best := LONG
		var next = null
		for m in mirrors:
			if m == last:
				continue
			var to: Vector3 = m["at"] - p
			var along := to.dot(d)
			if along > 0.5 and along < best and (to - d * along).length() < 1.0:
				best = along
				next = m
		var g := (goal - p).dot(d)
		if g > 0.5 and g < best and (goal - p - d * g).length() < 1.1:
			best = g
			next = null
			hit_goal = true
		var end := p + d * best
		_leg(used, p, end)
		used += 1
		p = end
		if next == null:
			break
		var n := facing(next["step"])
		if absf(n.dot(d)) < 0.2:
			break                    # it meets the mirror edge on
		d = d.bounce(n)
		p = next["at"]
		last = next
	for i in range(used, _legs.size()):
		_legs[i].visible = false
	_spark.global_position = p
	if hit_goal and not done:
		done = true
		reached.emit()

func _leg(i: int, a: Vector3, b: Vector3) -> void:
	var leg := _legs[i]
	leg.visible = true
	var d := b - a
	leg.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), (a + b) * 0.5)
