class_name RangeTarget
extends StaticBody3D
## Kito's practice targets. Fall over when hit by a bolt.

var index := 0
var down := false
var on_hit: Callable
var _board: Node3D

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("damageable")
	Build.box(self, Vector3(0.15, 1.6, 0.15), Build.mat(Color(0.32, 0.22, 0.14)), Vector3(0, 0.8, 0))
	_board = Build.pivot(self, Vector3(0, 1.0, 0))
	var colors := [Color(0.95, 0.95, 0.9), Color(0.9, 0.25, 0.2), Color(0.95, 0.95, 0.9), Color(0.9, 0.25, 0.2)]
	for i in 4:
		Build.cyl(_board, 0.6 - i * 0.14, 0.08 + i * 0.01, Build.mat(colors[i]), Vector3(0, 0.6, 0), Vector3(90, 0, 0), -1.0, 20)
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.3, 1.3, 0.3)
	shape.shape = b
	shape.position = Vector3(0, 1.6, 0)
	add_child(shape)
	if down:
		_board.rotation_degrees.x = -85

func take_damage(_amount: float, _from: Vector3, kind := "") -> void:
	if down:
		return
	if kind != "bolt":
		Game.say("Kito", "Crossbow, courier. Press 2.")
		return
	down = true
	Sfx.play("clang", -2.0, 1.3)
	FX.sparks(_board.global_position + Vector3.UP * 0.6, Color(1, 0.9, 0.6), 12, 4.0)
	var t := create_tween()
	t.tween_property(_board, "rotation_degrees:x", -85.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if on_hit.is_valid():
		on_hit.call(index)
