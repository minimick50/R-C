extends StaticBody3D
## Training dummy for practising sword combos. Never breaks.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var size := 0.8
var wobble := 0.0
var wobble_dir := Vector3.ZERO
var body: Node3D
var hits := 0


func _ready() -> void:
	add_to_group("hittable")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.4
	sh.height = 1.8
	cs.shape = sh
	cs.position.y = 0.9
	add_child(cs)
	Toon.add(self, Toon.cyl(0.1, 0.1, 0.6, 8), Color(0.5, 0.33, 0.18), Vector3(0, 0.3, 0))
	body = Node3D.new()
	body.position.y = 0.5
	add_child(body)
	Toon.add(body, Toon.cyl(0.32, 0.36, 0.9, 12), Color(0.85, 0.75, 0.5), Vector3(0, 0.45, 0))
	Toon.add(body, Toon.box(Vector3(1.3, 0.14, 0.14)), Color(0.5, 0.33, 0.18), Vector3(0, 0.65, 0))
	Toon.add(body, Toon.sphere(0.28, 12, 6), Color(0.85, 0.75, 0.5), Vector3(0, 1.15, 0))
	Toon.add(body, Toon.cyl(0.33, 0.33, 0.05, 12), Color(0.7, 0.3, 0.25), Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, false)
	for side in [-1.0, 1.0]:
		Toon.add(body, Toon.box(Vector3(0.08, 0.02, 0.02)), Color(0.2, 0.15, 0.1), Vector3(0.1 * side, 1.18, -0.27), Vector3(0, 0, 45), Vector3.ONE, false)
		Toon.add(body, Toon.box(Vector3(0.08, 0.02, 0.02)), Color(0.2, 0.15, 0.1), Vector3(0.1 * side, 1.18, -0.27), Vector3(0, 0, -45), Vector3.ONE, false)


func hit(dir: Vector3, dmg: int) -> void:
	wobble = 1.0
	wobble_dir = dir
	hits += 1
	main.spawn_burst(global_position + Vector3.UP * 1.2, Color(1, 0.95, 0.5), 8, 0.1)
	if dmg >= 2:
		main.hud.show_message("Spin slash! Nice combo!", 1.5)


func _process(delta: float) -> void:
	wobble = move_toward(wobble, 0.0, delta * 1.5)
	var w := sin(wobble * 18.0) * wobble * 0.5
	body.rotation = Vector3(wobble_dir.z * w, 0, -wobble_dir.x * w)
