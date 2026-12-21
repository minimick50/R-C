extends Node3D
## Tidecoil water bomb: a lobbed ball of sea water that soaks the boat.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var velocity := Vector3.ZERO
var life := 6.0
var color := Color(0.35, 0.7, 1.0)


func _ready() -> void:
	var m := Toon.add(self, Toon.sphere(0.45, 12, 6), color)
	m.material_override = Toon.mat(color, true, 0.04, Color(color.r + 0.05, color.g + 0.05, color.b, 0.5))
	Toon.add(self, Toon.sphere(0.2, 8, 4), color.lightened(0.6), Vector3(0.15, 0.2, -0.15), Vector3.ZERO, Vector3.ONE, false)


func _physics_process(delta: float) -> void:
	life -= delta
	velocity.y -= 11.0 * delta
	global_position += velocity * delta
	rotation.x += delta * 6.0
	var tgt: Node3D = main.boat if main.player.in_boat else main.player
	var d: Vector3 = tgt.global_position + Vector3.UP * 0.8 - global_position
	if d.length() < 2.3:
		main.sea_bite(Vector3(velocity.x, 0, velocity.z).normalized())
		main.spawn_burst(global_position, Color(0.6, 0.85, 1.0), 26, 0.25)
		main.play_sfx("splash")
		queue_free()
		return
	if global_position.y < main.wave_height(global_position.x, global_position.z) or life <= 0.0:
		main.spawn_burst(global_position, Color(0.85, 0.95, 1.0), 18, 0.25)
		main.play_sfx("splash")
		queue_free()
