extends Node3D
## Phantom Ship cannonball: lobs toward where the boat is heading.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var velocity := Vector3.ZERO
var life := 6.0


func _ready() -> void:
	var m := Toon.add(self, Toon.sphere(0.35, 12, 6), Color(0.4, 1.0, 0.7))
	m.material_override = Toon.mat(Color(0.4, 1.0, 0.7), true, 0.04, Color(0.3, 1.0, 0.6, 0.9))


func _physics_process(delta: float) -> void:
	life -= delta
	velocity.y -= 11.0 * delta
	global_position += velocity * delta
	var tgt: Node3D = main.boat if main.player.in_boat else main.player
	var d: Vector3 = tgt.global_position + Vector3.UP * 0.8 - global_position
	if d.length() < 2.2:
		main.sea_bite(Vector3(velocity.x, 0, velocity.z).normalized())
		main.spawn_burst(global_position, Color(0.5, 1.0, 0.75), 22, 0.22)
		main.play_sfx("hit")
		queue_free()
		return
	if global_position.y < main.wave_height(global_position.x, global_position.z) or life <= 0.0:
		main.spawn_burst(global_position, Color(0.7, 1.0, 0.85), 16, 0.22)
		main.play_sfx("splash")
		queue_free()
