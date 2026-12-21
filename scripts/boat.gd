extends CharacterBody3D
## A little sailboat. Fastest when sailing with the wind.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var heading := 0.0
var speed := 0.0
var occupied := false
var sail_amount := 0.0
var speed_mult := 1.0
var cannon: Node3D

var visual: Node3D
var sail: Node3D
var sail_cloth: MeshInstance3D
var sail_stripe: MeshInstance3D
var flag: Node3D
var wake: CPUParticles3D


func _ready() -> void:
	collision_layer = 16
	collision_mask = 1 | 2
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.0, 1.0, 4.6)
	cs.shape = sh
	cs.position.y = 0.6
	add_child(cs)
	_build_model()


func _build_model() -> void:
	var wood := Color(0.62, 0.38, 0.2)
	var trim := Color(0.96, 0.92, 0.8)
	var dark := Color(0.4, 0.24, 0.13)
	visual = Node3D.new()
	add_child(visual)
	# Hull: a box with a pointed bow.
	Toon.add(visual, Toon.box(Vector3(1.8, 0.8, 3.2)), wood, Vector3(0, 0.3, 0.4))
	var bow := PrismMesh.new()
	bow.size = Vector3(1.8, 1.4, 0.8)
	Toon.add(visual, bow, wood, Vector3(0, 0.3, -1.6), Vector3(-90, 0, 0))
	Toon.add(visual, Toon.box(Vector3(1.9, 0.12, 3.3)), trim, Vector3(0, 0.74, 0.4))
	Toon.add(visual, Toon.box(Vector3(1.4, 0.1, 2.6)), dark, Vector3(0, 0.62, 0.5), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.box(Vector3(1.4, 0.25, 0.5)), wood, Vector3(0, 0.8, 1.3))
	# Mast and sail.
	Toon.add(visual, Toon.cyl(0.07, 0.09, 4.2), dark, Vector3(0, 2.6, -0.3))
	sail = Node3D.new()
	sail.position = Vector3(0, 2.7, -0.3)
	visual.add_child(sail)
	Toon.add(sail, Toon.box(Vector3(0.08, 0.08, 2.2)), dark, Vector3(0, -1.2, 1.05))
	sail_cloth = Toon.add(sail, Toon.box(Vector3(0.06, 2.4, 2.0)), Color(0.98, 0.97, 0.92), Vector3(0, 0.05, 1.05))
	sail_stripe = Toon.add(sail, Toon.box(Vector3(0.07, 0.4, 2.0)), Color(0.2, 0.45, 0.9), Vector3(0, 0.3, 1.05), Vector3.ZERO, Vector3.ONE, false)
	# Wind flag on top of the mast.
	flag = Node3D.new()
	flag.position = Vector3(0, 4.7, -0.3)
	visual.add_child(flag)
	Toon.add(flag, Toon.box(Vector3(0.04, 0.35, 0.7)), Color(0.95, 0.3, 0.25), Vector3(0, 0, 0.35))

	# Little bow cannon.
	cannon = Node3D.new()
	cannon.position = Vector3(0, 0.95, -1.5)
	visual.add_child(cannon)
	Toon.add(cannon, Toon.box(Vector3(0.6, 0.25, 0.6)), Color(0.4, 0.24, 0.13), Vector3(0, -0.05, 0))
	Toon.add(cannon, Toon.cyl(0.16, 0.2, 0.9, 10), Color(0.18, 0.18, 0.22), Vector3(0, 0.15, -0.3), Vector3(-80, 0, 0))

	wake = CPUParticles3D.new()
	wake.amount = 60
	wake.lifetime = 1.6
	wake.local_coords = false
	wake.emitting = false
	var m := SphereMesh.new()
	m.radius = 0.25
	m.height = 0.3
	m.radial_segments = 6
	m.rings = 3
	m.material = Toon.unshaded(Color(0.95, 0.98, 1.0))
	wake.mesh = m
	wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wake.emission_box_extents = Vector3(0.8, 0.0, 0.2)
	wake.direction = Vector3(0, 0.2, 1)
	wake.spread = 25.0
	wake.gravity = Vector3.ZERO
	wake.initial_velocity_min = 0.5
	wake.initial_velocity_max = 1.5
	wake.scale_amount_min = 0.6
	wake.scale_amount_max = 1.4
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	wake.scale_amount_curve = c
	wake.position = Vector3(0, 0.15, 2.2)
	add_child(wake)


