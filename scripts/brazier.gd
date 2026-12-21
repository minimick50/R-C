extends StaticBody3D
## A stone brazier. Throw the boomerang through a lit one to set it aflame,
## then throw the flaming boomerang at an unlit one to light it.

const Toon = preload("res://scripts/toon.gd")

const BURN_TIME := 25.0

var main: Node
var size := 0.9
var eternal := false
var lit := false
var burn := 0.0
var on_lit := Callable()
var on_out := Callable()
var flame: CPUParticles3D
var glow: MeshInstance3D
var light: OmniLight3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("hittable")
	add_to_group("pass_through")
	add_to_group("braziers")
	set_meta("hit_offset", 1.35)
	var stone := Color(0.42, 0.38, 0.36)
	Toon.add(self, Toon.cyl(0.55, 0.7, 0.3, 8), stone.darkened(0.15), Vector3(0, 0.15, 0))
	Toon.add(self, Toon.cyl(0.22, 0.3, 0.9, 8), stone, Vector3(0, 0.75, 0))
	Toon.add(self, Toon.cyl(0.75, 0.35, 0.45, 10), stone.lightened(0.05), Vector3(0, 1.4, 0))
	Toon.add(self, Toon.cyl(0.62, 0.62, 0.06, 10), Color(0.12, 0.1, 0.1), Vector3(0, 1.62, 0), Vector3.ZERO, Vector3.ONE, false)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.6
	shape.height = 1.7
	cs.shape = shape
	cs.position.y = 0.85
	add_child(cs)
	glow = MeshInstance3D.new()
	glow.mesh = Toon.sphere(0.45, 10, 5)
	glow.material_override = Toon.unshaded(Color(1.0, 0.6, 0.15, 0.55), true)
	glow.position.y = 1.75
	glow.scale = Vector3(1, 0.6, 1)
	add_child(glow)
	flame = CPUParticles3D.new()
	flame.amount = 26
	flame.lifetime = 0.7
	flame.position.y = 1.65
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = 0.35
	flame.direction = Vector3.UP
	flame.spread = 15.0
	flame.gravity = Vector3(0, 2.0, 0)
	flame.initial_velocity_min = 0.6
	flame.initial_velocity_max = 1.4
	flame.scale_amount_min = 0.6
	flame.scale_amount_max = 1.1
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.32)
	flame.mesh = qm
	var fm := Toon.soft(Color(1.0, 0.55, 0.12, 0.85))
	flame.material_override = fm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.4, 1.0))
	ramp.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	flame.color_ramp = ramp
	add_child(flame)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.omni_range = 6.0
	light.light_energy = 1.4
	light.position.y = 2.2
	add_child(light)
	if eternal:
		lit = true
	_show(lit)


func _show(on: bool) -> void:
	flame.emitting = on
	flame.visible = on
	glow.visible = on
	light.visible = on


func _thrown_near() -> bool:
	var b = main.boomerang_node
	return b != null and is_instance_valid(b) and b.global_position.distance_to(global_position + Vector3.UP * 1.35) < 2.6


func hit(_dir: Vector3, _dmg: int) -> void:
	var shot = main.hitting_shot
	if shot != null and "kind" in shot and shot.kind == "bolt":
		if lit:
			if not shot.aflame:
				shot.set_aflame()
				main.spawn_burst(global_position + Vector3.UP * 1.8, Color(1.0, 0.6, 0.2), 10, 0.12)
		elif shot.aflame:
			ignite()
		return
	if not _thrown_near():
		return
	if lit:
		if main.boom_fire <= 0.0:
			main.hud.show_message("Your boomerang catches fire!", 2.0)
		main.boom_fire = 6.0
		main.play_sfx("wind")
		main.spawn_burst(global_position + Vector3.UP * 1.8, Color(1.0, 0.6, 0.2), 10, 0.12)
	elif main.boom_fire > 0.0:
		ignite()
	else:
		main.spawn_burst(global_position + Vector3.UP * 1.6, Color(0.5, 0.45, 0.4), 6, 0.08)


func ignite(quiet := false) -> void:
	lit = true
	burn = BURN_TIME
	_show(true)
	if not quiet:
		main.play_sfx("chime")
		main.spawn_burst(global_position + Vector3.UP * 1.8, Color(1.0, 0.55, 0.15), 20, 0.15)
	if on_lit.is_valid():
		on_lit.call()


func keep_lit() -> void:
	eternal = true
	lit = true
	if flame:
		_show(true)


func _process(delta: float) -> void:
	if not lit or eternal:
		return
	burn -= delta
	if burn < 5.0:
		light.light_energy = 0.6 + 0.8 * absf(sin(burn * 6.0))
	if burn <= 0.0:
		lit = false
		light.light_energy = 1.4
		_show(false)
		main.spawn_burst(global_position + Vector3.UP * 1.7, Color(0.4, 0.4, 0.4), 8, 0.1)
		main.play_sfx("pop")
		if on_out.is_valid():
			on_out.call()
