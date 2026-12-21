extends CharacterBody3D
## The hero: walks, jumps, rolls, swims and swings a sword.

const Toon = preload("res://scripts/toon.gd")

const WALK_SPEED := 7.5
const SWIM_SPEED := 4.5
const ACCEL := 45.0
const JUMP_VELOCITY := 9.0
const GRAVITY := 24.0
const ROLL_SPEED := 13.0
const ROLL_TIME := 0.42

var main: Node
var cam_rig: Node3D

var max_health := 6
var health := 6
var controls_enabled := false
var in_boat := false
var swimming := false
var head_node: Node3D
var hat_node: Node3D

var facing := Vector3(0, 0, -1)
var invuln := 0.0
var knock := Vector3.ZERO
var roll_timer := 0.0
var roll_dir := Vector3.ZERO
var attack_timer := 0.0
var attack_len := 0.3
var combo := 0
var combo_window := 0.0
var anim_t := 0.0
var input_lock := 0.0
var gliding := false
var grappling := false
var countering := 0.0
var counter_from := Vector3.ZERO
var counter_to := Vector3.ZERO
var counter_side := Vector3.ZERO
var counter_foe: Node3D = null
const COUNTER_TIME := 0.32
var cape: Node3D
var blocking := false
var shield_arm: Node3D
var shield_back: Node3D
var block_flash := 0.0
var blade: MeshInstance3D
var sword_node: Node3D
var gun_root: Node3D
var guns := {}
var aiming := false
var recoil_t := 0.0
var sword_level := 0
var charge := 0.0
const CHARGE_TIME := 0.75
var blade_mat: Material
var glow_mat: Material

var visual: Node3D
var body_root: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var scarf: Node3D
var trail: MeshInstance3D
var trail_mat: StandardMaterial3D
var trail_time := 0.0
var dust: CPUParticles3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 64
	floor_snap_length = 0.3
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	_build_model()
	_build_trail()
	_build_dust()


func _build_trail() -> void:
	# A crescent "swoosh" shown briefly when slashing.
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 18
	for i in seg:
		var a0 := lerpf(-1.4, 1.4, float(i) / seg)
		var a1 := lerpf(-1.4, 1.4, float(i + 1) / seg)
		var w0 := sin(PI * float(i) / seg)
		var w1 := sin(PI * float(i + 1) / seg)
		var r_in0 := 1.6 - 0.6 * w0
		var r_in1 := 1.6 - 0.6 * w1
		var p0 := Vector3(sin(a0), 0, -cos(a0))
		var p1 := Vector3(sin(a1), 0, -cos(a1))
		im.surface_add_vertex(p0 * r_in0)
		im.surface_add_vertex(p0 * 1.7)
		im.surface_add_vertex(p1 * 1.7)
		im.surface_add_vertex(p0 * r_in0)
		im.surface_add_vertex(p1 * 1.7)
		im.surface_add_vertex(p1 * r_in1)
	im.surface_end()
	trail = MeshInstance3D.new()
	trail.mesh = im
	trail_mat = StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail_mat.albedo_color = Color(1, 1, 1, 0)
	trail.material_override = trail_mat
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.position.y = 1.0
	trail.visible = false
	visual.add_child(trail)


func _build_dust() -> void:
	dust = CPUParticles3D.new()
	dust.amount = 16
	dust.lifetime = 0.5
	dust.local_coords = false
	var m := SphereMesh.new()
	m.radius = 0.12
	m.height = 0.24
	m.radial_segments = 6
	m.rings = 3
	m.material = Toon.unshaded(Color(0.95, 0.95, 0.9, 0.8), true)
	dust.mesh = m
	dust.direction = Vector3.UP
	dust.spread = 60.0
	dust.gravity = Vector3(0, 1.0, 0)
	dust.initial_velocity_min = 0.5
	dust.initial_velocity_max = 1.5
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	dust.scale_amount_curve = c
	dust.emitting = false
	dust.position.y = 0.1
	add_child(dust)


