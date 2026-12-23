class_name Bouncer
extends Node3D
## Springs Jax into the air when he lands on it. The higher he falls from, the higher it throws him, up to a point.

var power := 17.0
var radius := 1.5
var push := Vector3.ZERO         # sideways, for the ones that lean
var on_bounce := Callable()
var shape: Node3D                # squashes when it is used
var _player: Player
var _rest := 0.0

static func make(parent: Node3D, pos: Vector3, p_radius: float, p_power: float, p_push := Vector3.ZERO) -> Bouncer:
	var b := Bouncer.new()
	b.radius = p_radius
	b.power = p_power
	b.push = p_push
	b.add_to_group("bouncer")
	parent.add_child(b)
	b.global_position = pos
	return b

func _physics_process(delta: float) -> void:
	_rest -= delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var d := _player.global_position - global_position
	if _rest > 0.0 or absf(d.y) > 0.75 or _player.velocity.y > 2.0 or Vector2(d.x, d.z).length() > radius:
		return
	_rest = 0.35
	_player.bounce(Vector3(push.x, power, push.z))
	Sfx.play_at("jax_jump_spring", global_position, 2.0, 0.8)
	FX.ring(global_position + Vector3.UP * 0.2, Color(1.0, 0.9, 0.7), radius * 1.6, 0.3)
	if shape:
		var t := shape.create_tween()
		t.tween_property(shape, "scale", Vector3(1.25, 0.6, 1.25), 0.06)
		t.tween_property(shape, "scale", Vector3(0.85, 1.25, 0.85), 0.12)
		t.tween_property(shape, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if on_bounce.is_valid():
		on_bounce.call()
