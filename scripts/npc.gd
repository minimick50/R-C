extends StaticBody3D
## A friendly islander you can talk to. Turns to face the player.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var style := "captain"   # "captain", "shopkeeper", "wren" or "brawler"
var head_y := 1.55
var visual: Node3D
var head: Node3D
var t := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var skin := Color(0.98, 0.78, 0.62)
	if style == "captain":
		var coat := Color(0.2, 0.3, 0.6)
		Toon.add(visual, Toon.box(Vector3(0.25, 0.4, 0.3)), Color(0.25, 0.18, 0.12), Vector3(-0.17, 0.2, 0))
		Toon.add(visual, Toon.box(Vector3(0.25, 0.4, 0.3)), Color(0.25, 0.18, 0.12), Vector3(0.17, 0.2, 0))
		Toon.add(visual, Toon.cyl(0.36, 0.48, 1.0), coat, Vector3(0, 0.85, 0))
		for i in 3:
			Toon.add(visual, Toon.sphere(0.045, 6, 3), Color(0.95, 0.8, 0.3), Vector3(0, 0.6 + i * 0.22, -0.42), Vector3.ZERO, Vector3.ONE, false)
		for side in [-1.0, 1.0]:
			Toon.add(visual, Toon.capsule(0.11, 0.6), coat, Vector3(0.45 * side, 0.95, 0), Vector3(0, 0, 12 * side))
		head_y = 1.62
		head = Node3D.new()
		head.position.y = 1.62
		visual.add_child(head)
		Toon.add(head, Toon.sphere(0.4, 20, 10), skin)
		Toon.add(head, Toon.sphere(0.34, 16, 8), Color(0.96, 0.96, 0.98), Vector3(0, -0.22, -0.18), Vector3.ZERO, Vector3(1.1, 0.9, 0.8))
		Toon.add(head, Toon.sphere(0.12, 10, 5), Color(1.0, 0.65, 0.55), Vector3(0, -0.02, -0.4))
		Toon.add(head, Toon.cyl(0.44, 0.44, 0.08, 20), Color(0.12, 0.12, 0.2), Vector3(0, 0.25, 0))
		Toon.add(head, Toon.cyl(0.3, 0.33, 0.3, 20), Color(0.12, 0.12, 0.2), Vector3(0, 0.42, 0))
		Toon.add(head, Toon.sphere(0.06, 8, 4), Color(0.95, 0.8, 0.3), Vector3(0, 0.42, -0.32), Vector3.ZERO, Vector3.ONE, false)
		for side in [-1.0, 1.0]:
			Toon.add(head, Toon.box(Vector3(0.16, 0.04, 0.02)), Color(0.08, 0.06, 0.1), Vector3(0.14 * side, 0.08, -0.38), Vector3.ZERO, Vector3.ONE, false)
			Toon.add(head, Toon.sphere(0.07, 8, 4), Color(0.96, 0.96, 0.98), Vector3(0.15 * side, 0.18, -0.34), Vector3.ZERO, Vector3(1.2, 0.5, 0.5), false)
	elif style == "wren":
		var cloak := Color(0.3, 0.55, 0.38)
		Toon.add(visual, Toon.cyl(0.22, 0.55, 1.15, 16), cloak, Vector3(0, 0.6, 0))
		Toon.add(visual, Toon.cyl(0.3, 0.32, 0.12, 16), Color(0.55, 0.35, 0.2), Vector3(0, 0.75, 0))
		for side in [-1.0, 1.0]:
			Toon.add(visual, Toon.capsule(0.1, 0.5), cloak, Vector3(0.35 * side, 0.85, -0.1), Vector3(-30, 0, 20 * side))
		# Walking stick.
		Toon.add(visual, Toon.cyl(0.04, 0.05, 1.6, 6), Color(0.5, 0.34, 0.2), Vector3(0.55, 0.8, -0.15), Vector3(0, 0, -6))
		# Little bird friend on the shoulder.
		Toon.add(visual, Toon.sphere(0.12, 10, 5), Color(0.95, 0.75, 0.3), Vector3(-0.32, 1.25, 0), Vector3.ZERO, Vector3(1, 0.9, 1.3))
		var bk := PrismMesh.new()
		bk.size = Vector3(0.06, 0.1, 0.06)
		Toon.add(visual, bk, Color(1.0, 0.55, 0.2), Vector3(-0.32, 1.27, -0.15), Vector3(-90, 0, 0), Vector3.ONE, false)
		head_y = 1.42
		head = Node3D.new()
		head.position.y = head_y
		visual.add_child(head)
		Toon.add(head, Toon.sphere(0.34, 20, 10), skin)
		Toon.add(head, Toon.sphere(0.36, 16, 8), Color(0.92, 0.92, 0.95), Vector3(0, 0.12, 0.08), Vector3.ZERO, Vector3(1, 0.85, 1))
		Toon.add(head, Toon.sphere(0.16, 12, 6), Color(0.92, 0.92, 0.95), Vector3(0, 0.38, 0.18))
		Toon.add(head, Toon.sphere(0.1, 8, 4), Color(1.0, 0.68, 0.58), Vector3(0, -0.03, -0.33))
		for side in [-1.0, 1.0]:
			Toon.add(head, Toon.sphere(0.05, 8, 4), Color(0.08, 0.06, 0.1), Vector3(0.12 * side, 0.04, -0.3), Vector3.ZERO, Vector3(1, 1.2, 0.5), false)
			Toon.add(head, Toon.cyl(0.075, 0.075, 0.03, 12), Color(0.3, 0.25, 0.2), Vector3(0.12 * side, 0.04, -0.33), Vector3(90, 0, 0), Vector3.ONE, false)
	elif style == "scholar":
		var robe := Color(0.45, 0.3, 0.6)
		Toon.add(visual, Toon.cyl(0.25, 0.5, 1.2, 16), robe, Vector3(0, 0.6, 0))
		Toon.add(visual, Toon.cyl(0.28, 0.3, 0.1, 16), Color(0.95, 0.8, 0.3), Vector3(0, 0.95, 0))
		for side in [-1.0, 1.0]:
			Toon.add(visual, Toon.capsule(0.1, 0.5), robe, Vector3(0.3 * side, 0.95, -0.15), Vector3(-50, 0, 15 * side))
		# Open book held in front.
		Toon.add(visual, Toon.box(Vector3(0.5, 0.05, 0.35)), Color(0.98, 0.95, 0.85), Vector3(0, 0.95, -0.42), Vector3(-25, 0, 0))
		Toon.add(visual, Toon.box(Vector3(0.54, 0.04, 0.38)), Color(0.55, 0.2, 0.2), Vector3(0, 0.92, -0.42), Vector3(-25, 0, 0))
		head_y = 1.5
		head = Node3D.new()
		head.position.y = head_y
		visual.add_child(head)
		Toon.add(head, Toon.sphere(0.34, 20, 10), skin)
		Toon.add(head, Toon.sphere(0.36, 16, 8), Color(0.75, 0.75, 0.78), Vector3(0, 0.1, 0.08), Vector3.ZERO, Vector3(1, 0.7, 1))
		Toon.add(head, Toon.sphere(0.14, 10, 5), Color(0.75, 0.75, 0.78), Vector3(0, -0.24, -0.22), Vector3.ZERO, Vector3(1.2, 1.4, 0.8))
		Toon.add(head, Toon.cyl(0.38, 0.42, 0.06, 18), robe.darkened(0.2), Vector3(0, 0.3, 0))
		Toon.add(head, Toon.cyl(0.0, 0.3, 0.5, 18), robe.darkened(0.2), Vector3(0, 0.58, 0))
		for side in [-1.0, 1.0]:
			Toon.add(head, Toon.sphere(0.045, 8, 4), Color(0.08, 0.06, 0.1), Vector3(0.12 * side, 0.03, -0.3), Vector3.ZERO, Vector3.ONE, false)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.07
			ring.outer_radius = 0.095
			Toon.add(head, ring, Color(0.85, 0.7, 0.25), Vector3(0.12 * side, 0.03, -0.32), Vector3(90, 0, 0), Vector3.ONE, false)
	elif style == "merchant":
		var cloak := Color(0.16, 0.18, 0.38)
		Toon.add(visual, Toon.cyl(0.22, 0.55, 1.25, 16), cloak, Vector3(0, 0.62, 0))
		for k in 6:
			var a := k * TAU / 6.0 + 0.4
			var st := Toon.add(visual, Toon.sphere(0.04, 6, 3), Color(1.0, 0.92, 0.6), Vector3(cos(a) * 0.42, 0.35 + (k % 3) * 0.25, sin(a) * 0.42), Vector3.ZERO, Vector3.ONE, false)
			st.material_override = Toon.unshaded(Color(1.0, 0.92, 0.6))
		for side in [-1.0, 1.0]:
			Toon.add(visual, Toon.capsule(0.1, 0.5), cloak, Vector3(0.3 * side, 0.95, -0.1), Vector3(-30, 0, 15 * side))
		var lantern := Node3D.new()
		lantern.position = Vector3(0.42, 0.75, -0.35)
		visual.add_child(lantern)
		Toon.add(lantern, Toon.box(Vector3(0.2, 0.26, 0.2)), Color(0.3, 0.25, 0.2), Vector3.ZERO)
		var glow := Toon.add(lantern, Toon.sphere(0.09, 8, 4), Color(1.0, 0.8, 0.4), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		glow.material_override = Toon.unshaded(Color(1.0, 0.85, 0.45))
		var ll := OmniLight3D.new()
		ll.light_color = Color(1.0, 0.8, 0.5)
		ll.omni_range = 5.0
		ll.light_energy = 1.2
		lantern.add_child(ll)
		head_y = 1.5
		head = Node3D.new()
		head.position.y = head_y
		visual.add_child(head)
		Toon.add(head, Toon.sphere(0.32, 20, 10), Color(0.9, 0.75, 0.68))
		Toon.add(head, Toon.sphere(0.4, 16, 8), cloak.lightened(0.05), Vector3(0, 0.08, 0.1), Vector3.ZERO, Vector3(1.05, 1.05, 1.1))
		Toon.add(head, Toon.cyl(0.0, 0.25, 0.4, 12), cloak.lightened(0.05), Vector3(0, 0.5, 0.15), Vector3(-25, 0, 0))
		for side in [-1.0, 1.0]:
			var eye := Toon.add(head, Toon.sphere(0.05, 8, 4), Color(0.95, 0.85, 0.4), Vector3(0.11 * side, 0.02, -0.29), Vector3.ZERO, Vector3.ONE, false)
			eye.material_override = Toon.unshaded(Color(0.95, 0.85, 0.4))
	elif style == "brawler":
		var vest := Color(0.85, 0.25, 0.2)
		var tan := Color(0.88, 0.62, 0.45)
		for side in [-1.0, 1.0]:
			Toon.add(visual, Toon.box(Vector3(0.3, 0.55, 0.35)), Color(0.25, 0.25, 0.35), Vector3(0.22 * side, 0.28, 0))
		Toon.add(visual, Toon.sphere(0.62, 20, 10), tan, Vector3(0, 1.0, 0), Vector3.ZERO, Vector3(1.15, 0.85, 0.9))
		Toon.add(visual, Toon.cyl(0.55, 0.6, 0.5, 18), vest, Vector3(0, 0.85, 0))
		Toon.add(visual, Toon.cyl(0.62, 0.62, 0.12, 18), Color(0.95, 0.8, 0.3), Vector3(0, 0.62, 0))
		for side in [-1.0, 1.0]:
			var arm := Node3D.new()
			arm.position = Vector3(0.75 * side, 1.15, 0)
			arm.rotation_degrees = Vector3(0, 0, 145 * side)
			visual.add_child(arm)
			Toon.add(arm, Toon.capsule(0.17, 0.7), tan, Vector3(0, -0.3, 0))
			Toon.add(arm, Toon.sphere(0.2, 10, 5), tan, Vector3(0, -0.68, 0))
			Toon.add(arm, Toon.cyl(0.19, 0.19, 0.12, 12), vest, Vector3(0, -0.5, 0))
		head_y = 1.75
		head = Node3D.new()
		head.position.y = head_y
		visual.add_child(head)
		Toon.add(head, Toon.sphere(0.36, 20, 10), tan)
		Toon.add(head, Toon.cyl(0.37, 0.37, 0.12, 18), vest, Vector3(0, 0.14, 0))
		Toon.add(head, Toon.box(Vector3(0.1, 0.25, 0.04)), vest, Vector3(0.12, 0.02, 0.38), Vector3(0, 0, 20))
		Toon.add(head, Toon.box(Vector3(0.42, 0.12, 0.1)), Color(0.3, 0.18, 0.1), Vector3(0, -0.16, -0.3), Vector3.ZERO, Vector3.ONE, false)
		for side in [-1.0, 1.0]:
			Toon.add(head, Toon.sphere(0.05, 8, 4), Color(0.08, 0.06, 0.1), Vector3(0.12 * side, 0.02, -0.32), Vector3.ZERO, Vector3(1, 1.2, 0.5), false)
			Toon.add(head, Toon.box(Vector3(0.14, 0.04, 0.02)), Color(0.3, 0.18, 0.1), Vector3(0.13 * side, 0.1, -0.33), Vector3(0, 0, -15 * side), Vector3.ONE, false)
	else:
		var tunic := Color(0.68, 0.52, 0.26) if style != "skipper" else Color(0.22, 0.45, 0.5)
		if style == "wright":
			tunic = Color(0.3, 0.38, 0.34)
		var leather := Color(0.32, 0.22, 0.15)
		for side in [-1.0, 1.0]:
			Toon.add(visual, Toon.box(Vector3(0.22, 0.5, 0.28)), leather.darkened(0.2), Vector3(0.15 * side, 0.25, 0))
		Toon.add(visual, Toon.cyl(0.3, 0.4, 1.0, 12), tunic, Vector3(0, 0.95, 0))
		Toon.add(visual, Toon.box(Vector3(0.52, 0.85, 0.06)), leather, Vector3(0, 0.82, -0.36), Vector3(-6, 0, 0))
		Toon.add(visual, Toon.cyl(0.33, 0.36, 0.1, 12), leather.darkened(0.2), Vector3(0, 1.08, 0))
		Toon.add(visual, Toon.box(Vector3(0.12, 0.16, 0.06)), Color(0.75, 0.6, 0.3), Vector3(-0.22, 0.95, -0.34))
		for side in [-1.0, 1.0]:
			Toon.add(visual, Toon.capsule(0.1, 0.62), tunic.darkened(0.1), Vector3(0.4 * side, 1.12, 0), Vector3(0, 0, 14 * side))
			Toon.add(visual, Toon.sphere(0.08, 8, 4), skin, Vector3(0.46 * side, 0.8, 0), Vector3.ZERO, Vector3.ONE, false)
		Toon.add(visual, Toon.cyl(0.1, 0.12, 0.14, 8), skin, Vector3(0, 1.5, 0))
		head_y = 1.74
		head = Node3D.new()
		head.position.y = head_y
		visual.add_child(head)
		Toon.add(head, Toon.sphere(0.24, 16, 8), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.08, 1.0))
		var hair := Color(0.55, 0.22, 0.1) if style != "skipper" else Color(0.25, 0.15, 0.1)
		if style == "wright":
			hair = Color(0.2, 0.15, 0.12)
		Toon.add(head, Toon.sphere(0.25, 14, 7), hair, Vector3(0, 0.06, 0.05), Vector3.ZERO, Vector3(1.02, 0.95, 1.0))
		if style == "skipper":
			Toon.add(head, Toon.cyl(0.36, 0.36, 0.06, 3), Color(0.15, 0.15, 0.2), Vector3(0, 0.2, 0), Vector3(0, 60, 0))
			Toon.add(head, Toon.cyl(0.18, 0.23, 0.2, 12), Color(0.15, 0.15, 0.2), Vector3(0, 0.3, 0))
		else:
			# Headscarf and a long braid.
			Toon.add(head, Toon.sphere(0.26, 14, 7), Color(0.55, 0.2, 0.18), Vector3(0, 0.1, 0.02), Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
			for k in 4:
				Toon.add(head, Toon.sphere(0.07, 8, 4), hair, Vector3(0, -0.1 - k * 0.12, 0.24 + k * 0.02))
		for side in [-1.0, 1.0]:
			Toon.add(head, Toon.sphere(0.035, 8, 4), Color(0.08, 0.06, 0.1), Vector3(0.09 * side, 0.0, -0.22), Vector3.ZERO, Vector3(1, 1.2, 0.5), false)
			Toon.add(head, Toon.box(Vector3(0.09, 0.02, 0.02)), hair.darkened(0.3), Vector3(0.09 * side, 0.07, -0.22), Vector3(0, 0, -8 * side), Vector3.ONE, false)
		Toon.add(head, Toon.sphere(0.04, 6, 3), skin.darkened(0.1), Vector3(0, -0.04, -0.25), Vector3.ZERO, Vector3(1, 1, 1.2), false)
		Toon.add(head, Toon.box(Vector3(0.1, 0.02, 0.02)), Color(0.45, 0.2, 0.18), Vector3(0, -0.12, -0.22), Vector3.ZERO, Vector3.ONE, false)
	if style in ["captain", "wren", "scholar", "merchant", "brawler"]:
		head.scale = Vector3.ONE * 0.8
		head.position.y -= 0.05
		head_y -= 0.05


func _process(delta: float) -> void:
	t += delta
	var p: Node3D = main.player
	var d := p.global_position - global_position
	d.y = 0.0
	if d.length() < 8.0:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-d.x, -d.z), clampf(5.0 * delta, 0.0, 1.0))
	head.position.y += (sin(t * 2.0) * 0.02 - (head.position.y - head_y)) * 0.5