func _build_model() -> void:
	var skin := Color(0.92, 0.72, 0.56)
	var coat := Color(0.15, 0.26, 0.29)
	var shirt := Color(0.9, 0.86, 0.76)
	var pants := Color(0.24, 0.2, 0.18)
	var boots := Color(0.22, 0.14, 0.09)
	var hair := Color(0.18, 0.12, 0.08)
	var band := Color(0.66, 0.17, 0.14)
	var brass := Color(0.85, 0.66, 0.33)
	var leather := Color(0.4, 0.26, 0.15)

	visual = Node3D.new()
	add_child(visual)
	body_root = Node3D.new()
	visual.add_child(body_root)
	cape = Node3D.new()
	cape.position = Vector3(0, 1.25, 0.2)
	cape.visible = false
	body_root.add_child(cape)
	for side in [-1.0, 1.0]:
		for k in 3:
			var fw := Toon.add(cape, Toon.sphere(0.3, 10, 5), Color(0.9, 0.88, 0.82) if k < 2 else Color(0.66, 0.17, 0.14),
				Vector3(side * (0.35 + k * 0.38), 0.12 - k * 0.06, 0.05 + k * 0.06), Vector3(0, 0, side * (70 - k * 8)), Vector3(0.45, 1.3, 0.08))

	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.15 * side, 0.7, 0)
		body_root.add_child(leg)
		Toon.add(leg, Toon.capsule(0.11, 0.62), pants, Vector3(0, -0.22, 0))
		Toon.add(leg, Toon.cyl(0.13, 0.12, 0.38, 10), boots, Vector3(0, -0.46, 0))
		Toon.add(leg, Toon.cyl(0.15, 0.15, 0.07, 10), boots.lightened(0.15), Vector3(0, -0.27, 0))
		Toon.add(leg, Toon.box(Vector3(0.2, 0.1, 0.34)), boots, Vector3(0, -0.64, -0.06))
		if side < 0.0:
			leg_l = leg
		else:
			leg_r = leg

	# Torso: shirt under a long sea coat.
	Toon.add(body_root, Toon.cyl(0.22, 0.27, 0.62, 12), shirt, Vector3(0, 1.08, -0.02))
	for side in [-1.0, 1.0]:
		var half := Toon.add(body_root, Toon.cyl(0.26, 0.31, 0.68, 14), coat, Vector3(0.07 * side, 1.08, 0.03), Vector3(0, 0, -3.0 * side), Vector3(0.72, 1.0, 0.95))
		half.rotation_degrees.y = 0.0
		Toon.add(body_root, Toon.box(Vector3(0.07, 0.6, 0.04)), coat.lightened(0.14), Vector3(0.085 * side, 1.08, -0.255), Vector3(0, 0, -5.0 * side), Vector3.ONE, false)
		for k in 3:
			Toon.add(body_root, Toon.sphere(0.025, 6, 3), brass, Vector3(0.13 * side, 1.25 - k * 0.14, -0.245), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(body_root, Toon.cyl(0.29, 0.29, 0.1, 14), leather, Vector3(0, 0.86, 0), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(body_root, Toon.box(Vector3(0.14, 0.12, 0.04)), brass, Vector3(0, 0.86, -0.29), Vector3.ZERO, Vector3.ONE, false)
	# Holster with the flintlock on the left hip.
	Toon.add(body_root, Toon.box(Vector3(0.1, 0.26, 0.18)), leather.darkened(0.2), Vector3(-0.3, 0.74, -0.02), Vector3(0, 0, 10))
	Toon.add(body_root, Toon.box(Vector3(0.06, 0.1, 0.22)), Color(0.35, 0.22, 0.13), Vector3(-0.31, 0.9, 0.0), Vector3(0, 0, 10), Vector3.ONE, false)
	# Coat tails that swing behind (they use the old scarf animation).
	scarf = Node3D.new()
	scarf.position = Vector3(0, 0.84, 0.2)
	body_root.add_child(scarf)
	for side in [-1.0, 1.0]:
		Toon.add(scarf, Toon.box(Vector3(0.22, 0.05, 0.5)), coat, Vector3(0.12 * side, 0, 0.22), Vector3(0, 0, 0))

	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.33 * side, 1.32, 0)
		body_root.add_child(arm)
		Toon.add(arm, Toon.capsule(0.09, 0.52), coat, Vector3(0, -0.2, 0))
		Toon.add(arm, Toon.cyl(0.1, 0.11, 0.1, 10), coat.lightened(0.15), Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(arm, Toon.sphere(0.085, 10, 5), skin, Vector3(0, -0.5, 0))
		if side < 0.0:
			arm_l = arm
		else:
			arm_r = arm
	shield_arm = _make_shield()
	shield_arm.position = Vector3(0.06, -0.5, 0)
	shield_arm.visible = false
	arm_l.add_child(shield_arm)
	shield_back = _make_shield()
	shield_back.position = Vector3(0.0, 1.12, 0.3)
	shield_back.rotation.x = PI / 2.0
	shield_back.scale = Vector3.ONE * 0.85
	body_root.add_child(shield_back)
	# Cutlass in the right hand: curved blade, brass basket guard.
	var sword := Node3D.new()
	sword.position = Vector3(0, -0.5, 0)
	sword.rotation.x = -PI / 2.0
	arm_r.add_child(sword)
	sword_node = sword
	gun_root = Node3D.new()
	gun_root.position = Vector3(0, -0.5, 0)
	gun_root.rotation.x = -PI / 2.0
	gun_root.visible = false
	arm_r.add_child(gun_root)
	_build_guns()
	Toon.add(sword, Toon.cyl(0.035, 0.035, 0.2, 6), leather.darkened(0.3), Vector3(0, 0, 0.04), Vector3(90, 0, 0))
	Toon.add(sword, Toon.torus(0.1, 0.14, 12, 4), brass, Vector3(0.0, 0.0, -0.06), Vector3(0, 90, 0), Vector3(1, 1, 0.9), false)
	Toon.add(sword, Toon.box(Vector3(0.2, 0.05, 0.05)), brass, Vector3(0, 0, -0.08))
	blade = Toon.add(sword, Toon.box(Vector3(0.075, 0.025, 0.62)), Color(0.82, 0.84, 0.86), Vector3(0, 0, -0.4))
	var tip := Toon.add(sword, Toon.box(Vector3(0.07, 0.025, 0.4)), Color(0.82, 0.84, 0.86), Vector3(0.05, 0, -0.85), Vector3(0, -14, 0))
	tip.material_override = blade.material_override
	blade_mat = blade.material_override
	glow_mat = Toon.mat(Color(0.85, 0.93, 1.0), false, 0.03, Color(0.6, 0.85, 1.0, 0.9))

	# Head: a weathered young sailor in a red bandana.
	var head := Node3D.new()
	head.position = Vector3(0, 1.72, 0)
	body_root.add_child(head)
	head_node = head
	Toon.add(body_root, Toon.cyl(0.08, 0.1, 0.14, 8), skin, Vector3(0, 1.48, 0))
	Toon.add(head, Toon.sphere(0.27, 18, 10), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.92, 1.05, 0.98))
	Toon.add(head, Toon.sphere(0.285, 18, 10), hair, Vector3(0, 0.07, 0.04), Vector3(-15, 0, 0), Vector3(0.97, 1.0, 0.97))
	Toon.add(head, Toon.sphere(0.12, 10, 5), hair, Vector3(0, -0.02, 0.27), Vector3.ZERO, Vector3(0.8, 1.0, 0.8))
	Toon.add(head, Toon.cyl(0.05, 0.03, 0.32, 6), hair, Vector3(0, -0.2, 0.32), Vector3(20, 0, 0))
	Toon.add(head, Toon.sphere(0.29, 18, 10), band, Vector3(0, 0.1, 0.02), Vector3(-12, 0, 0), Vector3(0.97, 0.6, 0.97))
	Toon.add(head, Toon.sphere(0.06, 8, 4), band, Vector3(0.12, 0.1, 0.28), Vector3.ZERO, Vector3(1, 0.7, 0.7), false)
	Toon.add(head, Toon.box(Vector3(0.06, 0.24, 0.03)), band, Vector3(0.15, -0.02, 0.3), Vector3(20, 0, -20), Vector3.ONE, false)
	for side in [-1.0, 1.0]:
		Toon.add(head, Toon.sphere(0.042, 10, 5), Toon.EYE, Vector3(0.1 * side, 0.0, -0.25), Vector3.ZERO, Vector3(0.95, 1.25, 0.6), false)
		Toon.add(head, Toon.box(Vector3(0.09, 0.022, 0.02)), hair, Vector3(0.1 * side, 0.085, -0.255), Vector3(0, 0, 10 * side), Vector3.ONE, false)
		Toon.add(head, Toon.sphere(0.045, 8, 4), Color(0.94, 0.62, 0.55), Vector3(0.15 * side, -0.07, -0.21), Vector3.ZERO, Vector3(1.0, 0.6, 0.4), false)
	Toon.add(head, Toon.cyl(0.0, 0.04, 0.09, 6), skin.darkened(0.08), Vector3(0, -0.04, -0.27), Vector3(-90, 0, 0), Vector3.ONE, false)
	Toon.add(head, Toon.box(Vector3(0.07, 0.012, 0.02)), Color(0.45, 0.25, 0.2), Vector3(0, -0.13, -0.24), Vector3.ZERO, Vector3.ONE, false)


func _build_guns() -> void:
	var wood := Color(0.42, 0.25, 0.14)
	var steel := Color(0.42, 0.43, 0.46)
	var brass := Color(0.85, 0.66, 0.33)
	var g := Node3D.new()
	Toon.add(g, Toon.box(Vector3(0.07, 0.2, 0.1)), wood, Vector3(0, -0.06, 0.06), Vector3(-25, 0, 0), Vector3.ONE, false)
	Toon.add(g, Toon.cyl(0.035, 0.04, 0.5, 8), steel, Vector3(0, 0.04, -0.2), Vector3(90, 0, 0), Vector3.ONE, false)
	Toon.add(g, Toon.box(Vector3(0.06, 0.06, 0.3)), wood, Vector3(0, 0.0, -0.08), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(g, Toon.cyl(0.045, 0.045, 0.04, 8), brass, Vector3(0, 0.04, -0.44), Vector3(90, 0, 0), Vector3.ONE, false)
	Toon.add(g, Toon.box(Vector3(0.02, 0.07, 0.04)), steel.darkened(0.3), Vector3(0, 0.1, 0.04), Vector3(-30, 0, 0), Vector3.ONE, false)
	g.set_meta("muzzle", 0.46)
	guns["Flintlock"] = g
	var c := Node3D.new()
	Toon.add(c, Toon.box(Vector3(0.07, 0.09, 0.75)), wood, Vector3(0, 0, -0.18), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(c, Toon.box(Vector3(0.78, 0.04, 0.05)), wood.darkened(0.25), Vector3(0, 0.03, -0.5), Vector3(0, 0, 0), Vector3.ONE, false)
	for side in [-1.0, 1.0]:
		Toon.add(c, Toon.box(Vector3(0.012, 0.012, 0.42)), Color(0.85, 0.82, 0.72), Vector3(0.19 * side, 0.06, -0.32), Vector3(0, -24 * side, 0), Vector3.ONE, false)
	Toon.add(c, Toon.cyl(0.015, 0.015, 0.5, 4), Color(0.45, 0.32, 0.2), Vector3(0, 0.07, -0.33), Vector3(90, 0, 0), Vector3.ONE, false)
	Toon.add(c, Toon.box(Vector3(0.04, 0.04, 0.1)), brass, Vector3(0, -0.06, -0.05), Vector3.ZERO, Vector3.ONE, false)
	c.set_meta("muzzle", 0.6)
	c.set_meta("two_hand", true)
	guns["Crossbow"] = c
	var b := Node3D.new()
	Toon.add(b, Toon.box(Vector3(0.07, 0.12, 0.42)), wood, Vector3(0, -0.03, 0.08), Vector3(-8, 0, 0), Vector3.ONE, false)
	Toon.add(b, Toon.cyl(0.05, 0.045, 0.45, 10), brass, Vector3(0, 0.05, -0.32), Vector3(90, 0, 0), Vector3.ONE, false)
	Toon.add(b, Toon.cyl(0.11, 0.05, 0.14, 12), brass, Vector3(0, 0.05, -0.6), Vector3(90, 0, 0), Vector3.ONE, false)
	Toon.add(b, Toon.torus(0.07, 0.11, 12, 4), brass.darkened(0.2), Vector3(0, 0.05, -0.67), Vector3(90, 0, 0), Vector3.ONE, false)
	b.set_meta("muzzle", 0.7)
	b.set_meta("two_hand", true)
	guns["Blunderbuss"] = b
	var x := Node3D.new()
	Toon.add(x, Toon.box(Vector3(0.08, 0.2, 0.11)), wood.darkened(0.2), Vector3(0, -0.07, 0.07), Vector3(-20, 0, 0), Vector3.ONE, false)
	Toon.add(x, Toon.cyl(0.07, 0.08, 0.36, 10), brass, Vector3(0, 0.05, -0.12), Vector3(90, 0, 0), Vector3.ONE, false)
	for k in 3:
		var coil := Toon.add(x, Toon.torus(0.08, 0.11, 12, 4), Color(0.4, 0.85, 1.0), Vector3(0, 0.05, -0.02 - k * 0.1), Vector3(90, 0, 0), Vector3.ONE, false)
		coil.material_override = Toon.unshaded(Color(0.45, 0.88, 1.0))
	Toon.add(x, Toon.cyl(0.03, 0.05, 0.22, 8), steel, Vector3(0, 0.05, -0.4), Vector3(90, 0, 0), Vector3.ONE, false)
	var orb := Toon.add(x, Toon.sphere(0.06, 10, 5), Color(0.7, 0.95, 1.0), Vector3(0, 0.16, 0.0), Vector3.ZERO, Vector3.ONE, false)
	orb.material_override = Toon.unshaded(Color(0.75, 0.97, 1.0))
	x.set_meta("muzzle", 0.52)
	guns["Gale Blaster"] = x
	for n in guns:
		guns[n].visible = false
		gun_root.add_child(guns[n])


func show_gun(gun_name: String) -> void:
	for n in guns:
		guns[n].visible = n == gun_name


func muzzle_position() -> Vector3:
	var cur: String = main.weapons.current
	var m: float = guns[cur].get_meta("muzzle", 0.5) if guns.has(cur) else 0.5
	if not aiming:
		return global_position + Vector3.UP * 1.3 + facing * 0.8
	return gun_root.global_transform * Vector3(0, 0.04, -m)


func recoil() -> void:
	recoil_t = 0.18


func _make_shield() -> Node3D:
	## A small steel buckler with a brass rim.
	var sh := Node3D.new()
	Toon.add(sh, Toon.cyl(0.3, 0.3, 0.06, 18), Color(0.55, 0.57, 0.6))
	Toon.add(sh, Toon.torus(0.27, 0.33, 18, 4), Color(0.8, 0.62, 0.3), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1, 0.6, 1), false)
	Toon.add(sh, Toon.sphere(0.09, 10, 5), Color(0.8, 0.62, 0.3), Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(1, 0.6, 1), false)
	return sh


func set_hat(hat_name: String) -> void:
	if hat_node != null:
		hat_node.queue_free()
		hat_node = null
	if hat_name == "" or head_node == null:
		return
	hat_node = Node3D.new()
	hat_node.position = Vector3(0, 0.18, 0.03)
	hat_node.scale = Vector3.ONE * 0.74
	hat_node.rotation_degrees = Vector3(-12, 0, 0)
	head_node.add_child(hat_node)
	var gold := Color(0.98, 0.78, 0.25)
	match hat_name:
		"Straw Hat":
			var straw := Color(0.93, 0.8, 0.45)
			Toon.add(hat_node, Toon.cyl(0.78, 0.78, 0.04, 24), straw, Vector3(0, 0.02, 0))
			Toon.add(hat_node, Toon.cyl(0.33, 0.38, 0.26, 20), straw, Vector3(0, 0.15, 0))
			Toon.add(hat_node, Toon.cyl(0.385, 0.385, 0.08, 20), Color(0.85, 0.2, 0.2), Vector3(0, 0.07, 0), Vector3.ZERO, Vector3.ONE, false)
		"Sailor Cap":
			Toon.add(hat_node, Toon.cyl(0.4, 0.42, 0.22, 20), Color(0.97, 0.97, 0.95), Vector3(0, 0.1, 0))
			Toon.add(hat_node, Toon.cyl(0.43, 0.43, 0.08, 20), Color(0.15, 0.3, 0.6), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, false)
			Toon.add(hat_node, Toon.box(Vector3(0.36, 0.04, 0.22)), Color(0.12, 0.12, 0.18), Vector3(0, 0.0, -0.46), Vector3(8, 0, 0), Vector3.ONE, false)
			Toon.add(hat_node, Toon.sphere(0.06, 8, 4), gold, Vector3(0, 0.1, -0.41), Vector3.ZERO, Vector3(1, 1, 0.5), false)
		"Tricorn":
			var black := Color(0.1, 0.08, 0.1)
			Toon.add(hat_node, Toon.cyl(0.66, 0.66, 0.08, 3), black, Vector3(0, 0.03, 0), Vector3(0, 60, 0))
			Toon.add(hat_node, Toon.cyl(0.67, 0.67, 0.04, 3), gold, Vector3(0, 0.08, 0), Vector3(0, 60, 0), Vector3.ONE, false)
			Toon.add(hat_node, Toon.cyl(0.3, 0.38, 0.32, 16), black, Vector3(0, 0.2, 0))
			Toon.add(hat_node, Toon.box(Vector3(0.07, 0.36, 0.07)), Color(0.95, 0.95, 0.95), Vector3(0.26, 0.38, 0.12), Vector3(0, 0, -30), Vector3.ONE, false)
		"Ember Circlet":
			Toon.add(hat_node, Toon.torus(0.32, 0.4), Color(0.3, 0.22, 0.2), Vector3(0, 0.04, 0))
			for i in 5:
				var a := i * TAU / 5.0
				var fl := Toon.add(hat_node, Toon.cyl(0.0, 0.07, 0.22, 6), Color(1.0, 0.5, 0.12), Vector3(cos(a) * 0.36, 0.16, sin(a) * 0.36), Vector3.ZERO, Vector3.ONE, false)
				fl.material_override = Toon.unshaded(Color(1.0, 0.55 + 0.08 * (i % 2), 0.15))
		"Gale Crown":
			Toon.add(hat_node, Toon.cyl(0.38, 0.38, 0.18, 20), gold, Vector3(0, 0.08, 0))
			for i in 6:
				var a := i * TAU / 6.0
				Toon.add(hat_node, Toon.cyl(0.0, 0.08, 0.2, 6), gold, Vector3(cos(a) * 0.33, 0.27, sin(a) * 0.33), Vector3.ZERO, Vector3.ONE, false)
			var gem := Toon.add(hat_node, Toon.sphere(0.07, 10, 5), Color(0.4, 0.85, 1.0), Vector3(0, 0.08, -0.38), Vector3.ZERO, Vector3(1, 1, 0.6), false)
			gem.material_override = Toon.unshaded(Color(0.5, 0.9, 1.0))


func set_blade(level: int) -> void:
	sword_level = level
	if level >= 1:
		blade.material_override = Toon.mat(Color(0.55, 0.9, 1.0), true, 0.03, Color(0.4, 0.85, 1.0, 0.55))
		blade_mat = blade.material_override
		blade.scale = Vector3(1.25, 1.0, 1.15)
		var a := trail_mat.albedo_color.a
		trail_mat.albedo_color = Color(0.55, 0.9, 1.0, a)


func blocks(from_dir: Vector3) -> bool:
	var d := Vector3(from_dir.x, 0, from_dir.z)
	if not blocking or d.length() < 0.01:
		return false
	return facing.dot(-d.normalized()) > 0.3


func _physics_process(delta: float) -> void:
	invuln = maxf(invuln - delta, 0.0)
	if in_boat:
		return
	if grappling:
		_animate(delta, 0.0)
		return
	if countering > 0.0:
		_update_counter(delta)
		return
	attack_timer = maxf(attack_timer - delta, 0.0)
	combo_window = maxf(combo_window - delta, 0.0)
	knock = knock.move_toward(Vector3.ZERO, 30.0 * delta)

	var input := Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw: float = cam_rig.yaw if cam_rig else 0.0
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()

	var water_y: float = main.wave_height(global_position.x, global_position.z)
	var was_swimming := swimming
	swimming = global_position.y < water_y - 0.85 and not is_on_floor()
	if swimming and not was_swimming and velocity.y < -4.0:
		main.spawn_burst(Vector3(global_position.x, water_y, global_position.z), Color(0.9, 0.97, 1.0), 18, 0.2)
		main.play_sfx("splash")

	if roll_timer > 0.0:
		roll_timer -= delta
		velocity.x = roll_dir.x * ROLL_SPEED
		velocity.z = roll_dir.z * ROLL_SPEED
	elif swimming:
		var target := dir * SWIM_SPEED
		velocity.x = move_toward(velocity.x, target.x, ACCEL * 0.5 * delta)
		velocity.z = move_toward(velocity.z, target.z, ACCEL * 0.5 * delta)
	else:
		var speed := WALK_SPEED
		if blocking:
			speed *= 0.35
		elif aiming:
			speed *= 0.45
		elif main.lock_target != null:
			speed *= 0.8
		if attack_timer > 0.0:
			speed *= 0.25
		var target := dir * speed
		velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
		velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)

	aiming = controls_enabled and Input.is_action_pressed("aim") and not swimming and roll_timer <= 0.0 \
		and not gliding and main.weapons.has_any() and input_lock <= 0.0
	blocking = controls_enabled and Input.is_action_pressed("shield") and not swimming \
		and roll_timer <= 0.0 and attack_timer <= 0.0 and not gliding and not aiming
	block_flash = maxf(block_flash - delta, 0.0)
	if blocking or aiming:
		var cam_fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		facing = _turn(facing, cam_fwd, clampf((22.0 if aiming else 10.0) * delta, 0.0, 1.0))
	elif main.lock_target != null and is_instance_valid(main.lock_target) and attack_timer <= 0.0 and roll_timer <= 0.0:
		var to_l: Vector3 = main.lock_target.global_position - global_position
		to_l.y = 0.0
		if to_l.length() > 0.3:
			facing = _turn(facing, to_l.normalized(), clampf(12.0 * delta, 0.0, 1.0))
	elif dir.length() > 0.1 and attack_timer <= 0.0 and roll_timer <= 0.0:
		facing = _turn(facing, dir.normalized(), clampf(14.0 * delta, 0.0, 1.0))

	if swimming:
		var float_y := water_y - 1.15
		velocity.y = lerpf(velocity.y, (float_y - global_position.y) * 6.0, clampf(8.0 * delta, 0.0, 1.0))
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	gliding = main.has_glider and controls_enabled and not swimming and not is_on_floor() and velocity.y < 0.0 \
		and roll_timer <= 0.0 and Input.is_action_pressed("jump")
	if gliding:
		velocity.y = maxf(velocity.y, -2.2)
		var gtarget := dir * WALK_SPEED * 1.35
		velocity.x = move_toward(velocity.x, gtarget.x, ACCEL * 0.6 * delta)
		velocity.z = move_toward(velocity.z, gtarget.z, ACCEL * 0.6 * delta)
	cape.visible = gliding

	input_lock = maxf(input_lock - delta, 0.0)
	if controls_enabled and input_lock <= 0.0:
		if Input.is_action_just_pressed("jump") and is_on_floor() and roll_timer <= 0.0:
			velocity.y = JUMP_VELOCITY
		if Input.is_action_just_pressed("roll") and roll_timer <= 0.0 and not swimming and attack_timer <= 0.0:
			roll_timer = ROLL_TIME
			roll_dir = dir.normalized() if dir.length() > 0.1 else facing
			facing = roll_dir
		if aiming:
			if Input.is_action_just_pressed("attack"):
				main.weapons.fire()
			charge = 0.0
		elif Input.is_action_just_pressed("attack") and attack_timer <= 0.05 and roll_timer <= 0.0 and not swimming:
			_attack()
			charge = 0.0
		elif Input.is_action_pressed("attack") and attack_timer <= 0.0 and roll_timer <= 0.0 and not swimming and not blocking:
			var was := charge
			charge += delta
			if was < CHARGE_TIME and charge >= CHARGE_TIME:
				blade.material_override = glow_mat
				main.play_sfx("tick")
				main.spawn_burst(global_position + Vector3.UP * 1.0 + facing * 0.6, Color(0.7, 0.95, 1.0), 10, 0.08)
		if Input.is_action_just_released("attack") or not Input.is_action_pressed("attack") or swimming or roll_timer > 0.0:
			if charge >= CHARGE_TIME and Input.is_action_just_released("attack") and not swimming and roll_timer <= 0.0:
				_attack(true)
			if charge > 0.0:
				blade.material_override = blade_mat
			charge = 0.0

	velocity.x += knock.x
	velocity.z += knock.z
	move_and_slide()
	velocity.x -= knock.x
	velocity.z -= knock.z

	if global_position.y < -30.0:
		main.player_died()

	_animate(delta, Vector2(velocity.x, velocity.z).length())


func _attack(charged := false) -> void:
	if not charged and is_on_floor() and not swimming:
		var foe: Node3D = main.counter_target()
		if foe != null:
			_start_counter(foe)
			return
	combo = combo + 1 if combo_window > 0.0 and combo < 3 else 1
	if charged:
		combo = 3
	# Soft auto-aim: turn toward the nearest enemy roughly in front of us.
	var best: Node3D = null
	var best_d := 5.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var to_e: Vector3 = e.global_position - global_position
		to_e.y = 0.0
		var dist := to_e.length()
		if dist < best_d and dist > 0.01 and facing.dot(to_e / dist) > -0.2:
			best = e
			best_d = dist
	if best:
		var to_b := best.global_position - global_position
		to_b.y = 0.0
		facing = to_b.normalized()
	attack_len = 0.5 if combo == 3 else 0.28
	attack_timer = attack_len
	combo_window = attack_len + 0.35
	if is_on_floor():
		velocity.x += facing.x * 5.0
		velocity.z += facing.z * 5.0
	var spin := combo == 3
	var reach := 3.0 if spin else 2.5
	if charged:
		reach = 4.2
		main.shake_camera(0.2)
		main.spawn_burst(global_position + Vector3.UP * 0.8, Color(0.75, 0.95, 1.0), 26, 0.12)
	var dmg := 2 if spin else 1 + sword_level
	var hit_any := false
	for e in get_tree().get_nodes_in_group("hittable"):
		var d: Vector3 = e.global_position - global_position
		if absf(d.y) > 2.5 * e.size:
			continue
		d.y = 0.0
		if d.length() > reach + e.size * 0.6:
			continue
		if spin or d.length() < 0.6 or facing.dot(d.normalized()) > 0.25:
			e.hit(d.normalized() if d.length() > 0.01 else facing, dmg)
			hit_any = true
	for f in get_tree().get_nodes_in_group("projectiles"):
		var d: Vector3 = f.global_position - global_position - Vector3.UP * 0.9
		if d.length() < 2.8 and (spin or facing.dot(d.normalized()) > 0.0):
			var cam_dir: Vector3 = Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
			f.reflect(facing if spin else facing.lerp(cam_dir, 0.3).normalized())
			hit_any = true
	main.play_swing(hit_any)
	trail_time = 0.16 if not spin else 0.4
	trail.visible = true
	trail.scale = Vector3(1.6, 1, 1.6) if spin else Vector3.ONE
	if charged:
		trail.scale = Vector3(2.3, 1, 2.3)
		trail_time = 0.5
	trail.rotation = Vector3(0, 0, 0.35 if combo == 1 else -0.35)


func _animate(delta: float, hspeed: float) -> void:
	if trail_time > 0.0:
		trail_time -= delta
		trail_mat.albedo_color.a = clampf(trail_time * 5.0, 0.0, 0.7)
		if combo == 3:
			trail.rotation.y += delta * 25.0
		if trail_time <= 0.0:
			trail.visible = false
	dust.emitting = is_on_floor() and hspeed > 5.5 and not swimming
	anim_t += delta * (4.0 + hspeed * 1.3)
	visual.rotation.y = atan2(-facing.x, -facing.z)
	var walk := clampf(hspeed / WALK_SPEED, 0.0, 1.0)
	var swing := sin(anim_t) * 0.8 * walk

	if swimming:
		leg_l.rotation.x = sin(anim_t * 1.5) * 0.5
		leg_r.rotation.x = -sin(anim_t * 1.5) * 0.5
		arm_l.rotation = Vector3(2.4 + sin(anim_t) * 0.6, 0, 0)
		arm_r.rotation = Vector3(2.4 - sin(anim_t) * 0.6, 0, 0)
		body_root.rotation.x = -0.5
		body_root.position.z = 0.0
		body_root.position.y = 0.2
	else:
		body_root.rotation.x = 0.0
		body_root.position.z = 0.0
		body_root.position.y = absf(sin(anim_t)) * 0.08 * walk
		if not is_on_floor():
			leg_l.rotation.x = -0.6
			leg_r.rotation.x = 0.3
		else:
			leg_l.rotation.x = swing
			leg_r.rotation.x = -swing
		arm_l.rotation = Vector3(-swing * 0.8, 0, -0.15)
		if blocking:
			var kick := block_flash * 1.2
			arm_l.rotation = Vector3(1.3 - kick, -0.2, -0.25)
			arm_r.rotation = Vector3(0.6, 0, 0.3)
		# Right arm: sword held out, or slashing.
		if attack_timer > 0.0:
			var p := 1.0 - attack_timer / attack_len
			var e := 1.0 - pow(1.0 - p, 3.0)
			match combo:
				1:
					arm_r.rotation = Vector3(1.45, lerpf(-1.6, 1.4, e), 0)
				2:
					arm_r.rotation = Vector3(1.45, lerpf(1.4, -1.6, e), 0)
				_:
					arm_r.rotation = Vector3(1.5, -1.5, 0)
					visual.rotation.y += e * TAU
		elif not blocking:
			arm_r.rotation = Vector3(0.35 + swing * 0.5, 0, 0.15)
		if gliding:
			arm_l.rotation = Vector3(0.2, 0, -1.35 + sin(anim_t * 0.6) * 0.08)
			arm_r.rotation = Vector3(0.2, 0, 1.35 - sin(anim_t * 0.6) * 0.08)
			leg_l.rotation.x = 0.25
			leg_r.rotation.x = 0.35
			body_root.rotation.x = -0.25
			cape.rotation.z = sin(anim_t * 0.6) * 0.06

	if roll_timer > 0.0:
		var b := Basis(Vector3.RIGHT, -(1.0 - roll_timer / ROLL_TIME) * TAU)
		body_root.transform = Transform3D(b, Vector3(0, 0.75, 0) + b * Vector3(0, -0.75, 0))
	scarf.rotation.x = 1.35 + sin(anim_t * 2.0) * 0.06 - walk * 0.55
	scarf.rotation.y = sin(anim_t * 1.3) * 0.08

	shield_arm.visible = blocking
	shield_back.visible = not blocking and not gliding
	recoil_t = maxf(recoil_t - delta, 0.0)
	sword_node.visible = not aiming
	gun_root.visible = aiming
	if aiming:
		var pitch: float = cam_rig.pitch if cam_rig else 0.0
		var kick := recoil_t * 2.2
		arm_r.rotation = Vector3(PI * 0.5 + pitch * 0.9 + 0.12 + kick, 0, 0.08)
		var cur: String = main.weapons.current
		if guns.has(cur) and guns[cur].get_meta("two_hand", false):
			arm_l.rotation = Vector3(PI * 0.5 + pitch * 0.9 + kick, 0, -0.55)
	# Blink while invulnerable after getting hit.
	visual.visible = (invuln <= 0.0 or fmod(invuln, 0.16) > 0.08) and not (cam_rig and cam_rig.zoom > 0.2)


func take_damage(amount: int, from_dir: Vector3, unblockable := false) -> bool:
	if invuln > 0.0 or roll_timer > 0.0 or in_boat or health <= 0:
		return false
	if not unblockable and blocks(from_dir):
		knock = Vector3(from_dir.x, 0, from_dir.z).normalized() * 6.0
		invuln = 0.0
		block_flash = 0.25
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.0 + facing * 0.7, Color(1.0, 0.95, 0.6), 12, 0.12)
		main.shake_camera(0.15)
		return true
	health = maxi(health - amount, 0)
	invuln = 1.2
	knock = from_dir.normalized() * 9.0
	velocity.y = 5.0
	main.on_player_hurt()
	if health <= 0:
		main.player_died()
	return false


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)


