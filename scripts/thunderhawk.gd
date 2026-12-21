extends Node3D
## The Thunderhawk: boss of the Sky Temple.
## Circles high and throws storm-feather darts (swing your sword or raise your
## shield to bat them back at it). Then it dives: block the dive with your shield
## and it crashes, dazed, onto the platform. That's when to strike!

const Toon = preload("res://scripts/toon.gd")
const FoamScript = preload("res://scripts/foamball.gd")

const MAX_HP := 24

var main: Node
var arena_center := Vector3.ZERO
var arena_r := 12.0
var health := MAX_HP
var size := 2.2
var dead := false
var active := false

var mode := "circle"
var ang := 0.0
var timer := 3.0
var shot_timer := 1.5
var dive_from := Vector3.ZERO
var dive_to := Vector3.ZERO
var dive_t := 0.0
var hurt := 0.0
var flap_t := 0.0
var visual: Node3D
var wings: Array = []
var mat: ShaderMaterial
var stars: Node3D
var hinted := false


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("hit_offset", 0.0)
	visual = Node3D.new()
	add_child(visual)
	mat = Toon.mat_unique(Color(0.28, 0.3, 0.55), true, 0.05)
	var body := MeshInstance3D.new()
	body.mesh = Toon.sphere(1.0, 18, 10)
	body.material_override = mat
	body.scale = Vector3(1.0, 0.85, 1.5)
	visual.add_child(body)
	Toon.add(visual, Toon.sphere(0.75, 16, 8), Color(0.95, 0.95, 1.0), Vector3(0, 0.25, -1.05), Vector3.ZERO, Vector3(0.9, 0.9, 0.9))
	var beak := PrismMesh.new()
	beak.size = Vector3(0.35, 0.7, 0.35)
	Toon.add(visual, beak, Color(1.0, 0.8, 0.2), Vector3(0, 0.15, -1.85), Vector3(-90, 0, 0))
	for side in [-1.0, 1.0]:
		Toon.add(visual, Toon.sphere(0.13, 8, 4), Color(1.0, 0.9, 0.2), Vector3(0.3 * side, 0.45, -1.62), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(visual, Toon.box(Vector3(0.4, 0.08, 0.08)), Color(0.1, 0.08, 0.2), Vector3(0.3 * side, 0.65, -1.6), Vector3(0, 0, 25 * side), Vector3.ONE, false)
		# Lightning-crest feathers on the head.
		Toon.add(visual, Toon.box(Vector3(0.12, 0.7, 0.12)), Color(1.0, 0.85, 0.25), Vector3(0.15 * side, 1.0, -0.9), Vector3(-30, 0, 18 * side))
		var pivot := Node3D.new()
		pivot.position = Vector3(0.7 * side, 0.3, 0)
		visual.add_child(pivot)
		Toon.add(pivot, Toon.box(Vector3(2.4, 0.12, 1.1)), Color(0.24, 0.26, 0.5), Vector3(1.2 * side, 0, 0.1))
		Toon.add(pivot, Toon.box(Vector3(1.2, 0.1, 0.8)), Color(0.95, 0.95, 1.0), Vector3(2.6 * side, 0, 0.2))
		Toon.add(pivot, Toon.box(Vector3(0.5, 0.11, 0.25)), Color(1.0, 0.85, 0.25), Vector3(1.6 * side, 0.02, -0.45), Vector3(0, 30 * side, 0), Vector3.ONE, false)
		wings.append(pivot)
	for k in 3:
		Toon.add(visual, Toon.box(Vector3(0.35, 0.08, 1.2)), Color(0.24, 0.26, 0.5) if k != 1 else Color(1.0, 0.85, 0.25), Vector3((k - 1) * 0.35, 0.1, 1.6), Vector3(0, (k - 1) * 18, 0))
	stars = Node3D.new()
	stars.position = Vector3(0, 1.6, -0.9)
	stars.visible = false
	visual.add_child(stars)
	for i in 4:
		var a := i * TAU / 4.0
		Toon.add(stars, Toon.sphere(0.16, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.7, 0, sin(a) * 0.7), Vector3.ZERO, Vector3.ONE, false)
	global_position = _circle_pos()


func _circle_pos() -> Vector3:
	return arena_center + Vector3(cos(ang) * 9.5, 7.5 + sin(ang * 2.0) * 0.8, sin(ang) * 9.5)


func _process(delta: float) -> void:
	if dead:
		return
	var p: Node3D = main.player
	var dp := p.global_position - arena_center
	var on_arena: bool = Vector2(dp.x, dp.z).length() < arena_r + 1.5 and dp.y > -3.0 and dp.y < 14.0 and p.health > 0
	if on_arena and not active:
		active = true
		mode = "circle"
		timer = 2.5
		main.play_sfx("squawk")
		main.hud.show_message("The Thunderhawk!\nBat its feathers back, and block its dive with your shield!", 4.0)
	elif not on_arena and active and mode != "stunned":
		active = false
		main.hud.set_boss("", 0.0)
	hurt = maxf(hurt - delta, 0.0)
	timer -= delta
	flap_t += delta * (9.0 if mode == "circle" or mode == "climb" else 3.0)
	for i in wings.size():
		var side := -1.0 if i == 0 else 1.0
		var flap := sin(flap_t) * 0.5
		if mode == "dive":
			flap = 0.9
		elif mode == "stunned" or mode == "landed":
			flap = -0.5
		wings[i].rotation.z = flap * side
	if active:
		main.hud.set_boss("The Thunderhawk", float(health) / MAX_HP)
	var phase2 := health <= MAX_HP / 2
	match mode:
		"circle":
			ang += delta * (0.75 if phase2 else 0.55)
			global_position = global_position.lerp(_circle_pos(), clampf(delta * 3.0, 0.0, 1.0))
			_face_toward(global_position + Vector3(-sin(ang), 0, cos(ang)), delta)
			if active:
				shot_timer -= delta
				if shot_timer <= 0.0:
					shot_timer = 1.1 if phase2 else 1.5
					_shoot(phase2)
				if timer <= 0.0:
					mode = "warn"
					timer = 0.8
					main.play_sfx("squawk")
		"warn":
			_face_toward(p.global_position, delta)
			global_position += Vector3.UP * delta * 1.5
			if timer <= 0.0:
				mode = "dive"
				dive_t = 0.0
				dive_from = global_position
				dive_to = p.global_position + Vector3.UP * 0.9
		"dive":
			dive_t += delta / (0.75 if phase2 else 0.95)
			var k := clampf(dive_t, 0.0, 1.0)
			global_position = dive_from.lerp(dive_to, k * k)
			var dd := p.global_position + Vector3.UP * 0.9 - global_position
			if dd.length() < 1.9:
				var dir := -dd
				dir.y = 0.0
				var blocked: bool = p.take_damage(2, dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD)
				if blocked:
					_crash(3.2)
					main.hud.show_message("Blocked! It's dazed, strike now!", 2.0)
				else:
					_land(1.2)
			elif k >= 1.0:
				_land(1.6)
		"landed", "stunned":
			if mode == "stunned":
				stars.rotation.y += delta * 6.0
				visual.rotation.z = sin(flap_t * 3.0) * 0.15
			if timer <= 0.0:
				stars.visible = false
				visual.rotation.z = 0.0
				mode = "climb"
				timer = 1.2
		"climb":
			ang += delta * 0.5
			global_position = global_position.lerp(_circle_pos(), clampf(delta * 2.2, 0.0, 1.0))
			if timer <= 0.0:
				mode = "circle"
				timer = randf_range(3.5, 5.0) if not phase2 else randf_range(2.5, 3.5)
	var glow := clampf(hurt * 3.0, 0.0, 1.0)
	if mode == "warn":
		glow = maxf(glow, 0.5 + 0.4 * sin(flap_t * 6.0))
	mat.set_shader_parameter("flash", Color(1, 1, 1, glow) if mode != "warn" else Color(1, 0.9, 0.3, glow))


func _face_toward(pt: Vector3, delta: float) -> void:
	var d := pt - global_position
	d.y = 0.0
	if d.length() > 0.1:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-d.x, -d.z), clampf(6.0 * delta, 0.0, 1.0))


