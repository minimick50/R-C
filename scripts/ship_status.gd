extends Node3D
## Chain-shot and fire-shot effects on an enemy ship. Torn sails slow it to a
## crawl; a fire on deck burns away a little of its hull every few seconds.

const Toon = preload("res://scripts/toon.gd")

var ship: Node3D
var sail: Node3D
var slow_t := 0.0
var burn_t := 0.0
var burn_tick := 0.0
var flames: CPUParticles3D
var smoke: CPUParticles3D


func _ready() -> void:
	name = "Status"
	flames = CPUParticles3D.new()
	flames.amount = 26
	flames.lifetime = 0.7
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flames.emission_box_extents = Vector3(0.9, 0.2, 2.0)
	flames.direction = Vector3.UP
	flames.spread = 15.0
	flames.gravity = Vector3(0, 3.0, 0)
	flames.initial_velocity_min = 1.0
	flames.initial_velocity_max = 2.2
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.2
	var fq := QuadMesh.new()
	fq.size = Vector2(0.6, 0.6)
	fq.material = Toon.soft(Color(1.0, 0.55, 0.15, 0.9))
	flames.mesh = fq
	flames.emitting = false
	flames.position.y = 1.2
	add_child(flames)
	smoke = CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 2.2
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 1.0
	smoke.direction = Vector3.UP
	smoke.spread = 20.0
	smoke.gravity = Vector3(0, 1.5, 0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 1.8
	var sq := QuadMesh.new()
	sq.size = Vector2(1.6, 1.6)
	sq.material = Toon.soft(Color(0.18, 0.17, 0.17, 0.6))
	smoke.mesh = sq
	smoke.emitting = false
	smoke.position.y = 2.0
	add_child(smoke)


func speed_mult() -> float:
	return 0.35 if slow_t > 0.0 else 1.0


func chain(sec := 7.0) -> void:
	if slow_t <= 0.0:
		ship.main.hud.show_message("Chain shot shreds the sails! She's slowed to a crawl.", 2.0)
	slow_t = sec


func ignite(sec := 2.6) -> void:
	burn_t = sec
	burn_tick = 1.2


func _process(delta: float) -> void:
	if ship == null or ship.dead:
		flames.emitting = false
		smoke.emitting = false
		return
	slow_t = maxf(slow_t - delta, 0.0)
	if sail:
		sail.scale.y = lerpf(sail.scale.y, 0.55 if slow_t > 0.0 else 1.0, clampf(4.0 * delta, 0.0, 1.0))
	flames.emitting = burn_t > 0.0
	smoke.emitting = burn_t > 0.0 or slow_t > 0.0
	if burn_t > 0.0:
		burn_t -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 1.2
			ship.health -= 1
			ship.main.spawn_burst(ship.global_position + Vector3.UP * 1.6, Color(1.0, 0.55, 0.2), 10, 0.2)
			if ship.health <= 0:
				ship._sink()
