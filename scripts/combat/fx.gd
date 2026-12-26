class_name FX
extends RefCounted
## Short-lived visual effects: flashes, sparks, explosions, rings, beams, muzzle blasts, dust and scorch marks.

const DIR := "res://assets/fx/"
static var _sprites := {}
static var _puff: StandardMaterial3D = null
static var _dust: StandardMaterial3D
static var _drops: StandardMaterial3D
static var _scorches: Array = []

static func _root() -> Node:
	return Engine.get_main_loop().current_scene

static func _camera_gap(pos: Vector3, reach: float) -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 99.0
	var cam: Camera3D = tree.root.get_viewport().get_camera_3d()
	if cam == null:
		return 99.0
	return cam.global_position.distance_to(pos) - reach

## A glowing sprite material. Added to what is behind it, so it reads as light.
static func sprite(tex: String, color: Color, power := 1.6, facing := true) -> StandardMaterial3D:
	var key := "%s|%s|%.1f|%s" % [tex, color.to_html(), power, facing]
	if _sprites.has(key):
		return _sprites[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR + tex + ".png")
	m.albedo_color = Color(color.r * power, color.g * power, color.b * power, color.a)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.proximity_fade_enabled = facing
	m.proximity_fade_distance = 0.6
	if facing:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	_sprites[key] = m
	return m

