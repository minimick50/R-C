extends CharacterBody3D
## "Bogtoad": a hopping, barnacle-crusted toad that guards an island.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 3
var damage := 1
var color := Color(0.62, 0.35, 0.9)

var hop_timer := 0.0
var hurt_timer := 0.0
var dead := false
var mat: ShaderMaterial
var visual: Node3D
var face_dir := Vector3(0, 0, -1)


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	hop_timer = randf_range(0.5, 2.0)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55 * size
	cs.shape = sh
	cs.position.y = 0.55 * size
	add_child(cs)

	visual = Node3D.new()
	add_child(visual)
	visual.scale = Vector3.ONE * size
	mat = Toon.mat_unique(color, true, 0.04)
	var body := MeshInstance3D.new()
	body.mesh = Toon.sphere(0.6, 20, 10)
	body.material_override = mat
	body.position = Vector3(0, 0.5, 0.05)
	body.scale = Vector3(1.15, 0.72, 1.05)
	visual.add_child(body)
	var belly := color.lightened(0.45)
	belly.s *= 0.6
	Toon.add(visual, Toon.sphere(0.5, 16, 8), belly, Vector3(0, 0.36, -0.12), Vector3.ZERO, Vector3(1.1, 0.55, 0.95), false)
	# Wide frog mouth.
	Toon.add(visual, Toon.box(Vector3(0.86, 0.05, 0.08)), color.darkened(0.6), Vector3(0, 0.47, -0.56), Vector3(8, 0, 0), Vector3.ONE, false)
	for side in [-1.0, 1.0]:
		Toon.add(visual, Toon.box(Vector3(0.12, 0.05, 0.06)), color.darkened(0.6), Vector3(0.44 * side, 0.5, -0.48), Vector3(0, 35 * side, 18 * side), Vector3.ONE, false)
		# Eye domes on top of the head, gold eyes with slit pupils.
		var dome := Toon.add(visual, Toon.sphere(0.19, 12, 6), color, Vector3(0.27 * side, 0.82, -0.3), Vector3.ZERO, Vector3.ONE, false)
		dome.material_override = mat
		Toon.add(visual, Toon.sphere(0.13, 12, 6), Color(0.95, 0.78, 0.2), Vector3(0.29 * side, 0.86, -0.4), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(visual, Toon.box(Vector3(0.14, 0.035, 0.02)), Color(0.06, 0.04, 0.05), Vector3(0.29 * side, 0.86, -0.53), Vector3(0, 0, -10 * side), Vector3.ONE, false)
		# Haunches and front feet.
		var leg := Toon.add(visual, Toon.sphere(0.26, 12, 6), color, Vector3(0.55 * side, 0.26, 0.28), Vector3(0, -20 * side, 0), Vector3(0.75, 0.7, 1.35), false)
		leg.material_override = mat
		Toon.add(visual, Toon.sphere(0.13, 8, 4), color.darkened(0.2), Vector3(0.62 * side, 0.06, -0.05), Vector3.ZERO, Vector3(1.3, 0.45, 1.6), false)
		Toon.add(visual, Toon.sphere(0.1, 8, 4), color.darkened(0.2), Vector3(0.34 * side, 0.06, -0.5), Vector3.ZERO, Vector3(1.3, 0.45, 1.4), false)
	# Coral spines down the back, and a crust of barnacles.
	var coral := Color(0.95, 0.55, 0.45).lerp(color.lightened(0.4), 0.3)
	for k in 3:
		Toon.add(visual, Toon.cyl(0.0, 0.08, 0.26 - k * 0.05, 5), coral, Vector3(0, 0.92 - k * 0.04, -0.05 + k * 0.22), Vector3(-25 - k * 10, 0, 0), Vector3.ONE, false)
	for bp in [Vector3(0.3, 0.8, 0.25), Vector3(-0.22, 0.84, 0.15), Vector3(0.1, 0.76, 0.45), Vector3(-0.4, 0.7, 0.35)]:
		Toon.add(visual, Toon.cyl(0.04, 0.075, 0.08, 6), Color(0.86, 0.84, 0.76), bp, Vector3(bp.z * 40, 0, -bp.x * 50), Vector3.ONE, false)


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	velocity.y -= 24.0 * delta

	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var p_home := player.global_position - home
	p_home.y = 0.0
	var player_here: bool = p_home.length() < home_radius + 1.0 and not player.in_boat and player.health > 0 and main.state == "play"

	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		hop_timer -= delta
		if hop_timer <= 0.0 and hurt_timer <= 0.0:
			var dir: Vector3
			var from_home := global_position - home
			from_home.y = 0.0
			if player_here and to_p.length() < 16.0:
				dir = to_p.normalized()
				hop_timer = randf_range(0.3, 0.6)
			elif from_home.length() > home_radius * 0.7:
				dir = -from_home.normalized()
				hop_timer = randf_range(0.8, 1.6)
			else:
				dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
				hop_timer = randf_range(0.8, 2.0)
			face_dir = dir
			var spd := 4.5 / sqrt(size)
			velocity = dir * spd + Vector3.UP * 6.5
	move_and_slide()

	# Never leave the island: bounce back from the edge.
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		var n := off.normalized()
		var outward := velocity.dot(n)
		if outward > 0.0:
			velocity -= n * outward * 1.5

	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face_dir.x, -face_dir.z), clampf(10.0 * delta, 0.0, 1.0))
	var s := clampf(velocity.y * 0.035, -0.25, 0.3)
	if is_on_floor():
		s = -0.12 + sin(Time.get_ticks_msec() * 0.008) * 0.04
	visual.scale = Vector3(1.0 - s * 0.6, 1.0 + s, 1.0 - s * 0.6) * size
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))

	var dist := (player.global_position - global_position)
	if player_here and Vector2(dist.x, dist.z).length() < 0.7 * size + 0.4 and dist.y > -0.5 and dist.y < 1.4 * size:
		if player.take_damage(damage, to_p):
			velocity = -Vector3(to_p.x, 0, to_p.z).normalized() * 9.0 / sqrt(size) + Vector3.UP * 4.0
			hurt_timer = 0.3

	if global_position.y < -4.0:
		die(false)


func grapple_stun() -> void:
	hop_timer = maxf(hop_timer, 1.3)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt_timer > 0.2:
		return
	health -= dmg
	hurt_timer = 0.35
	velocity = dir * 9.0 / sqrt(size) + Vector3.UP * 5.0
	main.spawn_burst(global_position + Vector3.UP * 0.6 * size, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		die(true)


func die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.spawn_burst(global_position + Vector3.UP * 0.5 * size, color.lightened(0.3), 24, 0.22 * size)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, size)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.6, 0.1, 1.6) * size, 0.12)
	tw.tween_callback(queue_free)
