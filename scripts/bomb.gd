extends CharacterBody3D
## A thrown bomb: bounces, rolls, flashes faster and faster, then goes boom.
## The blast hurts enemies (cannon strength), cracks boulders and sea stacks,
## and hurts the player too if they stand too close.

const Toon = preload("res://scripts/toon.gd")

const FUSE := 2.4
const RADIUS := 3.4

var main: Node
var fuse := FUSE
var mat: ShaderMaterial
var spark: MeshInstance3D
var exploded := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 8
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.35
	cs.shape = sh
	add_child(cs)
	mat = Toon.mat_unique(Color(0.16, 0.18, 0.3), true, 0.035)
	var body := MeshInstance3D.new()
	body.mesh = Toon.sphere(0.4, 16, 8)
	body.material_override = mat
	add_child(body)
	Toon.add(self, Toon.cyl(0.12, 0.14, 0.14, 10), Color(0.6, 0.62, 0.7), Vector3(0, 0.42, 0))
	Toon.add(self, Toon.cyl(0.025, 0.025, 0.25, 4), Color(0.85, 0.75, 0.55), Vector3(0.05, 0.58, 0), Vector3(0, 0, -20), Vector3.ONE, false)
	spark = Toon.add(self, Toon.sphere(0.09, 8, 4), Color(1.0, 0.8, 0.3), Vector3(0.1, 0.72, 0), Vector3.ZERO, Vector3.ONE, false)
	spark.material_override = Toon.unshaded(Color(1.0, 0.85, 0.4))


func _physics_process(delta: float) -> void:
	if exploded:
		return
	fuse -= delta
	var water_y: float = main.wave_height(global_position.x, global_position.z)
	if global_position.y < water_y - 0.1:
		velocity.y = lerpf(velocity.y, (water_y - 0.1 - global_position.y) * 5.0, clampf(6.0 * delta, 0.0, 1.0))
		velocity.x *= 0.95
		velocity.z *= 0.95
	else:
		velocity.y -= 24.0 * delta
	var was_air := not is_on_floor()
	var vy := velocity.y
	move_and_slide()
	if is_on_floor():
		if was_air and vy < -4.0:
			velocity.y = -vy * 0.35
		var fr := 16.0 * delta
		velocity.x = move_toward(velocity.x, 0.0, fr)
		velocity.z = move_toward(velocity.z, 0.0, fr)
	if is_on_wall():
		var n := get_wall_normal()
		var into := velocity.dot(n)
		if into < 0.0:
			velocity -= n * into * 1.2
		velocity.x *= 0.5
		velocity.z *= 0.5
	# Flash red, faster as the fuse burns down.
	var rate := 4.0 + (FUSE - fuse) * 7.0
	var on := sin(fuse * rate * 3.0) > 0.0 and fuse < FUSE - 0.4
	mat.set_shader_parameter("flash", Color(1.0, 0.25, 0.2, 0.75) if on else Color(1, 1, 1, 0))
	spark.scale = Vector3.ONE * (0.8 + randf() * 0.6)
	if fuse <= 0.0:
		explode()


func explode() -> void:
	if exploded:
		return
	exploded = true
	var c := global_position
	main.play_sfx("boom")
	main.shake_camera(0.45)
	main.spawn_burst(c, Color(1.0, 0.75, 0.3), 36, 0.35)
	main.spawn_burst(c + Vector3.UP * 0.5, Color(0.35, 0.33, 0.35), 24, 0.45)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.7, 0.35)
	flash.light_energy = 6.0
	flash.omni_range = 10.0
	main.add_child(flash)
	flash.global_position = c + Vector3.UP
	var tw := flash.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.35)
	tw.tween_callback(flash.queue_free)
	var ball := MeshInstance3D.new()
	ball.mesh = Toon.sphere(1.0, 16, 8)
	var bm := Toon.unshaded(Color(1.0, 0.85, 0.45, 0.8), true)
	ball.material_override = bm
	main.add_child(ball)
	ball.global_position = c
	ball.scale = Vector3.ONE * 0.4
	var tb := ball.create_tween()
	tb.tween_property(ball, "scale", Vector3.ONE * RADIUS * 0.9, 0.18)
	tb.parallel().tween_property(bm, "albedo_color:a", 0.0, 0.3)
	tb.tween_callback(ball.queue_free)
	for e in get_tree().get_nodes_in_group("hittable"):
		var d: Vector3 = e.global_position + Vector3.UP * 0.5 * e.size - c
		if d.length() < RADIUS + e.size * 0.6:
			var dir := Vector3(d.x, 0, d.z)
			e.hit(dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD, 3)
	for r in get_tree().get_nodes_in_group("bombable"):
		if (r.global_position - c).length() < RADIUS + r.radius:
			r.blast()
	var p: Node3D = main.player
	var dp: Vector3 = p.global_position + Vector3.UP * 0.8 - c
	if dp.length() < RADIUS * 0.8 and not p.in_boat:
		var dir2 := Vector3(dp.x, 0, dp.z)
		p.take_damage(2, dir2.normalized() if dir2.length() > 0.01 else Vector3.BACK, true)
	queue_free()
