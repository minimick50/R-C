class_name Turning
extends Node
## Keeps something turning: a rotor, a lamp, wind cups. Add it under the thing itself.

var axis := Vector3.UP
var rate := 1.0                  # radians a second
var gust := 0.0                  # how much the rate comes and goes
var _t := 0.0

static func on(what: Node3D, p_axis: Vector3, p_rate: float, p_gust := 0.0) -> Turning:
	var t := Turning.new()
	t.axis = p_axis
	t.rate = p_rate
	t.gust = p_gust
	t._t = randf() * 20.0
	what.add_child(t)
	return t

func _process(delta: float) -> void:
	_t += delta
	(get_parent() as Node3D).rotate_object_local(axis, rate * (1.0 + sin(_t * 0.7) * gust) * delta)
