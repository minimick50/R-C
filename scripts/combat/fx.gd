class_name FX
extends RefCounted
## Short-lived visual effects: flashes, sparks, explosions, rings, beams.

static func _root() -> Node:
	return Engine.get_main_loop().current_scene

static func flash(pos: Vector3, color: Color, radius := 0.4, time := 0.12) -> void:
	var root := _root()
	if root == null:
		return
	var c := color
	c.a = 0.75
	var s := Build.sphere(root, radius, Build.glow(c, 4.0), pos, Vector3.ONE, 14)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grow := 1.8
	var gap := _camera_gap(pos, radius * grow)
	if gap < 2.5:
		s.transparency = clampf(1.0 - gap / 2.5, 0.0, 0.85)
		grow = 1.25
	var t := s.create_tween()
	t.tween_property(s, "scale", Vector3.ONE * grow, time)
	t.parallel().tween_property(s, "transparency", 1.0, time)
	t.tween_callback(s.queue_free)

static func _camera_gap(pos: Vector3, reach: float) -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 99.0
	var cam: Camera3D = tree.root.get_viewport().get_camera_3d()
	if cam == null:
		return 99.0
	return cam.global_position.distance_to(pos) - reach

static var _puff: StandardMaterial3D = null

static func _puff_material() -> StandardMaterial3D:
	if _puff != null:
		return _puff
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.6))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_puff = StandardMaterial3D.new()
	_puff.albedo_texture = tex
	_puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_puff.vertex_color_use_as_albedo = true
	_puff.disable_receive_shadows = true
	return _puff

static func sparks(pos: Vector3, color: Color, amount := 12, speed := 6.0) -> void:
	var root := _root()
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var m := BoxMesh.new()
	m.size = Vector3(0.06, 0.06, 0.06)
	p.mesh = m
	p.material_override = Build.glow(color, 4.0)
	p.position = pos
	root.add_child(p)
	p.emitting = true
	root.get_tree().create_timer(1.0).timeout.connect(p.queue_free)

static func explosion(pos: Vector3, radius := 2.5, color := Color(1.0, 0.55, 0.2)) -> void:
	var root := _root()
	if root == null:
		return
	flash(pos, color, radius * 0.36, 0.3)
	flash(pos, Color(1, 0.95, 0.7), radius * 0.2, 0.16)
	ring(pos + Vector3.UP * 0.2, color, radius * 1.1, 0.35)
	sparks(pos, color, 28, 10.0)
	var smoke := CPUParticles3D.new()
	smoke.one_shot = true
	smoke.emitting = false
	smoke.amount = 10
	smoke.lifetime = 1.2
	smoke.explosiveness = 0.9
	smoke.spread = 180.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 3.0
	smoke.gravity = Vector3(0, 1.5, 0)
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 1.4)
	smoke.mesh = q
	var near := _camera_gap(pos, 3.0) < 1.5
	smoke.material_override = _puff_material()
	var fade := Gradient.new()
	fade.set_color(0, Color(0.5, 0.47, 0.46, 0.18 if near else 0.5))
	fade.set_color(1, Color(0.6, 0.58, 0.58, 0.0))
	smoke.color_ramp = fade
	smoke.position = pos
	root.add_child(smoke)
	smoke.emitting = true
	root.get_tree().create_timer(2.0).timeout.connect(smoke.queue_free)
	var light := Build.light(root, pos + Vector3.UP, color, 6.0, radius * 4.0)
	var t := light.create_tween()
	t.tween_property(light, "light_energy", 0.0, 0.4)
	t.tween_callback(light.queue_free)
	Sfx.play_at("explode", pos)

static func ring(pos: Vector3, color: Color, max_radius := 6.0, time := 0.5) -> void:
	var root := _root()
	if root == null:
		return
	var r := Build.torus(root, 0.85, 1.0, Build.glow(color, 3.0), pos)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.scale = Vector3(0.2, 0.3, 0.2)
	var t := r.create_tween()
	t.tween_property(r, "scale", Vector3(max_radius, 0.5, max_radius), time)
	t.parallel().tween_property(r, "transparency", 1.0, time)
	t.tween_callback(r.queue_free)

static func beam(from: Vector3, to: Vector3, color: Color, width := 0.05, time := 0.06) -> void:
	var root := _root()
	if root == null:
		return
	var len := from.distance_to(to)
	if len < 0.01:
		return
	var c := Build.cyl(root, width, len, Build.glow(color, 4.0), Vector3.ZERO)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.global_position = (from + to) * 0.5
	var dir := (to - from).normalized()
	var up := Vector3.UP if abs(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	c.look_at(c.global_position + dir, up)
	c.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var t := c.create_tween()
	t.tween_property(c, "transparency", 1.0, time)
	t.tween_callback(c.queue_free)

## Finds the node that can take damage for a collider (the collider or one of its parents).
static func damage_target(collider: Object) -> Node:
	var n := collider as Node
	while n != null:
		if n.has_method("take_damage"):
			return n
		n = n.get_parent()
	return null