func respawn(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	health = max_health
	invuln = 1.5
	roll_timer = 0.0
	attack_timer = 0.0


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()


func _start_counter(e: Node3D) -> void:
	counter_foe = e
	countering = COUNTER_TIME
	invuln = maxf(invuln, COUNTER_TIME + 0.3)
	input_lock = COUNTER_TIME + 0.1
	attack_timer = 0.0
	counter_from = global_position
	var ef = e.get("face")
	if ef == null:
		ef = e.get("facing")
	var efv: Vector3 = ef if ef is Vector3 else (e.global_position - global_position)
	efv.y = 0.0
	if efv.length() < 0.01:
		efv = -facing
	efv = efv.normalized()
	var sz: float = float(e.get("size")) if e.get("size") != null else 1.0
	var behind: Vector3 = e.global_position - efv * (1.4 + sz * 0.8)
	behind.y = e.global_position.y
	var from_c: Vector3 = e.global_position + Vector3.UP
	var space := get_world_3d().direct_space_state
	var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(from_c, behind + Vector3.UP, 1))
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(behind + Vector3.UP, behind + Vector3.DOWN * 2.5, 1))
	if not blocked.is_empty() or ground.is_empty():
		behind = global_position
	else:
		behind.y = ground.position.y
	counter_to = behind
	var across := counter_to - counter_from
	across.y = 0.0
	counter_side = across.cross(Vector3.UP).normalized() * minf(across.length() * 0.45, 2.0) if across.length() > 0.1 else Vector3.ZERO
	if counter_side != Vector3.ZERO:
		var mid: Vector3 = (counter_from + counter_to) * 0.5 + Vector3.UP
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid + counter_side * 1.2, 1)).is_empty():
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid - counter_side * 1.2, 1)).is_empty():
				counter_side = -counter_side
			else:
				counter_side = Vector3.ZERO
	main.play_sfx("whirr")
	main.hud.flash(Color(1, 1, 1, 0.25), 0.15)


