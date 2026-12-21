extends Node3D
## Sunken treasure: glinting water you can haul treasure up from while sailing.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var salvage_id := ""
var amount := 50
var done := false
var sparkle: CPUParticles3D


func _ready() -> void:
	add_to_group("salvage")
	sparkle = CPUParticles3D.new()
	sparkle.amount = 24
	sparkle.lifetime = 1.2
	var m := QuadMesh.new()
	m.size = Vector2(0.35, 0.35)
	var mat := Toon.unshaded(Color(1.0, 0.9, 0.4, 0.9), true)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material = mat
	sparkle.mesh = m
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 2.5
	sparkle.direction = Vector3.UP
	sparkle.gravity = Vector3(0, 0.5, 0)
	sparkle.initial_velocity_min = 0.2
	sparkle.initial_velocity_max = 0.8
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.5, 1))
	c.add_point(Vector2(1, 0))
	sparkle.scale_amount_curve = c
	add_child(sparkle)


func _process(_delta: float) -> void:
	global_position.y = main.wave_height(global_position.x, global_position.z) + 0.3


func haul() -> void:
	if done:
		return
	done = true
	remove_from_group("salvage")
	sparkle.emitting = false
	var chest := Node3D.new()
	main.add_child(chest)
	chest.global_position = global_position + Vector3.DOWN * 2.0
	Toon.add(chest, Toon.box(Vector3(1.0, 0.6, 0.7)), Color(0.5, 0.32, 0.18))
	Toon.add(chest, Toon.box(Vector3(1.04, 0.1, 0.74)), Color(0.95, 0.78, 0.3), Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, false)
	main.play_sfx("splash")
	var tw := create_tween()
	tw.tween_property(chest, "global_position:y", global_position.y + 1.5, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		main.spawn_burst(chest.global_position, Color(1, 0.9, 0.4), 30, 0.14)
		main.on_salvaged(self))
	tw.tween_property(chest, "scale", Vector3.ZERO, 0.3)
	tw.tween_callback(chest.queue_free)
	tw.tween_callback(queue_free)