func _shoot(spread: bool) -> void:
	var p: Node3D = main.player
	var target := p.global_position + Vector3.UP * 0.9
	var dirs := [0.0] if not spread else [-0.25, 0.0, 0.25]
	for off in dirs:
		var f := FoamScript.new()
		f.main = main
		f.gravity = 0.0
		f.shooter = self
		f.tint = Color(0.75, 0.8, 1.0)
		var v: Vector3 = (target - global_position).normalized() * 11.0
		f.velocity = v.rotated(Vector3.UP, off)
		f.life = 3.5
		main.add_child(f)
		f.global_position = global_position + Vector3.DOWN * 0.4
	main.play_sfx("whirr")


func _land(time: float) -> void:
	mode = "landed"
	timer = time
	global_position.y = arena_center.y + 1.2
	main.spawn_burst(global_position, Color(0.9, 0.9, 1.0), 20, 0.25)
	main.shake_camera(0.3)


func _crash(time: float) -> void:
	_land(time)
	mode = "stunned"
	stars.visible = true
	main.play_sfx("hit")


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if mode != "stunned" and mode != "landed":
		dmg = mini(dmg, 2)
	health -= dmg
	hurt = 0.35
	main.spawn_burst(global_position, Color(1, 0.95, 0.5), 14, 0.15)
	main.play_sfx("hit")
	if mode == "circle" or mode == "climb":
		global_position += dir * 0.8
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.hud.set_boss("", 0.0)
	main.spawn_burst(global_position, Color(0.85, 0.9, 1.0), 60, 0.35)
	main.spawn_burst(global_position, Color(1.0, 0.85, 0.3), 40, 0.25)
	main.play_sfx("thunder")
	main.shake_camera(0.6)
	main.on_hawk_defeated()
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.8, 0.05, 1.8), 0.25)
	tw.tween_callback(queue_free)
