class_name CrystalTarget
extends StaticBody3D
## A resonance crystal on top of a pylon. Rings and lights up when struck by a thorn.

var index := 0
var lit := false
var on_hit: Callable
var _mesh: MeshInstance3D
var _under: MeshInstance3D
var _light: OmniLight3D
var _t := 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("damageable")
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.9
	shape.shape = s
	add_child(shape)
	var prism := PrismMesh.new()
	prism.size = Vector3(0.9, 1.2, 0.9)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = prism
	add_child(_mesh)
	_under = MeshInstance3D.new()
	_under.mesh = prism
	_under.rotation_degrees.x = 180
	_under.position.y = -1.2
	_mesh.add_child(_under)
	_mesh.position.y = 0.6
	_light = OmniLight3D.new()
	_light.omni_range = 7.0
	add_child(_light)
	set_lit(lit)

func set_lit(on: bool) -> void:
	lit = on
	var col := Color(0.35, 0.95, 1.0) if on else Color(0.45, 0.35, 0.6)
	var m := Build.glow(col, 3.5 if on else 0.6)
	_mesh.material_override = m
	_under.material_override = m
	_light.light_color = col
	_light.light_energy = 3.0 if on else 0.4

func _process(delta: float) -> void:
	_t += delta
	_mesh.rotation.y += delta * (1.5 if lit else 0.4)
	_mesh.position.y = 0.6 + sin(_t * 2.0) * 0.12

func take_damage(_amount: float, _from: Vector3, kind := "") -> void:
	if lit:
		return
	if kind != "bolt":
		Sfx.play_at("clang", global_position, -6.0, 1.6)
		get_tree().call_group("hud", "damage_number", global_position + Vector3.UP, 0.0, false)
		Game.say("Pip", "Energy just bounces off. It needs a solid impact - try a thorn from the crossbow.")
		return
	set_lit(true)
	Sfx.play("crystal", 0.0)
	FX.ring(global_position, Color(0.35, 0.95, 1.0), 8.0, 0.8)
	FX.beam(global_position, global_position + Vector3.UP * 60.0, Color(0.35, 0.95, 1.0), 0.3, 1.5)
	if on_hit.is_valid():
		on_hit.call(index)
