extends Node3D
## The Phantom Ship: rises from the sea at night and hunts the boat.
## Fires ghostly cannonballs; sink it with the boat's cannon.

const Toon = preload("res://scripts/toon.gd")
const ShipStatusScript = preload("res://scripts/ship_status.gd")
const GhostballScript = preload("res://scripts/ghostball.gd")

const MAX_HP := 12

var main: Node
var status: Node3D
var size := 3.6
var health := MAX_HP
var dead := false
var heading := 0.0
var rise := 0.0
var leaving := false
var fire_timer := 3.0
var hurt := 0.0
var engaged := false
var visual: Node3D
var mats: Array = []
var light: OmniLight3D
var sail_nodes: Array = []


func _ready() -> void:
	add_to_group("hittable")
	visual = Node3D.new()
	add_child(visual)
	var hull_c := Color(0.2, 0.28, 0.3)
	var glow := Color(0.3, 1.0, 0.65, 0.55)
	for mi in Toon.ship_parts(visual, 3.0, 1.5, 8.9, Vector3(0, 0.25, -0.7), hull_c, hull_c.darkened(0.3), hull_c.lightened(0.15)):
		mi.material_override.set_shader_parameter("emission_color", glow)
		mats.append(mi.material_override)
	_part(Toon.box(Vector3(2.6, 1.0, 1.8)), hull_c.lightened(0.1), Vector3(0, 1.5, 2.8), Vector3.ZERO, glow)
	_part(Toon.cyl(0.14, 0.18, 8.0, 8), Color(0.3, 0.3, 0.28), Vector3(0, 4.6, -0.5), Vector3.ZERO, glow)
	var sail_c := Color(0.75, 0.95, 0.85)
	var sail_glow := Color(0.4, 1.0, 0.7, 0.6)
	for k in 2:
		var holder := Node3D.new()
		holder.position = Vector3(0, 3.2 + k * 2.6, -0.5)
		visual.add_child(holder)
		var m := MeshInstance3D.new()
		m.mesh = Toon.sail_mesh()
		m.scale = Vector3(3.7 - k * 0.8, 2.2, 1.8)
		var sm: ShaderMaterial = Toon.mat_cloth(sail_c, Color(0, 0, 0, 0), sail_glow, 5.0, -1)
		m.material_override = sm
		holder.add_child(m)
		mats.append(sm)
		# Tatters along the bottom edge.
		for j in 3:
			var tt := MeshInstance3D.new()
			tt.mesh = Toon.box(Vector3(0.5, 0.5, 0.05))
			tt.material_override = sm
			tt.position = Vector3(-1.0 + j * 1.0, -1.2, -0.08)
			tt.rotation_degrees = Vector3(0, 0, 45)
			holder.add_child(tt)
		sail_nodes.append(holder)
	for side in [-1.0, 1.0]:
		for z in [-2.0, 0.6]:
			_part(Toon.cyl(0.22, 0.22, 0.9, 8), Color(0.15, 0.15, 0.18), Vector3(1.45 * side, 0.6, z), Vector3(0, 0, 90), Color(0, 0, 0, 0))
	for p in [Vector3(1.2, 2.3, 3.6), Vector3(-1.2, 2.3, 3.6), Vector3(0, 1.3, -5.0)]:
		_part(Toon.sphere(0.25, 10, 5), Color(0.5, 1.0, 0.7), p, Vector3.ZERO, Color(0.4, 1.0, 0.7, 1.0))
	light = OmniLight3D.new()
	light.light_color = Color(0.4, 1.0, 0.7)
	light.light_energy = 1.6
	light.omni_range = 22.0
	light.position = Vector3(0, 4.0, 0)
	visual.add_child(light)
	visual.position.y = -8.0
	visual.scale = Vector3.ONE * 1.35

	status = ShipStatusScript.new()
	status.ship = self
	status.sail = sail_nodes[0] if sail_nodes.size() > 0 else null
	add_child(status)


