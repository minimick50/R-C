extends CharacterBody3D
## Captain Redmane of the Crimson Maw. A deck duel: parries most plain sword
## hits from the front, slashes in combos and lunges across the deck. Block a
## slash or lunge with your shield, counter his windups, or hook him with the
## grapple to break his guard.

const Toon = preload("res://scripts/toon.gd")

const MAX_HP := 18

var main: Node
var ship: Node3D
var player: Node3D
var area_center := Vector3.ZERO
var area_half := Vector2(2.0, 8.0)
var size := 1.1
var health := MAX_HP
var dead := false

var mode := "idle"
var timer := 1.0
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var combo := 0
var lunge_dir := Vector3.ZERO
var lunge_hit := false
var summoned := false
var visual: Node3D
var arm: Node3D
var legs: Array = []
var mats: Array = []
var stars: Node3D
var hinted := false
var stuck := 0.0
var sidestep := 0.0
var sidestep_dir := Vector3.ZERO

const COAT := Color(0.7, 0.1, 0.12)
const GOLD := Color(0.95, 0.75, 0.3)


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("grapple_targets")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 2.0
	cs.shape = cap
	cs.position.y = 1.0
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * 1.18
	add_child(visual)
	var skin := Color(0.9, 0.68, 0.5)
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.17 * side, 0.6, 0)
		visual.add_child(leg)
		_part(leg, Toon.capsule(0.12, 0.58), Color(0.15, 0.12, 0.15), Vector3(0, -0.26, 0))
		_part(leg, Toon.model("boot"), Color(0.1, 0.08, 0.08), Vector3(0, -0.52, 0), Vector3.ZERO, Vector3(1.15, 1.0, 1.15))
		legs.append(leg)
	_part(visual, Toon.body(0.38, 0.5, 0.95, 14), COAT, Vector3(0, 0.95, 0))
	_part(visual, Toon.box(Vector3(0.12, 0.8, 0.06)), GOLD, Vector3(0, 0.98, -0.42))
	_part(visual, Toon.cyl(0.44, 0.44, 0.1, 14), Color(0.15, 0.1, 0.08), Vector3(0, 0.78, 0))
	for side in [-1.0, 1.0]:
		_part(visual, Toon.sphere(0.18, 10, 5), GOLD, Vector3(0.42 * side, 1.38, 0), Vector3.ZERO, Vector3(1.2, 0.5, 1.2))
	_part(visual, Toon.capsule(0.11, 0.6), COAT, Vector3(-0.5, 1.05, 0), Vector3(0, 0, -18))
	arm = Node3D.new()
	arm.position = Vector3(0.48, 1.3, 0)
	visual.add_child(arm)
	_part(arm, Toon.capsule(0.11, 0.6), COAT, Vector3(0, -0.27, 0))
	var blade := Node3D.new()
	blade.position = Vector3(0, -0.56, -0.05)
	arm.add_child(blade)
	_part(blade, Toon.torus(0.08, 0.14, 10, 6), GOLD, Vector3(0, 0, 0.05), Vector3(0, 90, 0))
	_part(blade, Toon.box(Vector3(0.06, 0.1, 0.95)), Color(0.88, 0.9, 0.95), Vector3(0, 0, -0.55))
	_part(blade, Toon.box(Vector3(0.06, 0.08, 0.3)), Color(0.88, 0.9, 0.95), Vector3(0, 0.07, -1.1), Vector3(22, 0, 0))
	var head := Node3D.new()
	head.position = Vector3(0, 1.7, 0)
	visual.add_child(head)
	_part(head, Toon.sphere(0.32, 16, 8), skin)
	_part(head, Toon.sphere(0.3, 12, 6), Color(0.6, 0.15, 0.08), Vector3(0, -0.15, -0.1), Vector3.ZERO, Vector3(1.05, 0.8, 0.9))
	_part(head, Toon.sphere(0.07, 8, 4), Color(0.08, 0.06, 0.1), Vector3(0.12, 0.05, -0.29), Vector3.ZERO, Vector3(1, 1.2, 0.5))
	_part(head, Toon.sphere(0.07, 8, 4), Color(0.08, 0.06, 0.1), Vector3(-0.12, 0.05, -0.29), Vector3.ZERO, Vector3(1, 1.2, 0.5))
	_part(head, Toon.box(Vector3(0.2, 0.04, 0.04)), Color(0.4, 0.1, 0.05), Vector3(-0.12, 0.16, -0.29), Vector3(0, 0, 15))
	_part(head, Toon.box(Vector3(0.2, 0.04, 0.04)), Color(0.4, 0.1, 0.05), Vector3(0.12, 0.16, -0.29), Vector3(0, 0, -15))
	# Tricorn hat.
	_part(head, Toon.cyl(0.5, 0.5, 0.07, 3), Color(0.1, 0.08, 0.1), Vector3(0, 0.26, 0), Vector3(0, 60, 0))
	_part(head, Toon.cyl(0.24, 0.3, 0.3, 12), Color(0.1, 0.08, 0.1), Vector3(0, 0.42, 0))
	_part(head, Toon.cyl(0.51, 0.51, 0.03, 3), GOLD, Vector3(0, 0.3, 0), Vector3(0, 60, 0))
	_part(head, Toon.box(Vector3(0.06, 0.28, 0.06)), Color(0.95, 0.95, 0.95), Vector3(0.2, 0.55, 0.1), Vector3(0, 0, -30))
	stars = Node3D.new()
	stars.position = Vector3(0, 2.4, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3.ZERO, Vector3.ONE, false)
	timer = 1.2


