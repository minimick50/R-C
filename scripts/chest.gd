extends StaticBody3D
## Treasure chest. Opened with E; gives its contents once.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var chest_id := ""
var contents := "glass"   # "glass" or "heart_container"
var amount := 50
var opened := false
var lid: Node3D


func _ready() -> void:
	add_to_group("chests")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.4, 1.0, 1.0)
	cs.shape = sh
	cs.position.y = 0.5
	add_child(cs)
	var wood := Color(0.6, 0.35, 0.18)
	var gold := Color(0.95, 0.78, 0.3)
	Toon.add(self, Toon.box(Vector3(1.3, 0.7, 0.9)), wood, Vector3(0, 0.35, 0))
	Toon.add(self, Toon.box(Vector3(1.34, 0.12, 0.94)), gold, Vector3(0, 0.6, 0), Vector3.ZERO, Vector3.ONE, false)
	lid = Node3D.new()
	lid.position = Vector3(0, 0.7, 0.45)
	add_child(lid)
	Toon.add(lid, Toon.box(Vector3(1.3, 0.35, 0.9)), wood, Vector3(0, 0.17, -0.45))
	Toon.add(lid, Toon.box(Vector3(0.2, 0.25, 0.08)), gold, Vector3(0, 0.0, -0.92))
	if opened:
		lid.rotation.x = -1.9


func open() -> void:
	if opened:
		return
	opened = true
	var tw := create_tween()
	tw.tween_property(lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.on_chest_opened(self)