func _part(mesh: Mesh, color: Color, pos: Vector3, rot: Vector3, glow: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color, true, 0.04, glow)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	visual.add_child(mi)
	mats.append(m)


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt = maxf(hurt - delta, 0.0)
	var t := Time.get_ticks_msec() * 0.001
	# Rise out of the sea at nightfall, sink away at dawn.
	if main.night < 0.3:
		leaving = true
	rise = move_toward(rise, 0.0 if leaving else 1.0, delta * 0.25)
	visual.position.y = lerpf(-8.0, 0.0, rise)
	if leaving and rise <= 0.0:
		_set_engaged(false)
		queue_free()
		return
	var tgt: Node3D = main.boat if main.player.in_boat else main.player
	var to_t: Vector3 = tgt.global_position - global_position
	to_t.y = 0.0
	var dist := to_t.length()
	_set_engaged(rise > 0.8 and dist < 70.0 and main.state == "play" and main.player.health > 0)
	var dir: Vector3
	if engaged:
		# Circle the boat at cannon range, broadside on.
		var radial := to_t / maxf(dist, 0.01)
		var tangent := Vector3(-radial.z, 0, radial.x)
		dir = (tangent + radial * clampf((dist - 22.0) / 10.0, -1.0, 1.0)).normalized()
		fire_timer -= delta
		if fire_timer <= 0.0:
			fire_timer = randf_range(2.2, 3.2) if health > MAX_HP / 2 else randf_range(1.4, 2.2)
			_fire(tgt)
	else:
		dir = Vector3(sin(t * 0.05), 0, cos(t * 0.05))
	heading = lerp_angle(heading, atan2(-dir.x, -dir.z), clampf(delta * 1.2, 0.0, 1.0))
	rotation.y = heading
	var fwd := Vector3(-sin(heading), 0, -cos(heading))
	global_position += fwd * (9.0 if engaged else 5.0) * status.speed_mult() * delta
	global_position.y = main.wave_height(global_position.x, global_position.z) - 0.4
	visual.rotation.z = sin(t * 0.9) * 0.06
	visual.rotation.x = sin(t * 0.7) * 0.04
	for i in sail_nodes.size():
		sail_nodes[i].rotation.y = sin(t * 1.3 + i) * 0.15
	var flash := clampf(hurt * 3.0, 0.0, 1.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, flash))
	light.light_energy = 0.9 + sin(t * 3.0) * 0.25
	if engaged:
		main.hud.set_boss("The Phantom Ship", float(health) / MAX_HP)


func _set_engaged(on: bool) -> void:
	if engaged == on:
		return
	engaged = on
	if on:
		main.hud.show_message("The Phantom Ship!\nFire your cannon (click) to sink it!", 3.5)
	else:
		main.hud.set_boss("", 0.0)


func _fire(tgt: Node3D) -> void:
	var b := GhostballScript.new()
	b.main = main
	main.add_child(b)
	var from := global_position + Vector3.UP * 1.5
	b.global_position = from
	var lead: Vector3 = tgt.global_position
	if tgt == main.boat:
		lead += main.boat.velocity * 1.2
	var d := lead - from
	d.y = 0.0
	var flight := clampf(d.length() / 18.0, 0.8, 2.2)
	b.velocity = d / flight + Vector3.UP * (11.0 * flight * 0.5 - 1.5 / flight)
	main.play_sfx("boom")
	main.spawn_burst(from, Color(0.5, 1.0, 0.7), 12, 0.2)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2 or rise < 0.8:
		return
	health -= dmg
	hurt = 0.4
	main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.6, 1.0, 0.8), 20, 0.25)
	main.shake_camera(0.2)
	if health <= 0:
		_sink()


func _sink() -> void:
	dead = true
	remove_from_group("hittable")
	main.hud.set_boss("", 0.0)
	main.on_phantom_sunk(global_position)
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", 0.5, 2.5)
	tw.parallel().tween_property(visual, "position:y", -10.0, 3.0).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(light, "light_energy", 0.0, 3.0)
	tw.tween_callback(queue_free)
