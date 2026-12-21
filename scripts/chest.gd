extends StaticBody3D
## Treasure chest. Opened with E; gives its contents once.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var chest_id := ""
var contents := "glass"   # "glass" or "heart_container"
var amount := 50
var opened := false
var lid: Node3D
var loot: MeshInstance3D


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
	var wood := Color(0.55, 0.32, 0.18)
	var gold := Color(0.95, 0.74, 0.3)
	Toon.part(self, "chest_box", wood, Vector3.ZERO, 4)
	Toon.part(self, "chest_iron", gold)
	loot = Toon.part(self, "chest_loot", Color(1.0, 0.8, 0.32))
	loot.visible = false
	lid = Node3D.new()
	lid.position = Vector3(0, 0.7, 0.45)
	add_child(lid)
	Toon.part(lid, "chest_lid", wood.lightened(0.04), Vector3.ZERO, 4)
	Toon.part(lid, "chest_lidiron", gold)
	Toon.part(lid, "chest_lock", gold.lightened(0.12))
	Toon.part(lid, "chest_key", Color(0.16, 0.12, 0.1), Vector3.ZERO, -1, false)
	if opened:
		lid.rotation.x = -1.9


func open() -> void:
	if opened:
		return
	opened = true
	loot.visible = true
	FX.treasure(main, global_position + Vector3.UP * 0.8)
	var tw := create_tween()
	tw.tween_property(lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_property(loot, "scale", Vector3(1, 0.05, 1), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(loot.hide)
	main.on_chest_opened(self)