func _update_counter(delta: float) -> void:
	countering -= delta
	var f := clampf(1.0 - countering / COUNTER_TIME, 0.0, 1.0)
	var pos := counter_from.lerp(counter_to, f) + counter_side * sin(f * PI) + Vector3.UP * sin(f * PI) * 1.1
	velocity = Vector3.ZERO
	global_position = pos
	visual.rotation.y += delta * 28.0
	var e := counter_foe
	if is_instance_valid(e):
		var to_e: Vector3 = e.global_position - global_position
		to_e.y = 0.0
		if to_e.length() > 0.1:
			facing = to_e.normalized()
	if countering <= 0.0:
		global_position = counter_to
		combo = 3
		trail_time = 0.4
		trail.visible = true
		trail.scale = Vector3(1.6, 1, 1.6)
		if is_instance_valid(e) and not e.get("dead"):
			var d: Vector3 = e.global_position - global_position
			d.y = 0.0
			var dir: Vector3 = d.normalized() if d.length() > 0.01 else facing
			var dmg := 3 + sword_level
			if e.has_method("counter_hit"):
				e.counter_hit(dir, dmg)
			else:
				e.hit(dir, dmg)
			main.play_sfx("hit")
			main.shake_camera(0.3)
			main.spawn_burst(e.global_position + Vector3.UP * 1.0, Color(1.0, 0.95, 0.6), 24, 0.14)
		counter_foe = null
		_animate(delta, 0.0)
