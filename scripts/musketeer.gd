extends CharacterBody3D
## A Wrecker: a salvage-raider with a long musket. Keeps its distance, takes aim
## (a red sight line gives it away), then fires. Shoots at your boat too.
## Dodge sideways, roll, or block with your shield. Up close it's clumsy.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 4
var dead := false
var mode := "idle"
var timer := 1.5
var face := Vector3(0, 0, -1)
var hurt := 0.0
var aim_at := Vector3.ZERO
var visual: Node3D
var gun_arm: Node3D
var muzzle: Node3D
var sight: MeshInstance3D
var stars: Node3D
var mats: Array = []
var legs: Array = []
var walk := 0.0
var on_down := Callable()

const RANGE := 30.0
const BOAT_RANGE := 26.0


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.88
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var skin := Color(0.82, 0.62, 0.48)
	var coat := Color(0.24, 0.26, 0.24)
	var sash := Color(0.55, 0.42, 0.2)
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.16 * side, 0.62, 0)
		visual.add_child(leg)
		_part(leg, Toon.box(Vector3(0.22, 0.58, 0.25)), Color(0.32, 0.27, 0.22), Vector3(0, -0.3, 0))
		_part(leg, Toon.box(Vector3(0.25, 0.2, 0.34)), Color(0.13, 0.1, 0.08), Vector3(0, -0.56, -0.04))
		legs.append(leg)
	_part(visual, Toon.cyl(0.33, 0.44, 0.95, 10), coat, Vector3(0, 1.05, 0))
	_part(visual, Toon.cyl(0.38, 0.4, 0.12, 10), sash, Vector3(0, 0.78, 0))
	_part(visual, Toon.box(Vector3(0.08, 0.7, 0.05)), Color(0.4, 0.3, 0.2), Vector3(0.12, 1.08, -0.36), Vector3(0, 0, 35))
	_part(visual, Toon.capsule(0.1, 0.55), coat, Vector3(-0.45, 1.05, -0.1), Vector3(-40, 0, -15))
	gun_arm = Node3D.new()
	gun_arm.position = Vector3(0.4, 1.3, 0)
	visual.add_child(gun_arm)
	_part(gun_arm, Toon.capsule(0.1, 0.5), coat, Vector3(0, -0.2, 0))
	var musket := Node3D.new()
	musket.position = Vector3(-0.2, -0.35, -0.2)
	gun_arm.add_child(musket)
	_part(musket, Toon.box(Vector3(0.1, 0.16, 0.6)), Color(0.42, 0.28, 0.16), Vector3(0, 0, 0.15))
	_part(musket, Toon.cyl(0.035, 0.035, 1.3, 6), Color(0.3, 0.3, 0.33), Vector3(0, 0.04, -0.75), Vector3(90, 0, 0))
	_part(musket, Toon.box(Vector3(0.06, 0.08, 0.1)), Color(0.75, 0.6, 0.3), Vector3(0, 0.06, -0.15))
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, 0.04, -1.42)
	musket.add_child(muzzle)
	var head := Node3D.new()
	head.position = Vector3(0, 1.72, 0)
	visual.add_child(head)
	_part(head, Toon.sphere(0.25, 14, 7), skin)
	_part(head, Toon.sphere(0.26, 12, 6), Color(0.35, 0.3, 0.26), Vector3(0, -0.12, -0.06), Vector3.ZERO, Vector3(1.05, 0.6, 1.0))
	_part(head, Toon.cyl(0.42, 0.42, 0.05, 10), Color(0.2, 0.17, 0.14), Vector3(0, 0.16, 0))
	_part(head, Toon.cyl(0.2, 0.24, 0.24, 10), Color(0.2, 0.17, 0.14), Vector3(0, 0.3, 0))
	for side in [-1.0, 1.0]:
		_part(head, Toon.sphere(0.035, 6, 3), Color(0.06, 0.05, 0.05), Vector3(0.09 * side, 0.02, -0.23))
	sight = MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.03, 0.03, 1.0)
	sight.mesh = sm
	sight.material_override = Toon.unshaded(Color(1.0, 0.2, 0.15, 0.55), true)
	sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sight.visible = false
	main.add_child.call_deferred(sight)
	stars = Node3D.new()
	stars.position = Vector3(0, 2.25, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3.ZERO, Vector3.ONE, false)
	timer = randf_range(1.0, 2.5)


func _part(parent: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color, false)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	mats.append(m)