static func _quad(parent: Node, size: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	return Build.mesh(parent, q, mat, pos, Vector3.ZERO, false)

static func flash(pos: Vector3, color: Color, radius := 0.4, time := 0.12) -> void:
	var root := _root()
	if root == null:
		return
	var gap := _camera_gap(pos, radius * 1.8)
	var c := color
	c.a = 1.0 if gap > 2.5 else clampf(gap / 2.5, 0.12, 1.0)
	var s := _quad(root, radius * 5.0, sprite("flash" if radius < 1.0 else "glow", c, 1.7), pos)
	s.scale = Vector3.ONE * 0.55
	var core := _quad(s, radius * 1.8, sprite("glow", Color(1, 1, 1, c.a), 1.4), Vector3.ZERO)
	var t := s.create_tween()
	t.tween_property(s, "scale", Vector3.ONE, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(s, "transparency", 1.0, time).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(core, "transparency", 1.0, time * 0.6)
	t.tween_callback(s.queue_free)

## The blast at the end of a gun: a spear of flame, a star and a flicker of light, gone in a blink.
static func muzzle(at: Node3D, color: Color, size := 0.3, time := 0.055) -> void:
	if at == null or not at.is_inside_tree():
		return
	var n := Node3D.new()
	at.add_child(n)
	var flame := sprite("muzzle_a" if randf() < 0.5 else "muzzle_b", color, 2.2, false)
	for k in 2:
		var q := QuadMesh.new()
		q.size = Vector2(size * 1.1, size * 2.4)
		Build.mesh(n, q, flame, Vector3(0, 0, size * 0.9), Vector3(90, k * 90.0, 0), false)
	_quad(n, size * 2.6, sprite("star", color.lightened(0.4), 2.0), Vector3(0, 0, size * 0.2))
	n.rotation.z = randf() * TAU
	n.scale = Vector3.ONE * randf_range(0.85, 1.15)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 1.5 + size * 5.0
	l.omni_range = 4.0 + size * 8.0
	n.add_child(l)
	at.get_tree().create_timer(time, false).timeout.connect(n.queue_free)

static func _puff_material() -> StandardMaterial3D:
	if _puff != null:
		return _puff
	_puff = StandardMaterial3D.new()
	_puff.albedo_texture = load(DIR + "puff2.png")
	_puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_puff.billboard_keep_scale = true
	_puff.vertex_color_use_as_albedo = true
	_puff.disable_receive_shadows = true
	return _puff

## The picture of a puff is as dark as smoke is. Dust has to come out in the colour that was asked for.
static func _dust_material() -> StandardMaterial3D:
	if _dust == null:
		_dust = _puff_material().duplicate() as StandardMaterial3D
		_dust.albedo_color = Color(1.6, 1.6, 1.6)
	return _dust

static func _burst(root: Node, pos: Vector3, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(1, amount)
	p.lifetime = life
	p.explosiveness = 1.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	root.add_child(p)
	root.get_tree().create_timer(life + 0.6, false).timeout.connect(p.queue_free)
	return p

static func _shrink() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.55, 0.8))
	c.add_point(Vector2(1, 0))
	return c

static func sparks(pos: Vector3, color: Color, amount := 12, speed := 6.0) -> void:
	var root := _root()
	if root == null:
		return
	var p := _burst(root, pos, amount, 0.45)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed * 1.25
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.scale_amount_curve = _shrink()
	p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	var m := BoxMesh.new()
	m.size = Vector3(0.035, 0.1 + speed * 0.022, 0.035)
	p.mesh = m
	p.material_override = Build.glow(color, 5.0)
	p.emitting = true

## Soft kicked-up dust, for landings, dashes and footsteps.
## Drops of water thrown up from a surface.
static func splash(pos: Vector3, amount := 10, speed := 3.0) -> void:
	var root := _root()
	if root == null:
		return
	var p := _burst(root, pos, amount, 0.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3.UP
	p.spread = 42.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed * 1.2
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	p.scale_amount_curve = _shrink()
	p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	var m := SphereMesh.new()
	m.radius = 0.035
	m.height = 0.13
	m.radial_segments = 8
	m.rings = 4
	p.mesh = m
	p.material_override = _water()
	p.emitting = true

static func _water() -> StandardMaterial3D:
	if _drops == null:
		_drops = StandardMaterial3D.new()
		_drops.albedo_color = Color(0.86, 0.96, 1.0, 0.75)
		_drops.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_drops.roughness = 0.15
	return _drops

## What a boot, a hammer or an engine whirls up off the ground, by world. The last number is how thick it is.
const EARTH := {
	"verdance": Color(0.8, 0.66, 0.48, 0.5), "haven": Color(0.8, 0.68, 0.5, 0.5), "farthing": Color(0.86, 0.72, 0.48, 0.5),
	"jubilee": Color(0.72, 0.7, 0.78, 0.45),
	"meridian": Color(0.74, 0.62, 0.66, 0.5),
	"tessaly": Color(0.80, 0.88, 1.0, 0.6), "halcyon": Color(0.9, 0.92, 0.98, 0.35), "seren": Color(0.95, 0.93, 0.98, 0.4),
	"embrys": Color(0.3, 0.26, 0.26, 0.5),
	"kaldra": Color(0.62, 0.4, 0.3, 0.5), "solenne": Color(0.9, 0.76, 0.54, 0.5), "oriel": Color(0.9, 0.84, 0.68, 0.45), "vesper": Color(0.6, 0.62, 0.68, 0.4),
}
const PLAIN := Color(0.75, 0.7, 0.62)

static func earth() -> Color:
	return EARTH.get(Game.location, Color(PLAIN, 0.5))

static func dust(pos: Vector3, amount := 5, size := 0.5, color := Color(0.75, 0.7, 0.62, 0.5), outward := 1.6, life := 0.7) -> void:
	var root := _root()
	if root == null:
		return
	if Color(color, 1.0).is_equal_approx(PLAIN):
		var here := earth()
		color = Color(here, color.a * here.a * 2.0)
	var p := _burst(root, pos, amount, life)
	p.direction = Vector3.UP
	p.spread = 88.0
	p.flatness = 0.75
	p.initial_velocity_min = outward * 0.5
	p.initial_velocity_max = outward
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.gravity = Vector3(0, 0.5, 0)
	p.angle_max = 360.0
	p.scale_amount_min = size * 1.1
	p.scale_amount_max = size * 2.1
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.42))
	grow.add_point(Vector2(0.35, 0.85))
	grow.add_point(Vector2(1, 1.15))
	p.scale_amount_curve = grow
	var q := QuadMesh.new()
	p.mesh = q
	p.material_override = _dust_material()
	var fade := Gradient.new()
	# It hangs in the air for a moment, and only then thins out
	var thick := Color(color, minf(color.a * 1.45, 1.0))
	fade.set_color(0, thick)
	fade.set_color(1, Color(color, 0.0))
	fade.add_point(0.45, Color(thick, thick.a * 0.85))
	p.color_ramp = fade
	p.emitting = true