func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))


func wind_alignment() -> float:
	return clampf(forward().dot(main.wind_dir) * 0.5 + 0.5, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	var target := 0.0
	if occupied and main.state == "play":
		var steer := Input.get_axis("move_right", "move_left")
		heading += steer * 1.3 * delta
		var throttle := Input.get_axis("move_back", "move_forward")
		if throttle > 0.1:
			target = lerpf(4.0, 22.0, wind_alignment()) * throttle * speed_mult
		elif throttle < -0.1:
			target = -3.0
		sail_amount = move_toward(sail_amount, 1.0 if throttle > 0.1 else 0.0, 2.0 * delta)
	else:
		sail_amount = move_toward(sail_amount, 0.0, 2.0 * delta)
	speed = move_toward(speed, target, (6.0 if absf(target) > absf(speed) else 8.0) * delta)

	rotation.y = heading
	var drift := Vector3.ZERO
	for wp in get_tree().get_nodes_in_group("whirlpools"):
		drift += wp.pull_on(global_position)
		if occupied:
			wp.check_bite(self)
	if drift.length() > 0.1:
		heading += drift.normalized().cross(forward()).y * -0.6 * delta
	velocity = forward() * speed + drift
	move_and_slide()
	if get_slide_collision_count() > 0:
		speed *= 0.6

	var x := global_position.x
	var z := global_position.z
	global_position.y = main.wave_height(x, z) - 0.25
	var f := forward()
	var r := f.cross(Vector3.UP)
	var pitch: float = (main.wave_height(x + f.x * 2.0, z + f.z * 2.0) - main.wave_height(x - f.x * 2.0, z - f.z * 2.0)) * 0.25
	var roll: float = (main.wave_height(x + r.x, z + r.z) - main.wave_height(x - r.x, z - r.z)) * 0.4
	visual.rotation = Vector3(pitch + speed * 0.004, 0, -roll)

	# Sail swings to catch the wind; flag always points downwind.
	var local_wind: Vector3 = global_transform.basis.inverse() * main.wind_dir
	var wind_ang := atan2(-local_wind.x, -local_wind.z)
	flag.rotation.y = lerp_angle(flag.rotation.y, wind_ang + PI, clampf(5.0 * delta, 0.0, 1.0))
	sail.rotation.y = lerp_angle(sail.rotation.y, clampf(wind_ang + PI, -1.2, 1.2) * 0.5, clampf(2.0 * delta, 0.0, 1.0))
	sail.scale = Vector3(1.0 + sail_amount * 3.0 * wind_alignment(), lerpf(0.25, 1.0, sail_amount), 1.0)
	sail.position.y = lerpf(3.6, 2.7, sail_amount)

	wake.emitting = absf(speed) > 3.0


func recoil() -> void:
	var tw := create_tween()
	tw.tween_property(cannon, "position:z", -1.2, 0.05)
	tw.tween_property(cannon, "position:z", -1.5, 0.3)


func set_golden(on: bool) -> void:
	if not on:
		return
	sail_cloth.material_override = Toon.mat(Color(1.0, 0.86, 0.4), true, 0.035, Color(1.0, 0.8, 0.3, 0.25))
	sail_stripe.material_override = Toon.mat(Color(0.95, 0.35, 0.25), false)


func set_sail(cloth: Color, stripe: Color) -> void:
	sail_cloth.material_override = Toon.mat(cloth, true, 0.035)
	sail_stripe.material_override = Toon.mat(stripe, false)
