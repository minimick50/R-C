class_name Swaying
extends Node
## Rocks something hung from its own top: a bell, a sign, a lamp. Add it under the thing itself.

var reach := 0.1                 # radians either way
var pace := 1.0
var _t := 0.0

static func on(what: Node3D, p_reach: float, p_pace: float) -> Swaying:
	var s := Swaying.new()
	s.reach = p_reach
	s.pace = p_pace
	s._t = randf() * 20.0
	what.add_child(s)
	return s

func _process(delta: float) -> void:
	_t += delta * pace
	(get_parent() as Node3D).rotation.x = sin(_t) * reach * (0.7 + 0.3 * sin(_t * 0.31))
