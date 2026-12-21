extends Node3D
## Foam ball spat by crabs. Swing your sword at it to send it flying back!

const Toon = preload("res://scripts/toon.gd")

var main: Node
var velocity := Vector3.ZERO
var reflected := false
var life := 4.0
var gravity := 14.0
var shooter: Node3D = null
var tint := Color(0.85, 0.95, 1.0)
var mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("projectiles")
	mesh = Toon.add(self, Toon.sphere(0.3, 12, 6), tint)


func reflect(dir: Vector3) -> void:
	if reflected:
		return
	reflected = true
	velocity = dir * 22.0 + Vector3.UP * 3.0
	if shooter != null and is_instance_valid(shooter):
		velocity = (shooter.global_position + Vector3.UP * 0.5 - global_position).normalized() * 24.0
	life = 3.0
	mesh.material_override = Toon.mat(Color(1.0, 0.85, 0.35), true, 0.035, Color(1.0, 0.8, 0.3, 0.6))
	main.play_sfx("hit")


func _physics_process(delta: float) -> void:
	life -= delta
	velocity.y -= (0.0 if reflected and shooter != null else gravity) * delta
	if reflected and shooter != null and is_instance_valid(shooter):
		var want := (shooter.global_position + Vector3.UP * 0.5 - global_position).normalized() * 24.0
		velocity = velocity.lerp(want, clampf(5.0 * delta, 0.0, 1.0))
	var from := global_position
	var to := from + velocity * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	global_position = to
	if reflected:
		for e in get_tree().get_nodes_in_group("hittable"):
			var d: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.5 * e.size)) - global_position
			if d.length() < 1.0 + e.size * 0.6:
				e.hit(velocity.normalized() * Vector3(1, 0, 1), 3)
				_pop()
				return
	else:
		var p: Node3D = main.player
		if not p.in_boat and (p.global_position + Vector3.UP * 0.9 - global_position).length() < 0.9:
			if p.blocks(velocity * Vector3(1, 0, 1)) and p.invuln <= 0.0:
				p.block_flash = 0.25
				main.play_sfx("clang")
				reflect(p.facing)
				return
			p.take_damage(1, velocity * Vector3(1, 0, 1))
			_pop()
			return
	if hit or life <= 0.0 or global_position.y < main.wave_height(global_position.x, global_position.z):
		_pop()


func _pop() -> void:
	main.spawn_burst(global_position, Color(0.9, 0.97, 1.0), 12, 0.15)
	queue_free()
