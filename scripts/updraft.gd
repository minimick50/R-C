extends Area3D
## Updraft vent: launches the player high into the air.

const Toon = preload("res://scripts/toon.gd")
const TuftScript = preload("res://scripts/tuft.gd")

var main: Node
var height := 14.0
var inside := false
var swirl: MeshInstance3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.4
	sh.height = height
	cs.shape = sh
	cs.position.y = height * 0.5
	add_child(cs)
	body_entered.connect(func(b): if b == main.player: inside = true)
	body_exited.connect(func(b): if b == main.player: inside = false)
	# Stone vent ring.
	Toon.part(self, "vent_stones", Color(0.62, 0.6, 0.57), Vector3.ZERO, 3)
	Toon.add(self, Toon.cyl(1.15, 1.15, 0.08, 24), Color(0.12, 0.2, 0.3), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
	swirl = Toon.part(self, "vent_swirl", Color(0.75, 0.97, 1.0), Vector3(0, 0.02, 0), -1, false)
	var sm := Toon.unshaded(Color(0.72, 0.96, 1.0))
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	swirl.material_override = sm
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 1.4
	var m := BoxMesh.new()
	m.size = Vector3(0.05, 1.2, 0.05)
	m.material = Toon.unshaded(Color(1, 1, 1, 0.6), true)
	p.mesh = m
	p.particle_flag_align_y = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 1.0
	p.emission_ring_inner_radius = 0.2
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 4.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 12.0
	p.orbit_velocity_min = 0.3
	p.orbit_velocity_max = 0.5
	add_child(p)


	_clear_grass.call_deferred()


func _clear_grass() -> void:
	for t in get_tree().get_nodes_in_group("hittable"):
		if t.get_script() == TuftScript and t.global_position.distance_to(global_position) < 2.1:
			t.queue_free()


func _physics_process(delta: float) -> void:
	swirl.rotation.y += delta * 3.2
	if inside and not main.player.in_boat:
		var p: CharacterBody3D = main.player
		var rel := p.global_position.y - global_position.y
		if rel < height - 1.0:
			p.velocity.y = maxf(p.velocity.y, 12.0)
		else:
			p.velocity.y = maxf(p.velocity.y, 2.0)
