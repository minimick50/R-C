extends CharacterBody3D
## Redsail pirate: walks up, raises a cutlass, then slashes. Parries plain
## sword hits from the front half the time. Block the slash with the shield
## and the pirate staggers, wide open.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 4
var dead := false

var mode := "idle"
var timer := 1.0
var face := Vector3(0, 0, -1)
var hurt := 0.0
var t := 0.0
var visual: Node3D
var arm: Node3D
var legs: Array = []
var mats: Array = []
var stars: Node3D
var parry_hinted := false


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var skin := Color(0.9, 0.68, 0.5)
	var shirt := Color(0.95, 0.95, 0.9)
	var stripe := Color(0.8, 0.15, 0.15)
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.17 * side, 0.6, 0)
		visual.add_child(leg)
		_part(leg, Toon.box(Vector3(0.24, 0.55, 0.26)), Color(0.25, 0.22, 0.35), Vector3(0, -0.28, 0))
		_part(leg, Toon.box(Vector3(0.26, 0.15, 0.34)), Color(0.15, 0.1, 0.08), Vector3(0, -0.55, -0.04))
		legs.append(leg)
	_part(visual, Toon.cyl(0.36, 0.42, 0.75, 14), shirt, Vector3(0, 0.98, 0))
	for k in 3:
		_part(visual, Toon.cyl(0.4 - k * 0.02, 0.41 - k * 0.02, 0.08, 14), stripe, Vector3(0, 0.75 + k * 0.22, 0))
	_part(visual, Toon.cyl(0.43, 0.43, 0.1, 14), Color(0.3, 0.2, 0.1), Vector3(0, 0.66, 0))
	_part(visual, Toon.box(Vector3(0.14, 0.1, 0.05)), Color(1.0, 0.8, 0.3), Vector3(0, 0.66, -0.43))
	# Off-hand arm.
	_part(visual, Toon.capsule(0.1, 0.55), skin, Vector3(-0.47, 1.0, 0), Vector3(0, 0, -20))
	# Sword arm swings from the shoulder.
	arm = Node3D.new()
	arm.position = Vector3(0.45, 1.25, 0)
	visual.add_child(arm)
	_part(arm, Toon.capsule(0.1, 0.55), skin, Vector3(0, -0.25, 0))
	var blade := Node3D.new()
	blade.position = Vector3(0, -0.52, -0.05)
	arm.add_child(blade)
	_part(blade, Toon.box(Vector3(0.2, 0.06, 0.1)), Color(1.0, 0.8, 0.3), Vector3.ZERO)
	_part(blade, Toon.box(Vector3(0.05, 0.08, 0.75)), Color(0.85, 0.88, 0.92), Vector3(0, 0, -0.45))
	_part(blade, Toon.box(Vector3(0.05, 0.06, 0.2)), Color(0.85, 0.88, 0.92), Vector3(0, 0.04, -0.85), Vector3(20, 0, 0))
	var head := Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	visual.add_child(head)
	_part(head, Toon.sphere(0.33, 16, 8), skin)
	_part(head, Toon.sphere(0.34, 14, 7), stripe, Vector3(0, 0.1, 0.03), Vector3.ZERO, Vector3(1, 0.65, 1))
	_part(head, Toon.box(Vector3(0.1, 0.3, 0.06)), stripe, Vector3(0.1, 0.0, 0.34), Vector3(20, 0, 25))
	_part(head, Toon.sphere(0.06, 8, 4), Color(0.08, 0.06, 0.1), Vector3(0.12, 0.02, -0.3), Vector3.ZERO, Vector3(1, 1.2, 0.5))
	_part(head, Toon.sphere(0.09, 8, 4), Color(0.1, 0.1, 0.1), Vector3(-0.12, 0.02, -0.29), Vector3.ZERO, Vector3(1, 1, 0.4))
	_part(head, Toon.box(Vector3(0.6, 0.03, 0.03)), Color(0.1, 0.1, 0.1), Vector3(0, 0.08, -0.25), Vector3(0, 0, -25))
	_part(head, Toon.sphere(0.2, 10, 5), Color(0.25, 0.15, 0.1), Vector3(0, -0.2, -0.2), Vector3.ZERO, Vector3(1.2, 0.8, 0.7))
	stars = Node3D.new()
	stars.position = Vector3(0, 2.15, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3.ZERO, Vector3.ONE, false)
	timer = randf_range(0.5, 1.5)