func _part(parent: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color, true, 0.035)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	Toon.maybe_eye(mi, color)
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
	var dirp := to_p / maxf(dist, 0.01)
	var move := Vector3.ZERO
	var arm_goal := 0.3
	var fury := health <= MAX_HP / 2
	match mode:
		"idle":
			face = _turn(face, dirp, clampf(4.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				mode = "approach"
				timer = 0.6
		"approach":
			face = _turn(face, dirp, clampf(7.0 * delta, 0.0, 1.0))
			if dist > 2.1:
				move = dirp * (4.2 if fury else 3.6)
				if timer <= 0.0 and dist > 4.0 and dist < 8.0 and randf() < 0.35:
					mode = "lunge_wind"
					timer = 0.6
			elif timer <= 0.0:
				combo = randi_range(1, 3 if fury else 2)
				_windup(0.5)
		"windup":
			arm_goal = -2.6
			face = _turn(face, dirp, clampf(5.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_slash(to_p, dist)
		"slash":
			arm_goal = 1.3
			if timer <= 0.0:
				combo -= 1
				if combo > 0:
					_windup(0.28)
				else:
					mode = "approach"
					timer = randf_range(0.7, 1.2)
		"lunge_wind":
			arm_goal = -1.6
			face = _turn(face, dirp, clampf(6.0 * delta, 0.0, 1.0))
			visual.position.y = sin(t * 30.0) * 0.03
			if timer <= 0.0:
				mode = "lunge"
				timer = 0.38
				lunge_dir = face
				lunge_hit = false
				main.play_sfx("swing")
		"lunge":
			arm_goal = 0.0
			move = lunge_dir * 14.0
			if not lunge_hit and dist < 1.6:
				lunge_hit = true
				var blocked: bool = player.take_damage(2, lunge_dir)
				if blocked:
					_stagger(1.8)
			if timer <= 0.0 and mode == "lunge":
				mode = "approach"
				timer = 0.9
		"staggered":
			arm_goal = 0.9
			stars.rotation.y += delta * 6.0
			visual.rotation.z = sin(t * 9.0) * 0.12
			if timer <= 0.0:
				mode = "approach"
				timer = 0.6
				stars.visible = false
				visual.rotation.z = 0.0
	if sidestep > 0.0:
		sidestep -= delta
		if mode == "approach":
			move = sidestep_dir * 3.6
	if mode == "lunge":
		velocity.x = move.x
		velocity.z = move.z
	elif hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 30.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	var before := global_position
	move_and_slide()
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if move.length() > 1.0 and moved < move.length() * delta * 0.25 and hurt <= 0.0:
		stuck += delta
		if stuck > 0.3:
			stuck = 0.0
			sidestep = 0.7
			var side := move.normalized().cross(Vector3.UP)
			sidestep_dir = side if randf() < 0.5 else -side
			if mode == "lunge":
				mode = "approach"
				timer = 0.6
	else:
		stuck = maxf(stuck - delta, 0.0)
	var local := global_position - area_center
	var cx := clampf(local.x, -area_half.x, area_half.x)
	var cz := clampf(local.z, -area_half.y, area_half.y)
	if cx != local.x or cz != local.z:
		global_position = area_center + Vector3(cx, local.y, cz)
	if mode != "lunge_wind":
		visual.position.y = 0.0
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(14.0 * delta, 0.0, 1.0))
	arm.rotation.x = lerpf(arm.rotation.x, arm_goal, clampf((30.0 if mode in ["slash", "lunge"] else 10.0) * delta, 0.0, 1.0))
	var walking := Vector2(velocity.x, velocity.z).length() > 0.5
	for i in legs.size():
		legs[i].rotation.x = sin(t * 13.0 + i * PI) * 0.6 if walking else 0.0
	var col := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if mode in ["windup", "lunge_wind"] and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	for m in mats:
		m.set_shader_parameter("flash", col)
	main.hud.set_boss("Captain Redmane", float(health) / MAX_HP)
	if not summoned and health <= MAX_HP / 2:
		summoned = true
		ship.summon_crew()


func _windup(time: float) -> void:
	mode = "windup"
	timer = time


func _slash(to_p: Vector3, dist: float) -> void:
	mode = "slash"
	timer = 0.3
	main.play_sfx("swing")
	if dist < 2.8 and face.dot(to_p.normalized()) > 0.4 and absf(player.global_position.y - global_position.y) < 1.5:
		var blocked: bool = player.take_damage(1, to_p.normalized())
		if blocked:
			_stagger(1.3)
			velocity = -to_p.normalized() * 5.0 + Vector3.UP * 2.5


func _stagger(time: float) -> void:
	mode = "staggered"
	combo = 0
	timer = time
	stars.visible = true
	hurt = 0.2


func counter_window() -> bool:
	return not dead and mode in ["windup", "lunge_wind"]


func counter_hit(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	_take(dir, dmg)
	if not dead:
		_stagger(1.5)


func can_grapple() -> bool:
	return not dead and mode != "staggered"


func grapple_point() -> Vector3:
	return global_position + Vector3.UP * 1.3


func on_grappled() -> void:
	if dead:
		return
	main.play_sfx("clang")
	main.hud.show_message("Hooked! His guard is broken!", 1.5)
	_stagger(1.6)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	var from_front: bool = face.dot(-dir) > 0.25
	if dmg <= 2 and from_front and mode in ["approach", "idle", "slash"] and randf() < 0.7:
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.2 + face * 0.6, Color(1.0, 0.95, 0.6), 8, 0.1)
		arm.rotation.x = -1.2
		hurt = 0.15
		velocity = dir * 2.0
		if mode != "slash" and randf() < 0.5:
			combo = 1
			_windup(0.25)
		if not hinted:
			hinted = true
			main.hud.show_message("He parries! Block his slashes (F), counter his windups,\nor hook him with the grapple to break his guard.", 3.5)
		return
	_take(dir, dmg)


func _take(dir: Vector3, dmg: int) -> void:
	health -= dmg
	hurt = 0.35
	velocity = dir * 6.0 + Vector3.UP * 3.0
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.1, Color(1, 0.95, 0.5), 12, 0.12)
	if health <= 0:
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	remove_from_group("grapple_targets")
	main.hud.set_boss("", 0.0)
	main.spawn_burst(global_position + Vector3.UP * 1.0, COAT, 30, 0.22)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", -1.4, 0.35)
	tw.parallel().tween_property(visual, "scale", Vector3(1.2, 0.3, 1.2), 0.4)
	tw.tween_callback(queue_free)
	ship.on_captain_defeated(global_position)


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
