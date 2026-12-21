extends StaticBody3D
## Wind crystal switch. Strike it to light it up for a while.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var puzzle: Node
var size := 0.8
var lit_time := 0.0
const LIT_DURATION := 14.0
var mat: ShaderMaterial
var gem: MeshInstance3D
var solved := false


func _ready() -> void:
	add_to_group("hittable")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.55
	sh.height = 2.2
	cs.shape = sh
	cs.position.y = 1.1
	add_child(cs)
	Toon.add(self, Toon.cyl(0.6, 0.75, 0.5, 8), Color(0.8, 0.78, 0.7), Vector3(0, 0.25, 0))
	gem = MeshInstance3D.new()
	gem.mesh = Toon.sphere(0.5, 6, 3)
	mat = Toon.mat_unique(Color(0.45, 0.5, 0.6), true, 0.04)
	gem.material_override = mat
	gem.position.y = 1.4
	gem.scale = Vector3(0.8, 1.5, 0.8)
	add_child(gem)


func is_lit() -> bool:
	return lit_time > 0.0 or solved


func hit(_dir: Vector3, _dmg: int) -> void:
	if solved:
		return
	var was := lit_time > 0.0
	lit_time = LIT_DURATION
	if not was:
		main.play_sfx("chime")
		main.spawn_burst(global_position + Vector3.UP * 1.4, Color(0.6, 0.9, 1.0), 16, 0.12)
	puzzle.check()


func _process(delta: float) -> void:
	gem.rotation.y += delta * (3.0 if is_lit() else 0.4)
	if solved:
		mat.set_shader_parameter("albedo", Color(0.6, 0.95, 1.0))
		mat.set_shader_parameter("emission_color", Color(0.4, 0.8, 1.0, 0.8))
		return
	if lit_time > 0.0:
		lit_time -= delta
		# Blink when about to go out.
		var blink := lit_time < 4.0 and fmod(lit_time, 0.4) < 0.2
		mat.set_shader_parameter("albedo", Color(0.6, 0.95, 1.0))
		mat.set_shader_parameter("emission_color", Color(0.4, 0.8, 1.0, 0.2 if blink else 0.8))
		if lit_time <= 0.0:
			main.play_sfx("tick")
	else:
		mat.set_shader_parameter("albedo", Color(0.45, 0.5, 0.6))
		mat.set_shader_parameter("emission_color", Color(0, 0, 0, 0))
