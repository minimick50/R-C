extends StaticBody3D
## A cracked sea stack. Only a cannonball can break it, spilling the treasure inside.

const Toon = preload("res://scripts/toon.gd")
const Landform = preload("res://scripts/landform.gd")

var main: Node
var stack_id := ""
var size := 2.6
var hp := 2
var hinted := false
var visual: Node3D
var mats: Array = []
var hurt := 0.0


func _ready() -> void:
	add_to_group("hittable")
	collision_layer = 1 | 2
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 2.4
	sh.height = 12.0
	cs.shape = sh
	cs.position.y = 2.0
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var rock := Color(0.42, 0.41, 0.4)
	_part(Landform.bank(1.6, 2.6, 6.0, 9, 0.3, randf() * 40.0), rock, Vector3(0, 1.0, 0), Vector3.ZERO)
	_part(Landform.bank(1.1, 1.7, 3.0, 9, 0.2, randf() * 40.0), rock.lightened(0.05), Vector3(0.2, 5.4, -0.1), Vector3(0, 20, 4))
	_part(Toon.sphere(0.9, 10, 5), Color(0.4, 0.65, 0.35), Vector3(0.1, 7.0, 0), Vector3.ZERO)
	# Glowing cracks so it reads as breakable.
	for c in [[Vector3(0, 1.8, -2.1), 25.0], [Vector3(1.6, 2.6, -1.4), -35.0], [Vector3(-1.5, 3.4, -1.2), 60.0], [Vector3(0.8, 1.0, 1.9), -15.0]]:
		var cr := Toon.add(visual, Toon.box(Vector3(0.12, 1.6, 0.1)), Color(1.0, 0.8, 0.35), c[0], Vector3(0, 0, c[1]), Vector3.ONE, false)
		cr.material_override = Toon.unshaded(Color(1.0, 0.8, 0.35))
		var inward := Vector3(-cr.position.x, 0, -cr.position.z)
		cr.basis = Basis.looking_at(inward, Vector3.UP)
		cr.position += -inward.normalized() * 0.15
		cr.rotate_object_local(Vector3.FORWARD, deg_to_rad(c[1]))


func _part(mesh: Mesh, color: Color, pos: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color, true, 0.04)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	visual.add_child(mi)
	mats.append(m)


func _process(delta: float) -> void:
	hurt = maxf(hurt - delta, 0.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	visual.position.x = sin(hurt * 80.0) * hurt * 0.4


func hit(_dir: Vector3, dmg: int) -> void:
	if dmg < 3:
		if not hinted:
			hinted = true
			main.hud.show_message("The rock is cracked... a cannonball might break it!", 2.5)
		main.play_sfx("tick")
		return
	hp -= 1
	hurt = 0.4
	main.shake_camera(0.3)
	main.spawn_burst(global_position + Vector3.UP * 2.5, Color(0.7, 0.66, 0.6), 24, 0.3)
	if hp <= 0:
		_crumble()


func _crumble() -> void:
	remove_from_group("hittable")
	collision_layer = 0
	main.play_sfx("boom")
	main.play_sfx("pearl")
	main.on_stack_broken(self)
	for i in 4:
		main.spawn_burst(global_position + Vector3(randf_range(-2, 2), randf_range(0, 6), randf_range(-2, 2)), Color(0.6, 0.56, 0.52), 20, 0.35)
	var tw := create_tween()
	tw.tween_property(visual, "position:y", -9.0, 1.2).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(visual, "scale", Vector3(1.3, 0.4, 1.3), 1.2)
	tw.tween_callback(queue_free)
