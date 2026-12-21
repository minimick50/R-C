extends Node3D
## A trading cog under attack by Redsail sloops. Sink its attackers, then sail
## alongside and hail it for a reward.

const Toon = preload("res://scripts/toon.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")

var main: Node
var guards: Array = []
var state := "distress"   # distress, safe, leaving
var heading := 0.0
var t := 0.0
var visual: Node3D
var smoke: CPUParticles3D
var announced := false


func _ready() -> void:
	add_to_group("merchants")
	visual = Node3D.new()
	add_child(visual)
	var hull_body := StaticBody3D.new()
	hull_body.collision_layer = 2
	hull_body.collision_mask = 0
	add_child(hull_body)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.2, 4.0, 8.4)
	cs.shape = bx
	cs.position = Vector3(0, 0.5, -0.4)
	hull_body.add_child(cs)
	var hull := Color(0.55, 0.38, 0.22)
	Toon.ship_parts(visual, 3.0, 1.4, 8.6, Vector3(0, 0.4, -0.6), hull, Color(0.2, 0.45, 0.75), Color(0.7, 0.55, 0.36))
	WakeTrail.attach(main, self, 3.5, 1.0, WakeTrail.ship_outline(4.0, 1.35, -0.7))
	for pair in [["cabin_walls", hull.lightened(0.15)], ["cabin_roof", Color(0.2, 0.45, 0.75)], ["cabin_trim", Color(0.35, 0.25, 0.16)], ["cabin_glass", Color(1.0, 0.86, 0.55)]]:
		Toon.add(visual, Toon.model(pair[0]), pair[1], Vector3(0, 0.95, 2.4), Vector3.ZERO, Vector3(2.4, 1.0, 1.8), false)
	var canvas := Color(0.95, 0.9, 0.75)
	for k in 2:
		var z := -1.6 + k * 2.4
		Toon.add(visual, Toon.cyl(0.11, 0.14, 5.8 - k, 8), Color(0.38, 0.26, 0.15), Vector3(0, 3.6 - k * 0.5, z))
		var sail := Toon.add(visual, Toon.sail_mesh(), canvas, Vector3(0, 3.9 - k * 0.5, z - 0.05), Vector3.ZERO, Vector3(3.3 - k * 0.6, 2.7 - k * 0.4, 2.2))
		sail.material_override = Toon.mat_cloth(canvas, Color(0.2, 0.45, 0.75), Color(0, 0, 0, 0), 6.0, 3, Color(0.95, 0.9, 0.75), k == 0)
		Toon.add(visual, Toon.cyl(0.05, 0.05, 3.4 - k * 0.6, 6), Color(0.38, 0.26, 0.15), Vector3(0, 5.3 - k * 0.7, z), Vector3(0, 0, 90), Vector3.ONE, false)
	for k in 3:
		Toon.add(visual, Toon.box(Vector3(0.7, 0.7, 0.7)), Color(0.7, 0.52, 0.3), Vector3(-0.6 + k * 0.55, 1.45, -1.0 + (k % 2) * 0.8), Vector3(0, k * 25, 0))
	# The trader, waving from the stern.
	var crew := Node3D.new()
	crew.position = Vector3(0.6, 1.85, 2.4)
	visual.add_child(crew)
	Toon.add(crew, Toon.body(0.22, 0.28, 0.7, 10), Color(0.3, 0.55, 0.4), Vector3(0, 0.35, 0))
	Toon.add(crew, Toon.sphere(0.24, 12, 6), Color(0.85, 0.62, 0.45), Vector3(0, 0.9, 0))
	Toon.add(crew, Toon.cyl(0.32, 0.32, 0.06, 12), Color(0.85, 0.75, 0.4), Vector3(0, 1.08, 0))
	Toon.add(crew, Toon.cyl(0.0, 0.2, 0.3, 10), Color(0.85, 0.75, 0.4), Vector3(0, 1.25, 0))
	smoke = CPUParticles3D.new()
	smoke.amount = 26
	smoke.lifetime = 2.6
	smoke.position = Vector3(0, 2.0, 1.0)
	smoke.direction = Vector3.UP
	smoke.spread = 18.0
	smoke.initial_velocity_min = 1.5
	smoke.initial_velocity_max = 2.6
	smoke.gravity = Vector3(0.3, 0.4, 0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.3
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = Toon.unshaded(Color(0.35, 0.33, 0.33, 0.55), true)
	smoke.mesh = sm
	var grad := Curve.new()
	grad.add_point(Vector2(0, 0.4))
	grad.add_point(Vector2(1, 1.6))
	smoke.scale_amount_curve = grad
	visual.add_child(smoke)


func _process(delta: float) -> void:
	t += delta
	var boat: Node3D = main.boat
	var to_b: Vector3 = boat.global_position - global_position
	to_b.y = 0.0
	var dist := to_b.length()
	if state == "distress":
		if not announced and dist < 90.0 and main.player.in_boat:
			announced = true
			main.hud.show_message("Cannon fire ahead! Redsail sloops are raiding a merchant ship!", 3.5)
		var alive := guards.filter(func(g): return is_instance_valid(g) and not g.dead)
		if alive.is_empty():
			state = "safe"
			smoke.emitting = false
			main.play_sfx("chime")
			main.hud.show_message("The merchant is safe! Sail alongside and hail them (E).", 3.5)
	elif state == "leaving":
		var fwd := Vector3(-sin(heading), 0, -cos(heading))
		global_position += fwd * 7.0 * delta
	if dist > 170.0 or (state != "leaving" and main.night > 0.6):
		for g in guards:
			if is_instance_valid(g) and not g.dead:
				g.leaving = true
		queue_free()
		return
	rotation.y = heading
	global_position.y = main.wave_height(global_position.x, global_position.z) - 0.35
	visual.rotation.z = sin(t * 0.9) * 0.05
	visual.rotation.x = sin(t * 0.7) * 0.03


func can_hail() -> bool:
	return state == "safe"


func hail() -> void:
	state = "leaving"
	main.on_merchant_rescued(self)
