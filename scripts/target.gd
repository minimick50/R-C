extends Node3D
## A wind-eye target on top of a tall pole. Out of sword reach: hit it with the boomerang.
## The node sits at the eye; place it pole_h + 0.5 above the ground.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var size := 0.9
var lit := false
var on_lit := Callable()
var eye: MeshInstance3D
var mat: ShaderMaterial
var pole_h := 6.0


func _ready() -> void:
	Toon.add(self, Toon.cyl(0.18, 0.25, pole_h, 8), Color(0.55, 0.38, 0.2), Vector3(0, -0.5 - pole_h * 0.5, 0))
	var holder := Node3D.new()
	add_child(holder)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.55
	ring.outer_radius = 0.8
	Toon.add(holder, ring, Color(0.95, 0.85, 0.4), Vector3.ZERO, Vector3(90, 0, 0))
	eye = MeshInstance3D.new()
	eye.mesh = Toon.sphere(0.5, 12, 6)
	mat = Toon.mat_unique(Color(0.85, 0.25, 0.25), true, 0.04)
	eye.material_override = mat
	eye.scale = Vector3(1, 1, 0.5)
	holder.add_child(eye)
	add_to_group("hittable")
	set_meta("hit_offset", 0.0)


func hit(_dir: Vector3, _dmg: int) -> void:
	if lit:
		return
	lit = true
	remove_from_group("hittable")
	mat.set_shader_parameter("albedo", Color(0.5, 0.95, 1.0))
	mat.set_shader_parameter("emission_color", Color(0.4, 0.85, 1.0, 0.9))
	main.play_sfx("chime")
	main.spawn_burst(eye.global_position, Color(0.6, 0.95, 1.0), 20, 0.14)
	if on_lit.is_valid():
		on_lit.call()


func _process(delta: float) -> void:
	if main and main.player:
		var to: Vector3 = main.player.global_position - global_position
		to.y = 0.0
		if to.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 3.0, 0.0, 1.0))
