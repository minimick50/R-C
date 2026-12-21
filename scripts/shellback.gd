extends CharacterBody3D
## Shellback: an armoured beetle that charges in a straight line.
## Its horned front shrugs off the sword. Block the charge with the shield
## (or bonk it with the boomerang) to stun it, then strike while it's dizzy.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.2
var health := 5
var dead := false

var mode := "watch"
var timer := 1.5
var face := Vector3(0, 0, -1)
var charge_dir := Vector3.ZERO
var hurt := 0.0
var t := 0.0
var visual: Node3D
var legs: Array = []
var stars: Node3D
var mat: ShaderMaterial
var hinted := false


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	timer = randf_range(1.0, 2.5)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.7 * size / 1.2
	cs.shape = sh
	cs.position.y = 0.7 * size / 1.2
	add_child(cs)

	visual = Node3D.new()
	add_child(visual)
	var shell := Color(0.18, 0.42, 0.38)
	mat = Toon.mat_unique(shell, true, 0.045)
	var body := MeshInstance3D.new()
	body.mesh = Toon.sphere(0.8, 18, 10)
	body.material_override = mat
	body.position = Vector3(0, 0.7, 0.1)
	body.scale = Vector3(1.0, 0.75, 1.25)
	visual.add_child(body)
	Toon.add(visual, Toon.box(Vector3(0.06, 0.05, 1.9)), Color(0.1, 0.25, 0.22), Vector3(0, 1.3, 0.1), Vector3.ZERO, Vector3.ONE, false)
	for k in 3:
		Toon.add(visual, Toon.sphere(0.16, 8, 4), Color(0.95, 0.8, 0.3), Vector3(0.35 * (k - 1), 1.18 - absf(k - 1) * 0.12, 0.55), Vector3.ZERO, Vector3(1, 0.5, 1), false)
	# Armoured head plate and the big horn.
	Toon.add(visual, Toon.sphere(0.5, 14, 8), Color(0.55, 0.5, 0.42), Vector3(0, 0.6, -0.85), Vector3.ZERO, Vector3(1.15, 0.85, 0.7))
	var horn := PrismMesh.new()
	horn.size = Vector3(0.3, 0.75, 0.3)
	Toon.add(visual, horn, Color(0.95, 0.92, 0.82), Vector3(0, 0.85, -1.25), Vector3(-60, 0, 0))
	for side in [-1.0, 1.0]:
		Toon.add(visual, Toon.sphere(0.1, 8, 4), Color(1.0, 0.85, 0.2), Vector3(0.28 * side, 0.68, -1.12), Vector3.ZERO, Vector3.ONE, false)
		for i in 3:
			var leg := Node3D.new()
			leg.position = Vector3(0.65 * side, 0.4, -0.35 + i * 0.4)
			visual.add_child(leg)
			Toon.add(leg, Toon.box(Vector3(0.45, 0.09, 0.09)), Color(0.12, 0.12, 0.14), Vector3(0.18 * side, -0.15, 0), Vector3(0, 0, -45 * side))
			legs.append(leg)
	stars = Node3D.new()
	stars.position = Vector3(0, 1.75, -0.2)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.12, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), Vector3.ZERO, Vector3.ONE, false)
	visual.scale = Vector3.ONE * size / 1.2


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	timer -= delta
	velocity.y -= 24.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var p_home: Vector3 = player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 3.0 and to_p.length() < 14.0 and not player.in_boat \
		and player.health > 0 and main.state == "play"
	var move := Vector3.ZERO
	var leg_speed := 0.0
	match mode:
		"watch":
			if aware:
				face = _turn(face, to_p.normalized(), clampf(5.0 * delta, 0.0, 1.0))
				if timer <= 0.0:
					mode = "windup"
					timer = 0.75
					main.play_sfx("squawk")
			else:
				var from_home := home - global_position
				from_home.y = 0.0
				if from_home.length() > 3.0:
					move = from_home.normalized() * 2.0
					face = _turn(face, move.normalized(), clampf(4.0 * delta, 0.0, 1.0))
					leg_speed = 10.0
				timer = maxf(timer, 0.6)
		"windup":
			face = _turn(face, to_p.normalized() if to_p.length() > 0.1 else face, clampf(6.0 * delta, 0.0, 1.0))
			leg_speed = 30.0
			if int(t * 10.0) % 3 == 0:
				main.spawn_burst(global_position + Vector3.UP * 0.2 - face * 0.5, Color(0.85, 0.8, 0.65), 2, 0.12)
			if timer <= 0.0:
				mode = "charge"
				timer = 1.4
				charge_dir = face
		"charge":
			move = charge_dir * 13.0
			face = charge_dir
			leg_speed = 40.0
			var dp: Vector3 = player.global_position - global_position
			if Vector2(dp.x, dp.z).length() < 1.5 * size and dp.y > -0.6 and dp.y < 1.8:
				var blocked: bool = player.take_damage(2, charge_dir)
				if blocked:
					_stun(2.6)
					velocity = -charge_dir * 7.0 + Vector3.UP * 5.0
					main.hud.show_message("Blocked! It's dizzy, strike now!", 2.0)
				else:
					mode = "recover"
					timer = 1.0
			elif is_on_wall() or timer <= 0.0:
				if is_on_wall():
					_stun(1.4)
					main.play_sfx("hit")
					main.shake_camera(0.2)
				else:
					mode = "recover"
					timer = 0.8
			var from_home2 := global_position - home
			from_home2.y = 0.0
			if from_home2.length() > home_radius + 2.0:
				mode = "recover"
				timer = 0.8
		"recover":
			leg_speed = 8.0
			if timer <= 0.0:
				mode = "watch"
				timer = randf_range(1.2, 2.2)
		"stunned":
			stars.rotation.y += delta * 6.0
			visual.rotation.z = sin(t * 9.0) * 0.12
			if timer <= 0.0:
				mode = "watch"
				timer = 1.0
				stars.visible = false
				visual.rotation.z = 0.0
	if mode == "charge" or hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 40.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 40.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
	move_and_slide()
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	for i in legs.size():
		legs[i].rotation.x = sin(t * leg_speed + i * 1.7) * 0.5 if leg_speed > 0.0 else 0.0
	var glow := clampf(hurt * 3.0, 0.0, 1.0)
	if mode == "windup":
		glow = maxf(glow, 0.35 + 0.35 * sin(t * 30.0))
	mat.set_shader_parameter("flash", Color(1, 1, 1, glow) if mode != "windup" or hurt > 0.0 else Color(1, 0.4, 0.3, glow))
	if global_position.y < -4.0:
		queue_free()


