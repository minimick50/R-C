extends Node3D
## Boat cannonball: arcs through the air, smashes anything hittable.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var velocity := Vector3.ZERO
var life := 4.0
var ammo := "round"
var spin: Node3D


func _ready() -> void:
	if ammo == "chain":
		spin = Node3D.new()
		add_child(spin)
		Toon.add(spin, Toon.sphere(0.2, 10, 5), Color(0.2, 0.2, 0.24), Vector3(-0.45, 0, 0))
		Toon.add(spin, Toon.sphere(0.2, 10, 5), Color(0.2, 0.2, 0.24), Vector3(0.45, 0, 0))
		Toon.add(spin, Toon.box(Vector3(0.9, 0.06, 0.06)), Color(0.4, 0.4, 0.42), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	elif ammo == "fire":
		var b := Toon.add(self, Toon.sphere(0.3, 12, 6), Color(1.0, 0.5, 0.15), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		b.material_override = Toon.unshaded(Color(1.0, 0.55, 0.2))
		var trail := CPUParticles3D.new()
		trail.amount = 20
		trail.lifetime = 0.4
		trail.local_coords = false
		trail.direction = Vector3.UP
		trail.spread = 40.0
		trail.initial_velocity_min = 0.5
		trail.initial_velocity_max = 1.2
		trail.gravity = Vector3(0, 2, 0)
		var q := QuadMesh.new()
		q.size = Vector2(0.4, 0.4)
		q.material = Toon.soft(Color(1.0, 0.6, 0.2, 0.85))
		trail.mesh = q
		add_child(trail)
	else:
		Toon.add(self, Toon.sphere(0.28, 12, 6), Color(0.15, 0.15, 0.2))


func _physics_process(delta: float) -> void:
	life -= delta
	velocity.y -= 11.0 * delta
	if spin:
		spin.rotate_y(delta * 18.0)
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	global_position = to
	for e in get_tree().get_nodes_in_group("hittable"):
		var d: Vector3 = e.global_position - global_position
		var flat := Vector2(d.x, d.z).length()
		if flat < 1.6 + e.size * 0.6 and d.y > -3.5 and d.y < 1.0:
			e.hit(velocity.normalized() * Vector3(1, 0, 1), 3)
			var st = e.get_node_or_null("Status")
			if st != null and ammo == "chain":
				st.chain()
			elif st != null and ammo == "fire":
				st.ignite()
			_explode()
			return
	if hit:
		global_position = hit.position
		_explode()
	elif global_position.y < main.wave_height(global_position.x, global_position.z) or life <= 0.0:
		main.spawn_burst(global_position, Color(0.9, 0.97, 1.0), 16, 0.22)
		main.play_sfx("splash")
		queue_free()


func _explode() -> void:
	main.spawn_burst(global_position, Color(1.0, 0.75, 0.3), 20, 0.2)
	main.play_sfx("hit")
	queue_free()
