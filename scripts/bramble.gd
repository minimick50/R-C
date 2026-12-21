extends StaticBody3D
## A thick bush of thorny vines. Swords bounce off; a flaming boomerang burns it away.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var bramble_id := ""
var radius := 2.4
var size := 1.6
var burning := false
var warned := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("hittable")
	add_to_group("brambles")
	set_meta("hit_offset", 1.1)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 3.0
	cs.shape = shape
	cs.position.y = 1.5
	add_child(cs)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(bramble_id)
	var vine := Color(0.32, 0.22, 0.2)
	var leaf := Color(0.35, 0.45, 0.22)
	for i in 22:
		var a := rng.randf() * TAU
		var d := radius * rng.randf_range(0.55, 1.0)
		var h := rng.randf_range(1.6, 2.9)
		var p := Vector3(cos(a) * d, h * 0.45, sin(a) * d)
		var tilt := Vector3(rng.randf_range(-35, 35), rng.randf() * 360.0, rng.randf_range(-35, 35))
		Toon.add(self, Toon.cyl(0.05, 0.12, h, 5), vine, p, tilt, Vector3.ONE, i % 3 == 0)
	for i in 14:
		var a := rng.randf() * TAU
		var d := radius * rng.randf_range(0.6, 1.0)
		var p := Vector3(cos(a) * d, rng.randf_range(0.6, 2.4), sin(a) * d)
		Toon.add(self, Toon.sphere(rng.randf_range(0.35, 0.6), 8, 4), leaf.darkened(rng.randf() * 0.2), p, Vector3.ZERO, Vector3(1, 0.7, 1))
	for i in 18:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * radius * 1.02, rng.randf_range(0.4, 2.6), sin(a) * radius * 1.02)
		var thorn := Toon.add(self, Toon.cyl(0.0, 0.07, 0.3, 4), Color(0.85, 0.8, 0.65), p, Vector3.ZERO, Vector3.ONE, false)
		thorn.look_at_from_position(p, p + Vector3(cos(a), 0.2, sin(a)), Vector3.UP)
		thorn.rotate_object_local(Vector3.RIGHT, -PI * 0.5)


func hit(_dir: Vector3, _dmg: int) -> void:
	if burning:
		return
	var b = main.boomerang_node
	var thrown: bool = b != null and is_instance_valid(b) and b.global_position.distance_to(global_position) < radius + 2.5
	if thrown and main.boom_fire > 0.0:
		burn()
		return
	var shot = main.hitting_shot
	if shot != null and "aflame" in shot and shot.aflame:
		burn()
		return
	main.spawn_burst(global_position + Vector3.UP * 1.2, Color(0.4, 0.5, 0.25), 6, 0.08)
	if not warned:
		warned = true
		main.hud.show_message("The thorns are too thick to cut. If only they'd burn...", 2.5)


func burn() -> void:
	burning = true
	remove_from_group("hittable")
	main.play_sfx("wind")
	if not main.brambles_burnt.has(bramble_id):
		main.brambles_burnt.append(bramble_id)
		main.save_game()
	var fire := CPUParticles3D.new()
	fire.amount = 60
	fire.lifetime = 0.8
	fire.position.y = 1.0
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire.emission_box_extents = Vector3(radius * 0.8, 1.0, radius * 0.8)
	fire.direction = Vector3.UP
	fire.spread = 20.0
	fire.gravity = Vector3(0, 3.0, 0)
	fire.initial_velocity_min = 0.8
	fire.initial_velocity_max = 2.0
	fire.scale_amount_min = 0.8
	fire.scale_amount_max = 1.6
	var qm := QuadMesh.new()
	qm.size = Vector2(0.4, 0.4)
	fire.mesh = qm
	var fm := Toon.soft(Color(1.0, 0.55, 0.12, 0.85))
	fire.material_override = fm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.4, 1.0))
	ramp.set_color(1, Color(0.5, 0.15, 0.05, 0.0))
	fire.color_ramp = ramp
	add_child(fire)
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func(): collision_layer = 0)
	for c in get_children():
		if c is MeshInstance3D:
			tw.parallel().tween_property(c, "scale", Vector3.ONE * 0.05, 1.2).set_delay(0.3)
	tw.tween_callback(func(): fire.emitting = false)
	tw.tween_interval(1.0)
	tw.tween_callback(queue_free)