func counter_window() -> bool:
	return not dead and mode == "charge"


func counter_hit(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	_stun(1.8)
	hit(dir, dmg)


func _stun(time: float) -> void:
	mode = "stunned"
	timer = time
	stars.visible = true
	main.play_sfx("tick")


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	# The armoured front deflects anything weaker than a cannonball unless it's dizzy.
	var from_front: bool = face.dot(-dir) > 0.25
	if mode != "stunned" and from_front and dmg < 3:
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 0.8 + face * 0.9, Color(1.0, 0.95, 0.6), 8, 0.1)
		hurt = 0.25
		velocity = dir * 3.0
		if dmg == 1 and main.boomerang_node != null and is_instance_valid(main.boomerang_node):
			_stun(1.5)
		elif not hinted:
			hinted = true
			main.hud.show_message("Its horned shell is too hard!\nBlock its charge with your shield (hold F), then strike.", 3.5)
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 6.0 + Vector3.UP * 3.0
	main.spawn_burst(global_position + Vector3.UP * 0.8, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		remove_from_group("enemies")
		main.spawn_burst(global_position + Vector3.UP * 0.6, Color(0.4, 0.8, 0.7), 26, 0.22)
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.5)
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.5)
		main.play_sfx("pop")
		var tw := create_tween()
		tw.tween_property(visual, "scale", Vector3(1.5, 0.1, 1.5), 0.14)
		tw.tween_callback(queue_free)


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
