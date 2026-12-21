extends Area3D
## Updraft vent: launches the player high into the air.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var height := 14.0
var inside := false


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
	var ring := TorusMesh.new()
	ring.inner_radius = 1.1
	ring.outer_radius = 1.6
	Toon.add(self, ring, Color(0.75, 0.72, 0.68), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
	Toon.add(self, Toon.cyl(1.15, 1.15, 0.08, 16), Color(0.25, 0.3, 0.4), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, false)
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


func _physics_process(_delta: float) -> void:
	if inside and not main.player.in_boat:
		var p: CharacterBody3D = main.player
		var rel := p.global_position.y - global_position.y
		if rel < height - 1.0:
			p.velocity.y = maxf(p.velocity.y, 12.0)
		else:
			p.velocity.y = maxf(p.velocity.y, 2.0)
