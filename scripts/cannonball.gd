extends Node3D
## Boat cannonball: arcs through the air, smashes anything hittable.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var velocity := Vector3.ZERO
var life := 4.0


func _ready() -> void:
	Toon.add(self, Toon.sphere(0.28, 12, 6), Color(0.15, 0.15, 0.2))


func _physics_process(delta: float) -> void:
	life -= delta
	velocity.y -= 11.0 * delta
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	global_position = to
	for e in get_tree().get_nodes_in_group("hittable"):
		var d: Vector3 = e.global_position - global_position
		var flat := Vector2(d.x, d.z).length()
		if flat < 1.6 + e.size * 0.6 and d.y > -3.5 and d.y < 1.0:
			e.hit(velocity.normalized() * Vector3(1, 0, 1), 3)
			_explode()
			return
	if hit:
		global_position = hit.position
		_explode()
	elif global_position.y < main.wave_height(global_position.x, global_position.z) or life <= 0.0:
		main.spawn_burst(global_position, Color(0.9, 0.97, 1.0), 16, 0.22)
		main.play_sfx("splash")
		queue_free()


func _explode() -> void:
	main.spawn_burst(global_position, Color(1.0, 0.75, 0.3), 20, 0.2)
	main.play_sfx("hit")
	queue_free()
