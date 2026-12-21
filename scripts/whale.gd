extends Node3D
## A gentle whale that surfaces in open water now and then, spouts, and dives
## tail-first. Purely for atmosphere.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var mode := "away"
var timer := 12.0
var heading := 0.0
var t := 0.0
var body: Node3D
var tail: Node3D
var spout: CPUParticles3D
var spouted := false


func _ready() -> void:
	body = Node3D.new()
	body.scale = Vector3.ONE * 1.4
	add_child(body)
	var skin := Color(0.28, 0.36, 0.48)
	var belly := Color(0.82, 0.86, 0.88)
	Toon.add(body, Toon.sphere(2.2, 20, 10), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.75, 2.6))
	Toon.add(body, Toon.sphere(2.0, 18, 9), belly, Vector3(0, -0.55, -0.6), Vector3.ZERO, Vector3(0.95, 0.55, 2.2))
	Toon.add(body, Toon.cyl(0.0, 0.5, 1.2, 6), skin, Vector3(0, 1.6, 1.8), Vector3(-35, 0, 0))
	for side in [-1.0, 1.0]:
		Toon.add(body, Toon.sphere(0.16, 8, 4), Color(0.05, 0.05, 0.08), Vector3(1.75 * side, 0.1, -3.9), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(body, Toon.box(Vector3(2.2, 0.15, 0.9)), skin, Vector3(2.2 * side, -0.8, -2.2), Vector3(0, 25 * side, -20 * side))
	tail = Node3D.new()
	tail.position = Vector3(0, 0.1, 5.4)
	body.add_child(tail)
	Toon.add(tail, Toon.cyl(0.5, 1.0, 2.6, 10), skin, Vector3(0, 0, 0.9), Vector3(90, 0, 0))
	for side in [-1.0, 1.0]:
		Toon.add(tail, Toon.box(Vector3(2.2, 0.18, 1.2)), skin, Vector3(1.1 * side, 0, 2.5), Vector3(0, -20 * side, 0))
	spout = CPUParticles3D.new()
	spout.emitting = false
	spout.one_shot = true
	spout.amount = 60
	spout.lifetime = 1.6
	spout.explosiveness = 0.8
	spout.direction = Vector3.UP
	spout.spread = 12.0
	spout.initial_velocity_min = 7.0
	spout.initial_velocity_max = 11.0
	spout.gravity = Vector3(0, -9.0, 0)
	spout.scale_amount_min = 0.5
	spout.scale_amount_max = 1.0
	var pm := SphereMesh.new()
	pm.radius = 0.25
	pm.height = 0.5
	pm.radial_segments = 6
	pm.rings = 3
	pm.material = Toon.unshaded(Color(0.95, 0.98, 1.0, 0.85), true)
	spout.mesh = pm
	spout.position = Vector3(0, 1.5, -2.2)
	body.add_child(spout)
	visible = false


func _process(delta: float) -> void:
	t += delta
	timer -= delta
	match mode:
		"away":
			visible = false
			if timer <= 0.0:
				if main.state == "play" and not main.in_cave and main.player.global_position.y < 20.0 and _pick_spot():
					mode = "rise"
					timer = 2.5
					spouted = false
					visible = true
				else:
					timer = 6.0
		"rise":
			_swim(delta, lerpf(-5.0, -0.2, 1.0 - timer / 2.5), 0.0)
			if timer <= 0.0:
				mode = "surface"
				timer = 9.0
		"surface":
			_swim(delta, -0.2 + sin(t * 0.8) * 0.2, 0.0)
			if not spouted and timer < 7.5:
				spouted = true
				spout.restart()
				spout.emitting = true
				var to_p: Vector3 = global_position - main.player.global_position
				if to_p.length() < 90.0:
					main.play_sfx("splash")
			if timer <= 0.0:
				mode = "dive"
				timer = 3.2
		"dive":
			var k := 1.0 - timer / 3.2
			_swim(delta, lerpf(-0.2, -9.0, k * k), k)
			if timer <= 0.0:
				mode = "away"
				timer = randf_range(25.0, 50.0)


func _swim(delta: float, depth: float, dive: float) -> void:
	var fwd := Vector3(-sin(heading), 0, -cos(heading))
	global_position += fwd * 2.2 * delta
	global_position.y = main.wave_height(global_position.x, global_position.z) + depth
	rotation.y = heading
	# Nose down and tail up as it dives.
	body.rotation.x = -dive * 0.9
	tail.rotation.x = sin(t * 1.4) * 0.15 + dive * 1.2


func _pick_spot() -> bool:
	var p: Vector3 = main.player.global_position
	for i in 10:
		var a := randf() * TAU
		var spot := p + Vector3(cos(a), 0, sin(a)) * randf_range(40.0, 80.0)
		var ok := true
		for isl in main.islands:
			var d: Vector3 = spot - isl.pos
			d.y = 0.0
			if d.length() < isl.r + 35.0:
				ok = false
				break
		if ok and Vector2(spot.x, spot.z).length() < 300.0:
			global_position = Vector3(spot.x, -4.0, spot.z)
			heading = randf() * TAU
			return true
	return false