func _part(parent: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color, true, 0.035)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	mats.append(m)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var p_home: Vector3 = player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 2.0 and dist < 15.0 and not player.in_boat \
		and player.health > 0 and main.state == "play"
	var move := Vector3.ZERO
	var arm_goal := 0.3
	match mode:
		"idle":
			if aware:
				mode = "approach"
				main.play_sfx("squawk")
			else:
				var from_home := home - global_position
				from_home.y = 0.0
				if from_home.length() > 3.0:
					move = from_home.normalized() * 2.0
					face = move.normalized()
		"approach":
			if not aware:
				mode = "idle"
			elif dist > 2.1:
				move = to_p.normalized() * 3.4
				face = _turn(face, to_p.normalized(), clampf(8.0 * delta, 0.0, 1.0))
			elif timer <= 0.0:
				mode = "windup"
				timer = 0.55
			else:
				face = _turn(face, to_p.normalized(), clampf(8.0 * delta, 0.0, 1.0))
		"windup":
			arm_goal = -2.6
			face = _turn(face, to_p.normalized() if dist > 0.1 else face, clampf(5.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_slash(to_p, dist)
		"slash":
			arm_goal = 1.3
			if timer <= 0.0:
				mode = "approach"
				timer = randf_range(0.6, 1.2)
		"staggered":
			arm_goal = 0.9
			stars.rotation.y += delta * 6.0
			visual.rotation.z = sin(t * 9.0) * 0.12
			if timer <= 0.0:
				mode = "approach"
				timer = 0.8
				stars.visible = false
				visual.rotation.z = 0.0
	if hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 30.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	move_and_slide()
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	arm.rotation.x = lerpf(arm.rotation.x, arm_goal, clampf((30.0 if mode == "slash" else 10.0) * delta, 0.0, 1.0))
	var walking := Vector2(velocity.x, velocity.z).length() > 0.5
	for i in legs.size():
		legs[i].rotation.x = sin(t * 12.0 + i * PI) * 0.6 if walking else 0.0
	var glow := clampf(hurt * 3.0, 0.0, 1.0)
	var col := Color(1, 1, 1, glow)
	if mode == "windup" and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	for m in mats:
		m.set_shader_parameter("flash", col)
	if global_position.y < -4.0:
		_die(false)


func _slash(to_p: Vector3, dist: float) -> void:
	mode = "slash"
	timer = 0.4
	main.play_sfx("swing")
	if dist < 2.7 and face.dot(to_p.normalized()) > 0.4 and absf(player.global_position.y - global_position.y) < 1.5:
		var blocked: bool = player.take_damage(1, to_p.normalized())
		if blocked:
			mode = "staggered"
			timer = 1.6
			stars.visible = true
			velocity = -to_p.normalized() * 6.0 + Vector3.UP * 3.0
			hurt = 0.2


func counter_window() -> bool:
	return not dead and mode == "windup"


func counter_hit(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	mode = "staggered"
	health -= dmg
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 12, 0.12)
	if health <= 0:
		_die(true)
		return
	timer = 1.4
	stars.visible = true
	hurt = 0.35
	velocity = dir * 5.0 + Vector3.UP * 3.0


func grapple_stun() -> void:
	if dead:
		return
	mode = "staggered"
	timer = 1.4
	stars.visible = true
	hurt = 0.3


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	var from_front: bool = face.dot(-dir) > 0.3
	if dmg == 1 and from_front and mode in ["approach", "idle", "slash"] and randf() < 0.5 \
			and not (main.boomerang_node != null and is_instance_valid(main.boomerang_node)):
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.1 + face * 0.6, Color(1.0, 0.95, 0.6), 8, 0.1)
		arm.rotation.x = -1.2
		hurt = 0.15
		velocity = dir * 2.5
		if not parry_hinted and not main.get_meta("pirate_hint", false):
			parry_hinted = true
			main.set_meta("pirate_hint", true)
			main.hud.show_message("Parried! Block its slash with your shield (F) to knock it off balance.", 3.0)
		return
	if dmg == 1 and main.boomerang_node != null and is_instance_valid(main.boomerang_node) and mode != "staggered":
		mode = "staggered"
		timer = 1.4
		stars.visible = true
		hurt = 0.3
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 7.0 + Vector3.UP * 3.5
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.95, 0.4, 0.35), 26, 0.22)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.3)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", -1.4, 0.25)
	tw.parallel().tween_property(visual, "scale", Vector3(1.1, 0.2, 1.1), 0.3)
	tw.tween_callback(queue_free)


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
