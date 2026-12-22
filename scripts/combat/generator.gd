class_name ShieldGenerator
extends StaticBody3D
## A Krell barrier generator. Any weapon can wreck it; it emits `destroyed` once.

signal destroyed(gen: ShieldGenerator)

var max_hp := 160.0
var hp := 160.0
var broken := false
var label_text := "BARRIER NODE"
var _core: MeshInstance3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _t := 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("damageable")
	var dark := Build.mat(Color(0.18, 0.19, 0.22), 0.4, 0.8)
	var paint := Build.mat(Color(0.95, 0.72, 0.15), 0.45, 0.4)
	Build.cyl(self, 1.0, 0.4, dark, Vector3(0, 0.2, 0))
	Build.cyl(self, 0.7, 1.6, paint, Vector3(0, 1.2, 0), Vector3.ZERO, 0.5)
	for i in 4:
		var a := i * TAU / 4.0
		Build.box(self, Vector3(0.15, 2.2, 0.15), dark, Vector3(cos(a) * 0.75, 1.3, sin(a) * 0.75))
	_core = Build.sphere(self, 0.45, Build.glow(Color(0.4, 0.85, 1.0), 4.0), Vector3(0, 2.4, 0))
	_ring = Build.torus(self, 0.6, 0.72, Build.glow(Color(1.0, 0.6, 0.2), 2.5), Vector3(0, 2.4, 0))
	_light = Build.light(self, Vector3(0, 2.6, 0), Color(0.4, 0.85, 1.0), 2.0, 7.0)
	Build.collider_cyl(self, 0.9, 3.0, Vector3(0, 1.5, 0))
	Build.label(self, label_text, Vector3(0, 3.5, 0), Color(1.0, 0.75, 0.3), 36)

func seeker_lockable() -> bool:
	return not broken

func seeker_aim_point() -> Vector3:
	return global_position + Vector3.UP * 2.2

func _process(delta: float) -> void:
	if broken:
		return
	_t += delta
	_ring.rotation.x = _t * 1.7
	_ring.rotation.z = _t * 1.1
	_core.scale = Vector3.ONE * (1.0 + sin(_t * 6.0) * 0.08)

func take_damage(amount: float, _from: Vector3, _kind := "") -> void:
	if broken:
		return
	hp -= amount
	get_tree().call_group("hud", "damage_number", global_position + Vector3.UP * 3.2, amount, false)
	Sfx.play_at("clang", global_position, -6.0, 1.2)
	FX.sparks(global_position + Vector3.UP * 2.4, Color(0.4, 0.85, 1.0), 6, 4.0)
	if hp <= 0.0:
		set_broken(true)
		FX.explosion(global_position + Vector3.UP * 2.0, 3.5, Color(0.4, 0.85, 1.0))
		destroyed.emit(self)

func set_broken(on: bool) -> void:
	broken = on
	if on:
		hp = 0.0
		remove_from_group("damageable")
		_core.visible = false
		_ring.visible = false
		_light.visible = false
		for c in get_children():
			if c is Label3D:
				c.visible = false
