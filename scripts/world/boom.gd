class_name Boom
extends Node
## Lifts a barrier when Jax comes near it and lets it down behind him. Add it under the arm itself, which turns about Z.

var near := 9.0
var lifted := false
var _player: Node3D

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var arm := get_parent() as Node3D
	var want := arm.global_position.distance_to(_player.global_position) < near
	if want == lifted:
		return
	lifted = want
	Sfx.play_at("mach_door_hydraulic", arm.global_position, -6.0, 1.3)
	arm.create_tween().tween_property(arm, "rotation:z", 1.35 if want else 0.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
