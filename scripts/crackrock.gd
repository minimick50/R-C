extends StaticBody3D
## A cracked boulder. Swords bounce off. A bomb blast shatters it and
## reveals whatever is hidden underneath.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var rock_id := ""
var radius := 1.5
var broken := false
var on_blast := Callable()
var model: Node3D


func _ready() -> void:
	add_to_group("bombable")
	add_to_group("hittable")
	set_meta("hit_offset", 0.8)
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	cs.position.y = 0.6
	add_child(cs)
	model = Node3D.new()
	model.scale = Vector3.ONE * radius / 1.5
	add_child(model)
	var rock := Color(0.6, 0.57, 0.55)
	var main_rock := Toon.add(model, Toon.model("rock_b"), rock, Vector3(0, 0.75, 0), Vector3(0, 25, 0), Vector3(1.7, 1.55, 1.65))
	Toon.add(model, Toon.model("rock_d"), rock.darkened(0.1), Vector3(1.0, 0.35, 0.6), Vector3(0, 60, 0), Vector3(0.9, 0.9, 0.9))
	# Jagged cracks that hug the stone, glowing faintly so they read from afar.
	var tris := main_rock.mesh.get_faces()
	var xf := main_rock.transform
	var crack_mat := Toon.unshaded(Color(0.1, 0.08, 0.12))
	for k in 3:
		var yaw := k * TAU / 3.0 + 0.5
		var pts: Array[Vector3] = []
		for j in 6:
			var el := deg_to_rad(55.0 - j * 17.0)
			var az := yaw + (0.13 if j % 2 == 0 else -0.13) + j * 0.04
			var dir := Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))
			var hit := _surface(tris, xf, xf.origin, dir)
			if hit != Vector3.INF:
				pts.append(hit + dir * 0.03)
		for j in pts.size() - 1:
			var a: Vector3 = pts[j]
			var b: Vector3 = pts[j + 1]
			var seg := MeshInstance3D.new()
			seg.mesh = Toon.box(Vector3(0.09 - j * 0.01, 0.09 - j * 0.01, a.distance_to(b) + 0.06))
			seg.material_override = crack_mat
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			model.add_child(seg)
			seg.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT), (a + b) * 0.5)


static func _surface(tris: PackedVector3Array, xf: Transform3D, from: Vector3, dir: Vector3) -> Vector3:
	# Where a ray from inside the rock leaves its surface.
	var start := from + dir * 6.0
	var best := Vector3.INF
	var best_d := INF
	for i in range(0, tris.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(start, -dir, xf * tris[i], xf * tris[i + 1], xf * tris[i + 2])
		if hit != null:
			var d: float = start.distance_to(hit)
			if d < best_d:
				best_d = d
				best = hit
	return best


var size: float:
	get:
		return radius


func hit(_dir: Vector3, dmg: int) -> void:
	if broken:
		return
	if dmg >= 3:
		blast()
		return
	main.play_sfx("tick")
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(0.8, 0.78, 0.75), 6, 0.1)
	main.hud.show_message("Cracked rock. Something explosive could break it..." if not main.has_bombs \
		else "Cracked rock! Throw a bomb at it (G).", 2.5)


func blast() -> void:
	if broken:
		return
	broken = true
	remove_from_group("bombable")
	remove_from_group("hittable")
	main.spawn_burst(global_position + Vector3.UP, Color(0.62, 0.6, 0.64), 40, 0.4)
	main.play_sfx("boom")
	for i in 6:
		var chunk := Toon.add(main, Toon.sphere(0.35, 6, 3), Color(0.6, 0.58, 0.62), global_position + Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)))
		var tw := chunk.create_tween()
		var to := chunk.position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		tw.tween_property(chunk, "position:x", to.x, 0.6)
		tw.parallel().tween_property(chunk, "position:z", to.z, 0.6)
		tw.parallel().tween_property(chunk, "position:y", to.y - 1.2, 0.6).set_ease(Tween.EASE_IN)
		tw.tween_property(chunk, "scale", Vector3.ZERO, 0.3)
		tw.tween_callback(chunk.queue_free)
	if on_blast.is_valid():
		on_blast.call()
	else:
		main.on_rock_blasted(self)
	queue_free()
