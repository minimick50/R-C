extends Node3D
## A drifting storm cell out on open water. Inside it the swells rise, the wind
## blows hard, and lightning strikes the sea: a glowing patch on the water warns
## where it will land.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var radius := 45.0
var life := 140.0
var age := 0.0
var strength := 0.0
var vel := Vector3.ZERO
var dying := false
var strike_timer := 3.0
var ambient_timer := 2.0
var warn: Node3D
var warn_mat: StandardMaterial3D
var warn_t := -1.0
var warn_pos := Vector3.ZERO
var bolt: Node3D
var bolt_t := 0.0
var clouds: Array[MeshInstance3D] = []
var cloud_mat: StandardMaterial3D
var rain: CPUParticles3D


func _ready() -> void:
	add_to_group("squalls")
	vel = main.wind_dir * 2.5
	cloud_mat = Toon.soft(Color(0.2, 0.22, 0.26, 0.0))
	cloud_mat.disable_fog = true
	for k in 16:
		var a := randf() * TAU
		var d := sqrt(randf()) * radius * 0.85
		var q := QuadMesh.new()
		var s := randf_range(30.0, 46.0)
		q.size = Vector2(s, s * 0.55)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = cloud_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(cos(a) * d, randf_range(32.0, 42.0), sin(a) * d)
		add_child(mi)
		clouds.append(mi)
	rain = CPUParticles3D.new()
	rain.amount = 500
	rain.lifetime = 1.6
	rain.local_coords = false
	var rq := QuadMesh.new()
	rq.size = Vector2(0.06, 2.4)
	rq.material = Toon.soft(Color(0.78, 0.84, 0.9, 0.5))
	rain.mesh = rq
	rain.particle_flag_align_y = true
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(radius * 0.7, 1, radius * 0.7)
	rain.direction = Vector3(0.15, -1, 0)
	rain.spread = 3.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 24.0
	rain.initial_velocity_max = 28.0
	rain.position.y = 30.0
	rain.visibility_aabb = AABB(Vector3(-radius, -40, -radius), Vector3(radius * 2, 50, radius * 2))
	add_child(rain)
	warn = Node3D.new()
	warn.visible = false
	main.add_child(warn)
	warn_mat = Toon.unshaded(Color(0.6, 0.85, 1.0, 0.6), true)
	warn_mat.no_depth_test = true
	warn_mat.render_priority = 2
	var ring := MeshInstance3D.new()
	ring.mesh = Toon.torus(3.6, 4.4, 28, 4)
	ring.material_override = warn_mat
	ring.scale = Vector3(1, 0.12, 1)
	warn.add_child(ring)
	var col := MeshInstance3D.new()
	col.mesh = Toon.cyl(0.25, 0.25, 30.0, 8)
	col.material_override = warn_mat
	col.position.y = 15.0
	warn.add_child(col)
	var cross := MeshInstance3D.new()
	cross.mesh = Toon.cyl(2.2, 2.2, 0.08, 20)
	cross.material_override = warn_mat
	warn.add_child(cross)
	bolt = Node3D.new()
	bolt.visible = false
	main.add_child(bolt)
	var bm := Toon.unshaded(Color(0.9, 0.95, 1.0))
	var prev := Vector3(0, 44, 0)
	for k in 8:
		var nxt := Vector3(randf_range(-2.5, 2.5), 44.0 - (k + 1) * 5.5, randf_range(-2.5, 2.5))
		if k == 7:
			nxt = Vector3.ZERO
		var seg := MeshInstance3D.new()
		seg.mesh = Toon.box(Vector3(0.28, 0.28, 1.0))
		seg.material_override = bm
		bolt.add_child(seg)
		seg.position = (prev + nxt) * 0.5
		seg.look_at_from_position(seg.position, nxt, Vector3.RIGHT)
		seg.scale = Vector3(1, 1, prev.distance_to(nxt))
		prev = nxt
	# Storm-tossed flotsam bobbing inside the squall.
	for k in 4:
		var a2 := randf() * TAU
		var p := global_position + Vector3(cos(a2), 0, sin(a2)) * randf_range(8.0, radius * 0.6) + Vector3.UP * 0.5
		if k == 0:
			main.spawn_pickup("plank", 2, p, false, true)
		else:
			main.spawn_pickup("glass", 5, p, false, true)


