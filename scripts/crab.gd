extends CharacterBody3D
## Spitter Crab: scuttles sideways, keeps its distance and spits foam balls.

const Toon = preload("res://scripts/toon.gd")
const FoamScript = preload("res://scripts/foamball.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 2
var dead := false
var stun := 0.0
var hurt_timer := 0.0
var spit_timer := 2.0
var strafe := 1.0
var strafe_timer := 1.5
var visual: Node3D
var mat: ShaderMaterial
var claws: Array[Node3D] = []
var legs: Array[Node3D] = []
var t := 0.0


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	spit_timer = randf_range(1.5, 3.0)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.5
	cs.shape = sh
	cs.position.y = 0.5
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var red := Color(0.95, 0.38, 0.25)
	mat = Toon.mat_unique(red, true, 0.04)
	var shell := MeshInstance3D.new()
	shell.mesh = Toon.sphere(0.6, 18, 9)
	shell.material_override = mat
	shell.scale = Vector3(1.3, 0.6, 1.0)
	shell.position.y = 0.55
	visual.add_child(shell)
	for side in [-1.0, 1.0]:
		Toon.add(visual, Toon.cyl(0.04, 0.05, 0.35, 6), red, Vector3(0.18 * side, 0.9, -0.35))
		Toon.add(visual, Toon.sphere(0.11, 10, 5), Color.WHITE, Vector3(0.18 * side, 1.08, -0.35))
		Toon.add(visual, Toon.sphere(0.05, 6, 3), Color(0.08, 0.05, 0.1), Vector3(0.18 * side, 1.1, -0.45), Vector3.ZERO, Vector3.ONE, false)
		var claw := Node3D.new()
		claw.position = Vector3(0.75 * side, 0.55, -0.45)
		visual.add_child(claw)
		Toon.add(claw, Toon.sphere(0.25, 10, 5), red, Vector3(0, 0, -0.15), Vector3.ZERO, Vector3(0.8, 0.7, 1.2))
		Toon.add(claw, Toon.box(Vector3(0.08, 0.06, 0.3)), Color(0.98, 0.9, 0.8), Vector3(0.1 * side, 0.05, -0.45))
		claws.append(claw)
		for i in 3:
			var leg := Node3D.new()
			leg.position = Vector3(0.6 * side, 0.45, -0.1 + i * 0.25)
			visual.add_child(leg)
			Toon.add(leg, Toon.box(Vector3(0.5, 0.07, 0.07)), red, Vector3(0.22 * side, -0.15, 0), Vector3(0, 0, -40 * side))
			legs.append(leg)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	stun = maxf(stun - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var p_home := player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 4.0 and not player.in_boat and player.health > 0 and main.state == "play" and to_p.length() < 20.0
	var move := Vector3.ZERO
	if aware:
		var fwd := to_p.normalized()
		var side := fwd.cross(Vector3.UP)
		strafe_timer -= delta
		if strafe_timer <= 0.0:
			strafe = -strafe
			strafe_timer = randf_range(1.0, 2.2)
		move = side * strafe * 3.0
		if to_p.length() < 6.0:
			move -= fwd * 3.5
		elif to_p.length() > 10.0:
			move += fwd * 2.5
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-fwd.x, -fwd.z), clampf(8.0 * delta, 0.0, 1.0))
		spit_timer -= delta
		if spit_timer <= 0.0 and hurt_timer <= 0.0 and stun <= 0.0:
			spit_timer = randf_range(2.2, 3.2)
			_spit(to_p)
	var from_home := global_position - home
	from_home.y = 0.0
	if from_home.length() > home_radius:
		move += -from_home.normalized() * 4.0
	if stun > 0.0:
		move = Vector3.ZERO
	if hurt_timer <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 20.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 20.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	move_and_slide()
	var walking := Vector2(velocity.x, velocity.z).length() > 0.5
	for i in legs.size():
		legs[i].rotation.x = sin(t * 18.0 + i * 1.3) * 0.5 if walking else 0.0
	for i in claws.size():
		claws[i].rotation.x = sin(t * 3.0 + i) * 0.15
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))
	if global_position.y < -4.0:
		queue_free()


func _spit(to_p: Vector3) -> void:
	var f := FoamScript.new()
	f.main = main
	var dist := to_p.length()
	var flight := clampf(dist / 12.0, 0.4, 1.2)
	f.velocity = to_p / flight + Vector3.UP * (14.0 * flight * 0.5)
	main.add_child(f)
	f.global_position = global_position + Vector3.UP * 0.9
	for c in claws:
		var tw := create_tween()
		tw.tween_property(c, "rotation:x", -0.8, 0.1)
		tw.tween_property(c, "rotation:x", 0.0, 0.25)
	main.play_sfx("pop")


func grapple_stun() -> void:
	stun = 1.4


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt_timer > 0.2:
		return
	health -= dmg
	hurt_timer = 0.4
	velocity = dir * 8.0 + Vector3.UP * 4.0
	main.spawn_burst(global_position + Vector3.UP * 0.6, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		remove_from_group("enemies")
		main.spawn_burst(global_position + Vector3.UP * 0.5, Color(1.0, 0.6, 0.45), 24, 0.2)
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.3)
		main.play_sfx("pop")
		var tw := create_tween()
		tw.tween_property(visual, "scale", Vector3(1.5, 0.1, 1.5), 0.12)
		tw.tween_callback(queue_free)
