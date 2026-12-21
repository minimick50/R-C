extends StaticBody3D
## Breakable barrel: smash it with the sword for sea glass.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var size := 0.8
var broken := false


func _ready() -> void:
	add_to_group("hittable")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.45
	sh.height = 1.1
	cs.shape = sh
	cs.position.y = 0.55
	add_child(cs)
	rotation.y = randf() * TAU
	Toon.add(self, Toon.cyl(0.42, 0.42, 1.1, 12), Color(0.68, 0.45, 0.25), Vector3(0, 0.55, 0))
	for y in [0.2, 0.9]:
		Toon.add(self, Toon.cyl(0.445, 0.445, 0.08, 12), Color(0.35, 0.3, 0.3), Vector3(0, y, 0), Vector3.ZERO, Vector3.ONE, false)


func hit(_dir: Vector3, _dmg: int) -> void:
	if broken:
		return
	broken = true
	remove_from_group("hittable")
	main.spawn_burst(global_position + Vector3.UP * 0.6, Color(0.68, 0.45, 0.25), 14, 0.12)
	main.play_sfx("hit")
	var roll := randf()
	if roll < 0.15 and main.player.health < main.player.max_health:
		main.spawn_pickup("heart", 1, global_position + Vector3.UP * 0.6, true)
	elif roll < 0.85:
		main.spawn_pickup("glass", 5 if randf() < 0.25 else 1, global_position + Vector3.UP * 0.6, true)
	queue_free()