func _target() -> Node3D:
	if main.state != "play" or player.health <= 0:
		return null
	if player.in_boat:
		var b: Node3D = main.boat
		if b.global_position.distance_to(global_position) < BOAT_RANGE:
			return b
		return null
	var off: Vector3 = player.global_position - home
	off.y = 0.0
	if off.length() < home_radius + 4.0 and player.global_position.distance_to(global_position) < RANGE:
		return player
	return null


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	timer -= delta
	var tgt := _target()
	var move := Vector3.ZERO
	match mode:
		"idle":
			sight.visible = false
			if tgt != null:
				var to: Vector3 = tgt.global_position - global_position
				to.y = 0.0
				face = face.slerp(to.normalized(), clampf(6.0 * delta, 0.0, 1.0)).normalized() if to.length() > 0.1 else face
				# Keep a musket's length away: back off if you rush in, close in if you hang back.
				if tgt == player:
					if to.length() < 6.5:
						move = -to.normalized()
					elif to.length() > 15.0:
						move = to.normalized()
				if timer <= 0.0:
					mode = "aim"
					timer = 1.15
			elif timer <= 0.0:
				timer = randf_range(1.0, 2.0)
		"aim":
			if tgt == null:
				mode = "idle"
				timer = 1.0
			else:
				aim_at = tgt.global_position + Vector3.UP * (1.0 if tgt == player else 1.2)
				var to2: Vector3 = aim_at - global_position
				to2.y = 0.0
				face = face.slerp(to2.normalized(), clampf(10.0 * delta, 0.0, 1.0)).normalized()
				_show_sight(timer)
				if timer <= 0.0:
					_fire(tgt)
					mode = "reload"
					timer = randf_range(1.8, 2.6)
		"reload":
			sight.visible = false
			if tgt == player:
				var to3: Vector3 = player.global_position - global_position
				to3.y = 0.0
				if to3.length() < 5.0:
					move = -to3.normalized() * 0.8
			if timer <= 0.0:
				mode = "idle"
				timer = randf_range(0.6, 1.6)
		"staggered":
			sight.visible = false
			if timer <= 0.0:
				mode = "idle"
				stars.visible = false
				timer = 1.0
	# Stay on the island.
	var from_home := global_position - home
	from_home.y = 0.0
	if from_home.length() > home_radius * 0.85 and move.dot(from_home) > 0.0:
		move -= from_home.normalized() * move.dot(from_home.normalized())
	if hurt <= 0.0:
		velocity.x = move.x * 3.2
		velocity.z = move.z * 3.2
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	move_and_slide()
	visual.rotation.y = atan2(-face.x, -face.z)
	walk += delta * (9.0 if move.length() > 0.1 else 0.0)
	for k in legs.size():
		legs[k].rotation.x = sin(walk + k * PI) * 0.5 if move.length() > 0.1 else 0.0
	var raise := 1.45 if mode == "aim" else (0.9 if mode == "reload" else 0.5)
	gun_arm.rotation.x = lerpf(gun_arm.rotation.x, raise, clampf(8.0 * delta, 0.0, 1.0))
	if stars.visible:
		stars.rotation.y += delta * 6.0
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	if global_position.y < -4.0:
		_die(false)


func _show_sight(left: float) -> void:
	var from := muzzle.global_position
	var d := aim_at - from
	if d.length() < 0.5:
		sight.visible = false
		return
	sight.visible = fmod(left, 0.2) > 0.05 or left > 0.45
	sight.global_position = from + d * 0.5
	sight.look_at(aim_at, Vector3.UP)
	sight.scale = Vector3(1, 1, d.length())


func _fire(tgt: Node3D) -> void:
	sight.visible = false
	var from := muzzle.global_position
	var dir := (aim_at - from).normalized()
	main.play_sfx("boom")
	main.spawn_burst(from + dir * 0.3, Color(0.85, 0.85, 0.8), 10, 0.12)
	var ball := MusketBall.new()
	ball.main = main
	ball.velocity = dir * 32.0
	ball.at_boat = tgt != player
	main.add_child(ball)
	ball.global_position = from


func counter_window() -> bool:
	return false


func grapple_stun() -> void:
	if dead:
		return
	mode = "staggered"
	timer = 1.6
	stars.visible = true
	sight.visible = false
	hurt = 0.3


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 7.0 + Vector3.UP * 3.0
	if mode == "aim":
		mode = "reload"
		timer = 1.2
		sight.visible = false
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	if is_instance_valid(sight):
		sight.queue_free()
	main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.6, 0.55, 0.45), 24, 0.2)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.3)
	main.play_sfx("pop")
	if on_down.is_valid():
		on_down.call()
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", 1.4, 0.3)
	tw.parallel().tween_property(visual, "scale", Vector3(1.1, 0.25, 1.1), 0.35)
	tw.tween_callback(queue_free)


func _exit_tree() -> void:
	if is_instance_valid(sight):
		sight.queue_free()


class MusketBall extends Node3D:
	var main: Node
	var velocity := Vector3.ZERO
	var at_boat := false
	var life := 1.4

	func _ready() -> void:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.85, 0.5)
		mi.material_override = m
		add_child(mi)

	func _physics_process(delta: float) -> void:
		life -= delta
		var from := global_position
		var to := from + velocity * delta
		var p: Node3D = main.player
		if at_boat:
			var b: Node3D = main.boat
			if to.distance_to(b.global_position + Vector3.UP * 0.8) < 2.2:
				if p.in_boat:
					main.sea_bite(velocity.normalized())
				queue_free()
				return
		else:
			var chest: Vector3 = p.global_position + Vector3.UP * 1.0
			var seg := to - from
			var along := clampf((chest - from).dot(seg.normalized()), 0.0, seg.length())
			if (from + seg.normalized() * along).distance_to(chest) < 0.6:
				p.take_damage(2, Vector3(velocity.x, 0, velocity.z).normalized())
				queue_free()
				return
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		var res := get_world_3d().direct_space_state.intersect_ray(q)
		if not res.is_empty() or life <= 0.0 or to.y < main.wave_height(to.x, to.z) - 0.2:
			main.spawn_burst(to, Color(0.8, 0.78, 0.72), 6, 0.08)
			queue_free()
			return
		global_position = to