func factor_at(p: Vector3) -> float:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return strength * (1.0 - smoothstep(radius * 0.4, radius, d))


func _process(delta: float) -> void:
	age += delta
	if main.state == "play":
		global_position += vel * delta
	for isl in main.islands:
		var d: Vector3 = global_position - isl.pos
		d.y = 0.0
		if d.length() < radius * 0.85 + isl.r and not dying:
			dying = true
			life = minf(life, age + 14.0)
	if age > life - 14.0:
		dying = true
	var target := 0.0 if dying else 1.0
	strength = move_toward(strength, target, delta / 14.0)
	cloud_mat.albedo_color.a = strength * 0.85
	rain.emitting = strength > 0.3
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam:
		for c in clouds:
			c.look_at(c.global_position + (c.global_position - cam.global_position), Vector3.UP)
	if age > life and warn_t < 0.0:
		warn.queue_free()
		bolt.queue_free()
		queue_free()
		return
	_update_lightning(delta)


func _update_lightning(delta: float) -> void:
	if bolt_t > 0.0:
		bolt_t -= delta
		bolt.visible = bolt_t > 0.0
	if warn_t >= 0.0:
		warn_t += delta
		warn.global_position = Vector3(warn_pos.x, main.wave_height(warn_pos.x, warn_pos.z) + 0.1, warn_pos.z)
		warn_mat.albedo_color.a = 0.25 + 0.45 * absf(sin(warn_t * (6.0 + warn_t * 10.0)))
		if warn_t > 1.5:
			warn_t = -1.0
			warn.visible = false
			_strike(warn_pos, true)
		return
	if strength < 0.6 or main.state != "play":
		return
	var b: Node3D = main.boat
	var inside: bool = main.player.in_boat and factor_at(b.global_position) > 0.25
	if inside:
		strike_timer -= delta
		if strike_timer <= 0.0:
			strike_timer = randf_range(6.0, 10.0)
			var lead: Vector3 = b.forward() * b.speed * 1.1
			warn_pos = b.global_position + lead + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			warn_pos.y = 0.0
			warn_t = 0.0
			warn.visible = true
	else:
		ambient_timer -= delta
		if ambient_timer <= 0.0:
			ambient_timer = randf_range(3.0, 7.0)
			var a := randf() * TAU
			_strike(global_position + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, radius * 0.8), false)


func _strike(p: Vector3, near: bool) -> void:
	var y: float = main.wave_height(p.x, p.z)
	bolt.global_position = Vector3(p.x, y, p.z)
	bolt.rotation.y = randf() * TAU
	bolt.visible = true
	bolt_t = 0.16
	var cam: Camera3D = get_viewport().get_camera_3d()
	var dist := 999.0 if cam == null else cam.global_position.distance_to(p)
	if dist < 160.0:
		main.play_sfx("thunder")
		main.hud.flash(Color(0.9, 0.95, 1.0, clampf(0.45 - dist / 400.0, 0.05, 0.45)), 0.18)
	if near:
		main.spawn_burst(Vector3(p.x, y + 0.5, p.z), Color(0.85, 0.92, 1.0), 26, 0.3)
		var b: Node3D = main.boat
		var d := b.global_position - p
		d.y = 0.0
		if d.length() < 4.6 and main.player.in_boat:
			main.player.invuln = 0.0
			main.sea_bite(-d.normalized() if d.length() > 0.1 else Vector3.FORWARD)
			main.hud.show_message("Lightning strike! Steer away from the glow on the water.", 2.5)


func _exit_tree() -> void:
	if is_instance_valid(warn):
		warn.queue_free()
	if is_instance_valid(bolt):
		bolt.queue_free()
