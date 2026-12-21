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
	var rock := Color(0.72, 0.66, 0.6)
	Toon.add(model, Toon.sphere(1.0, 9, 5), rock, Vector3(0, 0.7, 0), Vector3(8, 25, 0), Vector3(1.6, 1.25, 1.5))
	Toon.add(model, Toon.sphere(0.7, 7, 4), rock.darkened(0.08), Vector3(0.9, 0.35, 0.5), Vector3(0, 60, 10), Vector3(1.0, 0.8, 1.0))
	# Dark zig-zag cracks across the face, all the way round.
	var dark := Color(0.12, 0.1, 0.14)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		var holder := Node3D.new()
		holder.rotation.y = a
		model.add_child(holder)
		Toon.add(holder, Toon.box(Vector3(0.16, 0.8, 0.12)), dark, Vector3(0, 1.0, -1.52), Vector3(0, 0, 25), Vector3.ONE, false)
		Toon.add(holder, Toon.box(Vector3(0.15, 0.6, 0.12)), dark, Vector3(0.15, 0.45, -1.55), Vector3(0, 0, -30), Vector3.ONE, false)
		Toon.add(holder, Toon.box(Vector3(0.5, 0.13, 0.12)), dark, Vector3(-0.25, 0.75, -1.5), Vector3(0, 0, 10), Vector3.ONE, false)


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
