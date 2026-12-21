extends Node3D
## Four crystals guard a barrier. Light them all at once to open it.

const Toon = preload("res://scripts/toon.gd")
const CrystalScript = preload("res://scripts/crystal.gd")

var main: Node
var crystals: Array = []
var barrier: StaticBody3D
var dome: MeshInstance3D
var dome_mat: StandardMaterial3D
var solved := false
var radius := 2.6


func setup(positions: Array) -> void:
	for p in positions:
		var c := CrystalScript.new()
		c.main = main
		c.puzzle = self
		c.position = p
		main.add_child(c)
		crystals.append(c)
	barrier = StaticBody3D.new()
	barrier.collision_layer = 1
	add_child(barrier)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = 8.0
	cs.shape = sh
	cs.position.y = 2.0
	barrier.add_child(cs)
	dome = MeshInstance3D.new()
	dome.mesh = Toon.sphere(radius + 0.2, 24, 12)
	dome_mat = Toon.unshaded(Color(0.55, 0.85, 1.0, 0.35), true)
	dome_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome.material_override = dome_mat
	dome.position.y = 1.4
	dome.scale = Vector3(1, 1.3, 1)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	main.add_interactable(global_position, radius + 2.0, "Light all 4 wind crystals with your sword!", func(): pass, func(): return not solved)


func check() -> void:
	if solved:
		return
	var lit := 0
	for c in crystals:
		if c.is_lit():
			lit += 1
	if lit < crystals.size():
		main.hud.show_message("Wind crystal lit!  (%d / %d)" % [lit, crystals.size()], 2.0)
		return
	solved = true
	for c in crystals:
		c.solved = true
	main.hud.show_message("The barrier fades away!", 3.0)
	main.play_sfx("pearl")
	main.shake_camera(0.3)
	barrier.queue_free()
	var tw := create_tween()
	tw.tween_property(dome_mat, "albedo_color:a", 0.0, 1.5)
	tw.tween_callback(dome.queue_free)


func _process(_delta: float) -> void:
	if dome and is_instance_valid(dome):
		dome.rotation.y += _delta * 0.3
		if not solved:
			dome_mat.albedo_color.a = 0.3 + sin(Time.get_ticks_msec() * 0.003) * 0.08
