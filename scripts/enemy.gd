extends CharacterBody3D
## "Gloop": a hopping jelly blob that guards an island.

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
	body.mesh = Toon.sphere(0.62, 20, 10)
	body.material_override = mat
	body.position.y = 0.55
	body.scale = Vector3(1, 0.85, 1)
	visual.add_child(body)
	for side in [-1.0, 1.0]:
		Toon.add(visual, Toon.sphere(0.17, 12, 6), Color.WHITE, Vector3(0.2 * side, 0.72, -0.45), Vector3.ZERO, Vector3(1, 1.2, 0.6), false)
		Toon.add(visual, Toon.sphere(0.08, 8, 4), Color(0.08, 0.05, 0.1), Vector3(0.2 * side, 0.7, -0.55), Vector3.ZERO, Vector3.ONE, false)
	# Grumpy brow and a little leaf sprout on top.
	Toon.add(visual, Toon.box(Vector3(0.6, 0.06, 0.06)), Color(0.15, 0.08, 0.2), Vector3(0, 0.9, -0.5), Vector3(0, 0, 0), Vector3.ONE, false)
	Toon.add(visual, Toon.cyl(0.02, 0.04, 0.3), Color(0.3, 0.55, 0.2), Vector3(0, 1.15, 0))
	Toon.add(visual, Toon.sphere(0.13, 8, 4), Color(0.45, 0.8, 0.3), Vector3(0.1, 1.3, 0), Vector3(0, 0, -30), Vector3(1.6, 0.4, 0.8))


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
