class_name Sweeper
extends Node3D
## A sorting arm that goes round and round at shin height, meant for parcels. Jump it.

const REACH := 6.7

var rate := 1.3
var damage := 9.0
var angle := 0.0
var _arm: Node3D
var _player: Player
var _rest := 0.0

static func make(parent: Node3D, pos: Vector3, p_rate: float, palette := {}) -> Sweeper:
	var s := Sweeper.new()
	s.rate = p_rate
	s.position = pos
	parent.add_child(s)
	s._arm = Models.place(s, "undermail/sweeper", Vector3.ZERO, 0.0, 1.0, palette)
	var b := StaticBody3D.new()
	s.add_child(b)
	Build.collider_cyl(b, 1.25, 1.8, Vector3(0, 0.9, 0))
	return s

## How far an arm still has to turn before it gets to this place (radians, always ahead of it).
func ahead(p: Vector3) -> float:
	var q := to_local(p)
	var a := atan2(-q.z, q.x) - angle
	return fposmod(a * signf(rate), PI)

func _physics_process(delta: float) -> void:
	angle = wrapf(angle + rate * delta, -PI, PI)
	_arm.rotation.y = angle
	_rest -= delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var q := to_local(_player.global_position)
	var r := Vector2(q.x, q.z).length()
	if _rest > 0.0 or r > REACH + 0.25 or q.y > 0.95 or q.y < -0.5:
		return
	var gap := absf(angle_difference(atan2(-q.z, q.x), angle))
	gap = minf(gap, PI - gap)
	if gap * r < 0.16 + 0.34:
		_rest = 0.8
		var round_ := Vector3(-q.z, 0, q.x).normalized() * -signf(rate)
		var out := (round_ + Vector3(q.x, 0, q.z).normalized() * 0.45).normalized()
		_player.take_damage(damage, _player.global_position)
		_player.shove(global_basis * (out * 11.0) + Vector3.UP * 5.0)
		Sfx.play_at("imp_body_heavy", _player.global_position, -2.0)
