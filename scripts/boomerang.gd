extends Node3D
## Gale Boomerang: flies out to a target (or straight ahead), then curves back.
## Hits anything "hittable" on the way and carries small pickups home.

const Toon = preload("res://scripts/toon.gd")

const SPEED := 24.0
const RANGE := 18.0

var main: Node
var start := Vector3.ZERO
var target := Vector3.ZERO
var target_node: Node3D
var target_off := 0.0
var returning := false
var t := 0.0
var hit_list: Array = []
var carried: Array = []
var model: Node3D
var trail: CPUParticles3D
var trail_mat: StandardMaterial3D
var fire_mat: StandardMaterial3D
var fire_shown := false


func _ready() -> void:
	model = Node3D.new()
	model.scale = Vector3.ONE * 1.5
	add_child(model)
	for side in [-1.0, 1.0]:
		Toon.add(model, Toon.box(Vector3(0.75, 0.08, 0.18)), Color(0.35, 0.75, 0.95), Vector3(0.28 * side, 0, 0.2), Vector3(0, 35 * side, 0))
	Toon.add(model, Toon.sphere(0.12), Color(1.0, 0.85, 0.3), Vector3(0, 0.02, 0))
	trail = CPUParticles3D.new()
	trail.amount = 24
	trail.lifetime = 0.35
	trail.local_coords = false
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.3
	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.18)
	trail.mesh = qm
	trail_mat = Toon.unshaded(Color(0.85, 0.95, 1.0, 0.7), true)
	trail_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fire_mat = Toon.unshaded(Color(1.0, 0.5, 0.12, 0.9), true)
	fire_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	trail.material_override = trail_mat
	trail.scale_amount_min = 0.5
	trail.scale_amount_max = 1.0
	add_child(trail)


func launch(from: Vector3, to: Vector3, node: Node3D = null, off := 0.0) -> void:
	start = from
	target = to
	target_node = node
	target_off = off
	global_position = from
	main.play_sfx("whirr")


func _process(delta: float) -> void:
	t += delta
	var aflame: bool = main.boom_fire > 0.0
	if aflame != fire_shown:
		fire_shown = aflame
		trail.material_override = fire_mat if aflame else trail_mat
		trail.amount = 40 if aflame else 24
	model.rotation.y += delta * 28.0
	var p: Node3D = main.player
	var hand := p.global_position + Vector3.UP * 1.1
	if not returning:
		if is_instance_valid(target_node) and target_node.is_inside_tree():
			target = target_node.global_position + Vector3.UP * target_off
		var d := target - global_position
		var step := SPEED * delta
		if d.length() <= step or t > 1.4:
			global_position = target
			returning = true
		else:
			global_position += d.normalized() * step
	else:
		var d := hand - global_position
		var step := SPEED * 1.15 * delta
		if d.length() <= maxf(step, 0.6):
			_finish()
			return
		global_position += d.normalized() * step
	_check_hits()
	for c in carried:
		if is_instance_valid(c) and not c.collected:
			c.global_position = global_position + Vector3.DOWN * 0.3


func _check_hits() -> void:
	for e in get_tree().get_nodes_in_group("hittable"):
		if e in hit_list:
			continue
		var centre: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.6 * e.size))
		if centre.distance_to(global_position) < 0.8 + e.size * 0.6:
			hit_list.append(e)
			var dir: Vector3 = centre - main.player.global_position
			dir.y = 0.0
			e.hit(dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD, 1)
			main.spawn_burst(global_position, Color(0.85, 0.95, 1.0), 8, 0.1)
			main.play_sfx("hit")
			if not returning and not e.is_in_group("pass_through") and (e.is_in_group("enemies") or e.has_meta("hit_offset")):
				returning = true
	for pk in get_tree().get_nodes_in_group("pickups"):
		if pk in carried or pk.collected or pk.kind == "pearl" or pk.kind == "bottle":
			continue
		if pk.global_position.distance_to(global_position) < 1.3:
			carried.append(pk)
			pk.carried = true


func _finish() -> void:
	for c in carried:
		if is_instance_valid(c) and not c.collected:
			c.carried = false
			c.global_position = main.player.global_position + Vector3.UP * 0.8
	main.boomerang_returned()
	queue_free()