## Chunks thrown out of a wreck, tumbling with gravity.
static func debris(pos: Vector3, color: Color, amount := 8, speed := 6.0, size := 0.16) -> void:
	var root := _root()
	if root == null:
		return
	var p := _burst(root, pos, amount, 1.0)
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.gravity = Vector3(0, -16, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.scale_amount_curve = _shrink()
	p.mesh = Build.bevel_box(Vector3(size, size * 0.6, size * 1.3))
	p.material_override = Build.mat(color, 0.5, 0.4)
	p.emitting = true

static func explosion(pos: Vector3, radius := 2.5, color := Color(1.0, 0.55, 0.2)) -> void:
	var root := _root()
	if root == null:
		return
	flash(pos, color, radius * 0.55, 0.28)
	flash(pos, Color(1, 0.95, 0.7), radius * 0.3, 0.14)
	ring(pos + Vector3.UP * 0.2, color, radius * 1.2, 0.35)
	sparks(pos, color, 26, 7.0 + radius * 1.5)
	var near := _camera_gap(pos, 3.0) < 1.5
	dust(pos, 9, radius * 0.75, Color(0.45, 0.42, 0.42, 0.2 if near else 0.75), radius * 1.6)
	dust(pos, 6, radius * 0.5, Color(color.r, color.g * 0.8, color.b * 0.6, 0.2 if near else 0.8), radius)
	debris(pos, Color(0.25, 0.25, 0.28), 7, 5.0 + radius * 1.5, 0.06 + radius * 0.03)
	scorch(pos, Vector3.UP, radius * 0.9)
	var light := Build.light(root, pos + Vector3.UP, color, 6.0, radius * 4.0)
	var t := light.create_tween()
	t.tween_property(light, "light_energy", 0.0, 0.4)
	t.tween_callback(light.queue_free)
	shake_near(pos, clampf(0.16 + radius * 0.07, 0.0, 0.6))
	Sfx.play_at("exp_small" if radius < 1.9 else ("exp_medium" if radius < 3.2 else "exp_large"), pos)

## Shakes the player's camera, less with distance.
static func shake_near(pos: Vector3, trauma: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var p := tree.get_first_node_in_group("player")
	if p != null and p.has_method("add_trauma"):
		p.add_trauma(trauma, pos)

## Leaves a burn on whatever is under or behind a hit. The oldest marks go first.
static func scorch(pos: Vector3, normal: Vector3, size := 0.4) -> void:
	var root := _root()
	if root == null:
		return
	var d := Decal.new()
	d.texture_albedo = load(DIR + "scorch.png")
	d.modulate = Color(0.05, 0.04, 0.04, 0.85)
	d.size = Vector3(size * 2.0, maxf(0.5, size * 0.8), size * 2.0)
	d.distance_fade_enabled = true
	d.distance_fade_begin = 25.0
	d.distance_fade_length = 10.0
	d.cull_mask = 1
	root.add_child(d)
	d.global_position = pos
	if normal.dot(Vector3.UP) < 0.99:
		var x := normal.cross(Vector3.UP).normalized() if absf(normal.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		d.global_basis = Basis(x, normal, x.cross(normal))
	d.rotate_object_local(Vector3.UP, randf() * TAU)
	var t := d.create_tween()
	t.tween_interval(5.0)
	t.tween_property(d, "albedo_mix", 0.0, 2.0)
	t.tween_callback(d.queue_free)
	_scorches = _scorches.filter(func(o): return is_instance_valid(o))
	_scorches.append(d)
	if _scorches.size() > 30:
		var old = _scorches.pop_front()
		old.queue_free()

const STAMPS := ["DELIVERED", "FIRST CLASS", "RETURN TO SENDER", "SIGNED FOR", "FRAGILE", "POSTAGE DUE", "SPECIAL DELIVERY"]

## The mark that Jax's stamp hammer leaves on the ground: a ring of red ink with a word in it, which fades.
static func postmark(pos: Vector3, normal: Vector3, yaw: float, size := 1.6) -> void:
	var n := Node3D.new()
	_root().add_child(n)
	var up := normal if normal.length() > 0.5 else Vector3.UP
	var fwd := (Basis(Vector3.UP, yaw) * Vector3.FORWARD).slide(up).normalized()
	n.global_transform = Transform3D(Basis(fwd.cross(up).normalized(), up, -fwd), pos + up * 0.04)
	var ink := Color(1.0, 0.24, 0.16, 0.95)
	var fades: Array[Label3D] = []
	for l in [[STAMPS.pick_random(), 60, 0.0], ["~ JAX & PIP ~", 26, 0.42]]:
		var t := Build.label(n, l[0], Vector3(0, 0.01, l[2] * size * 0.8), ink, l[1], false)
		t.font = UI.title_font
		t.outline_size = 0
		t.rotation_degrees.x = -90.0
		t.pixel_size = minf(0.0072, 1.5 / maxf(float(String(l[0]).length()) * 34.0 * l[1] / 60.0, 1.0)) * size / 1.6 * 1.6
		fades.append(t)
	var m := Build.glow(ink, 1.1)
	m = m.duplicate()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for r in [[0.93, 1.0], [0.82, 0.85]]:
		var h := Build.torus(n, size * r[0], size * r[1], m, Vector3.ZERO)
		h.scale.y = 0.05
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3.ONE * 1.35
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.09)
	tw.tween_interval(1.7)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.7)
	for t in fades:
		tw.parallel().tween_property(t, "modulate:a", 0.0, 0.7)
	tw.tween_callback(n.queue_free)

static func ring(pos: Vector3, color: Color, max_radius := 6.0, time := 0.5) -> void:
	var root := _root()
	if root == null:
		return
	var r := Build.torus(root, 0.88, 1.0, Build.glow(color, 3.0), pos)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.scale = Vector3(0.2, 0.3, 0.2)
	var t := r.create_tween()
	t.tween_property(r, "scale", Vector3(max_radius, 0.5, max_radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(r, "transparency", 1.0, time).set_ease(Tween.EASE_IN)
	t.tween_callback(r.queue_free)

## Somebody has just become a little more than he was: rings from under his feet, and light that rises round him wherever he goes meanwhile.
static func uplift(who: Node3D, color: Color) -> void:
	ring(who.global_position + Vector3.UP * 0.12, color, 3.4, 0.6)
	ring(who.global_position + Vector3.UP * 0.2, color.lerp(Color.WHITE, 0.5), 1.7, 0.85)
	var p := _burst(who, Vector3.UP * 0.15, 42, 1.25)
	p.explosiveness = 0.35
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.75
	p.emission_ring_inner_radius = 0.6
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 7.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 3.4
	p.gravity = Vector3(0, -0.6, 0)
	p.orbit_velocity_min = 0.0
	p.orbit_velocity_max = 0.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	p.scale_amount_curve = _shrink()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.13
	p.mesh = q
	p.material_override = sprite("glow", color, 2.4)
	p.emitting = true
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.omni_range = 5.0
	lamp.light_energy = 0.0
	who.add_child(lamp)
	lamp.position = Vector3.UP * 1.2
	var t := lamp.create_tween()
	t.tween_property(lamp, "light_energy", 2.2, 0.15)
	t.tween_property(lamp, "light_energy", 0.0, 1.0)
	t.tween_callback(lamp.queue_free)

static func beam(from: Vector3, to: Vector3, color: Color, width := 0.05, time := 0.06) -> void:
	var root := _root()
	if root == null:
		return
	var len := from.distance_to(to)
	if len < 0.01:
		return
	var c := Build.cyl(root, width, 1.0, Build.glow(color, 4.0), Vector3.ZERO)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.global_position = (from + to) * 0.5
	var dir := (to - from).normalized()
	var up := Vector3.UP if abs(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	c.look_at(c.global_position + dir, up)
	c.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	c.scale = Vector3(1, len, 1)
	var t := c.create_tween()
	t.tween_property(c, "transparency", 1.0, time)
	t.tween_callback(c.queue_free)

static var _flash_at := {}

## A boss's body blinks when a hit really counts. The blow that finishes it plays out in slow motion.
static func hit_flash(boss: Node) -> void:
	var pl := boss.get_tree().get_first_node_in_group("player") as Player if boss.is_inside_tree() else null
	if pl:
		Mastery.hit_boss(pl.current_weapon)
	var id := boss.get_instance_id()
	if Game.clock - _flash_at.get(id, -1.0) < 0.09:
		return
	_flash_at[id] = Game.clock
	Surf.fx(boss, "flash", 0.22, Color(1.0, 0.9, 0.75))
	boss.get_tree().create_timer(0.05, false).timeout.connect(func():
		if is_instance_valid(boss):
			Surf.fx(boss, "flash", 0.0))
	if boss.get("hp") != null and boss.hp <= 0.0 and not boss.has_meta("_final"):
		boss.set_meta("_final", true)
		Feel.slowmo(0.25, 0.55, 0.7)
		Sfx.play_at("exp_boss_final", (boss as Node3D).global_position, 2.0)
		Sfx.set_music("")
		boss.get_tree().create_timer(1.6, false).timeout.connect(func(): Sfx.sting("victory"))
		shake_near((boss as Node3D).global_position, 0.6)

## Finds the node that can take damage for a collider (the collider or one of its parents).
static func damage_target(collider: Object) -> Node:
	var n := collider as Node
	while n != null:
		if n.has_method("take_damage"):
			return n
		n = n.get_parent()
	return null
