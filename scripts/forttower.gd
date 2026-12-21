extends StaticBody3D
## A Redsail cannon tower on a sea rock. Fires at the boat when it comes near.
## Two cannonballs bring it down.

const Toon = preload("res://scripts/toon.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")

var main: Node
var tower_id := ""
var size := 2.6
var hp := 2
var hurt := 0.0
var fire_timer := 2.0
var down := false
var top: Node3D
var visual: Node3D
var mats: Array = []
var hinted := false


func _ready() -> void:
	add_to_group("hittable")
	collision_layer = 1 | 2
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 2.6
	sh.height = 12.0
	cs.shape = sh
	cs.position.y = 2.0
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var stone := Color(0.6, 0.55, 0.5)
	# Chiselled rocks heaped round the foot.
	var rr := RandomNumberGenerator.new()
	rr.seed = int(absf(position.x) * 13.0 + absf(position.z) * 7.0)
	var rock_names := ["rock_a", "rock_b", "rock_c", "rock_d"]
	for k in 11:
		var ra := k * TAU / 11.0 + rr.randf_range(-0.15, 0.15)
		var rd := rr.randf_range(2.0, 2.7)
		var rs := rr.randf_range(1.0, 1.55)
		_part(visual, Toon.model(rock_names[k % 4]), Color(0.45, 0.44, 0.45).darkened(rr.randf_range(0.0, 0.18)), Vector3(cos(ra) * rd, rr.randf_range(-0.35, 0.1), sin(ra) * rd), Vector3(0, rr.randf() * 360.0, 0))
		visual.get_child(visual.get_child_count() - 1).scale = Vector3(rs, rs * 0.95, rs)
	_part(visual, Toon.model("ft_core"), Color(0.36, 0.33, 0.31))
	_part(visual, Toon.model("ft_stone"), stone)
	_part(visual, Toon.model("ft_parapet"), stone.darkened(0.08))
	_part(visual, Toon.model("ft_slits"), Color(0.08, 0.07, 0.09))
	top = Node3D.new()
	top.position = Vector3(0, 7.3, 0)
	visual.add_child(top)
	_part(top, Toon.cyl(0.32, 0.4, 2.0, 10), Color(0.15, 0.15, 0.18), Vector3(0, 0.2, -0.7), Vector3(-80, 0, 0))
	_part(top, Toon.box(Vector3(1.0, 0.5, 1.2)), Color(0.4, 0.25, 0.15), Vector3(0, -0.1, 0))
	# A red pennant so it reads as part of the fort.
	_part(visual, Toon.cyl(0.06, 0.06, 3.0, 6), Color(0.35, 0.22, 0.12), Vector3(1.4, 8.6, 1.4))
	Toon.flag(visual, Vector2(1.7, 1.0), Color(0.82, 0.16, 0.14), Vector3(1.4, 9.55, 1.44), -90.0, Color(0.95, 0.88, 0.7), 1, Color(0.12, 0.1, 0.12), 0.0, 0.3)


func _part(parent: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color, true, 0.04)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	mats.append(m)


func _process(delta: float) -> void:
	if down:
		return
	hurt = maxf(hurt - delta, 0.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	visual.position.x = sin(hurt * 80.0) * hurt * 0.4
	var tgt: Node3D = main.boat if main.player.in_boat else main.player
	var to: Vector3 = tgt.global_position - global_position
	to.y = 0.0
	if to.length() > 0.1:
		top.rotation.y = lerp_angle(top.rotation.y, atan2(-to.x, -to.z), clampf(delta * 3.0, 0.0, 1.0))
	if main.state != "play" or main.in_cave or to.length() > 48.0 or main.player.health <= 0:
		fire_timer = maxf(fire_timer, 1.2)
		return
	if not hinted and not main.get_meta("tower_hint", false):
		hinted = true
		main.set_meta("tower_hint", true)
		main.hud.show_message("Redsail Fort's cannon towers are firing!\nKeep moving and blast them with your cannon.", 3.5)
	fire_timer -= delta
	if fire_timer <= 0.0:
		fire_timer = randf_range(2.6, 3.6)
		_fire(tgt)


func _fire(tgt: Node3D) -> void:
	var b := TidebombScript.new()
	b.main = main
	b.color = Color(0.2, 0.2, 0.24)
	main.add_child(b)
	var from: Vector3 = top.global_position + Vector3.UP * 0.4
	b.global_position = from
	var lead: Vector3 = tgt.global_position
	if tgt == main.boat:
		lead += main.boat.velocity * randf_range(0.8, 1.5)
	var d := lead - from
	var flat := Vector3(d.x, 0, d.z)
	var flight := clampf(flat.length() / 20.0, 0.9, 2.4)
	b.velocity = flat / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("boom")
	main.spawn_burst(from, Color(0.85, 0.85, 0.85), 12, 0.25)


func hit(_dir: Vector3, dmg: int) -> void:
	if down or hurt > 0.2:
		return
	if dmg < 3:
		main.play_sfx("clang")
		return
	hp -= 1
	hurt = 0.5
	main.play_sfx("hit")
	main.shake_camera(0.25)
	main.spawn_burst(global_position + Vector3.UP * 5.0, Color(0.75, 0.7, 0.65), 24, 0.3)
	if hp <= 0:
		_crumble()


func _crumble() -> void:
	down = true
	remove_from_group("hittable")
	collision_layer = 0
	main.play_sfx("boom")
	main.shake_camera(0.5)
	main.spawn_burst(global_position + Vector3.UP * 4.0, Color(0.7, 0.66, 0.62), 50, 0.45)
	var tw := create_tween()
	tw.tween_property(visual, "position:y", -9.0, 1.8).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(visual, "rotation:z", 0.35, 1.8)
	tw.tween_callback(queue_free)
	main.on_tower_down(tower_id)
