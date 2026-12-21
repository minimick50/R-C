extends RefCounted
## Cartoon hit and blast effects: a star flash, chunky sparks, puffy smoke,
## fireballs and shock rings.

const Toon = preload("res://scripts/toon.gd")

static var _star: ArrayMesh
static var _ball: Mesh
static var _ring: Mesh
static var _spark_mat: StandardMaterial3D
static var _flash_mats := {}
static var _ring_mat: StandardMaterial3D


static func burst(root: Node3D, pos: Vector3, color: Color, count: int, size: float) -> void:
	var smoky := color.s < 0.18 and color.v < 0.6
	var fiery := not smoky and color.s > 0.4 and (color.h < 0.17 or color.h > 0.95) and count >= 24
	if smoky and count >= 12:
		smoke(root, pos, size * 2.2, clampi(count / 4, 3, 8), color)
		return
	flash(root, pos, color, clampf(size * 7.0, 0.5, 3.2))
	sparks(root, pos, color, count, size)
	if fiery:
		fireball(root, pos, size * 4.2)
		shock_ring(root, pos, size * 16.0)


static func flash(root: Node3D, pos: Vector3, color: Color, s: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _star_mesh()
	mi.material_override = _flash_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * s * 0.3
	root.add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * s, 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale", Vector3.ONE * s * 0.15, 0.13).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.13)
	tw.tween_callback(mi.queue_free)


static func sparks(root: Node3D, pos: Vector3, color: Color, count: int, size: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.6
	p.lifetime_randomness = 0.35
	p.mesh = _ball_mesh()
	p.material_override = _spark_material()
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.damping_min = 1.0
	p.damping_max = 3.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = size * 0.65
	p.scale_amount_max = size * 1.35
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.8))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, color.lightened(0.55))
	g.set_color(1, color.darkened(0.25))
	g.add_point(0.25, color)
	p.color_ramp = g
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	root.get_tree().create_timer(1.5).timeout.connect(p.queue_free)


static func smoke(root: Node3D, pos: Vector3, spread: float, n: int, color := Color(0.42, 0.41, 0.44)) -> void:
	## Round cel-shaded puffs that swell, drift up and shrink away.
	for i in n:
		var tone := color.lightened(randf_range(0.05, 0.35))
		var mi := Toon.add(root, _ball_mesh(), tone, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.01, i < 4)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var off := Vector3(randf_range(-1, 1), randf_range(-0.3, 0.8), randf_range(-1, 1)) * spread * 0.5
		mi.global_position = pos + off
		var r := spread * randf_range(0.28, 0.45)
		var rise := pos + off + Vector3(randf_range(-0.4, 0.4), spread * randf_range(0.6, 1.1) + 1.0, randf_range(-0.4, 0.4))
		var life := randf_range(0.7, 1.1)
		var tw := mi.create_tween()
		tw.tween_interval(i * 0.025)
		tw.tween_property(mi, "scale", Vector3.ONE * r, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(mi, "global_position", rise, life + 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mi, "scale", Vector3.ONE * r * 0.05, life * 0.75).set_delay(life * 0.25).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)


static func fireball(root: Node3D, pos: Vector3, r: float) -> void:
	## A cartoon blast: a cluster of glowing cel-shaded puffs that pop out and shrink away.
	var tones := [Color(1.0, 0.92, 0.5), Color(1.0, 0.7, 0.25), Color(0.98, 0.45, 0.15)]
	for i in 7:
		var tone: Color = tones[mini(i / 2, 2)] if i > 0 else tones[0]
		var mi := MeshInstance3D.new()
		mi.mesh = _ball_mesh()
		mi.material_override = Toon.mat(tone, true, 0.05, Color(tone.r, tone.g * 0.8, tone.b * 0.5, 0.55))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * 0.01
		root.add_child(mi)
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-1, 1), randf_range(-0.2, 1.0), randf_range(-1, 1)).normalized() * r * 0.45
		mi.global_position = pos + Vector3.UP * r * 0.2 + off
		var size := r * (0.55 if i == 0 else randf_range(0.3, 0.45))
		var tw := mi.create_tween()
		tw.tween_interval(i * 0.012)
		tw.tween_property(mi, "scale", Vector3.ONE * size, 0.07).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(mi, "global_position", mi.global_position + off * 0.6 + Vector3.UP * r * 0.25, 0.4).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, randf_range(0.22, 0.34)).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)


static func treasure(root: Node3D, pos: Vector3) -> void:
	## An opening chest: a warm shaft of light, a glint and coins of light spraying up.
	flash(root, pos + Vector3.UP * 0.3, Color(1.0, 0.85, 0.4), 1.6)
	sparks(root, pos, Color(1.0, 0.82, 0.32), 22, 0.07)
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 1.3
	cone.bottom_radius = 0.35
	cone.height = 2.6
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.85, 0.45, 0.0))
	gr.set_color(1, Color(1.0, 0.85, 0.45, 0.6))
	g.gradient = gr
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, 0.5)
	m.albedo_texture = g
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	beam.global_position = pos + Vector3.UP * 1.2
	beam.scale = Vector3(0.5, 0.2, 0.5)
	var tw := beam.create_tween()
	tw.tween_property(beam, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.5)
	tw.tween_property(beam, "transparency", 1.0, 0.7)
	tw.tween_callback(beam.queue_free)


static func shock_ring(root: Node3D, pos: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_mesh()
	mi.material_override = _ring_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(0.3, 1.0, 0.3)
	root.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.15
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(r, 1.0, r), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


static func _star_mesh() -> ArrayMesh:
	if _star == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 16
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var r0 := 1.0 if i % 2 == 0 else 0.34
			var r1 := 0.34 if i % 2 == 0 else 1.0
			if i % 4 == 2:
				r0 = 0.62
			if i % 4 == 1:
				r1 = 0.62
			st.add_vertex(Vector3.ZERO)
			st.add_vertex(Vector3(cos(a0) * r0, sin(a0) * r0, 0))
			st.add_vertex(Vector3(cos(a1) * r1, sin(a1) * r1, 0))
		_star = st.commit()
	return _star


static func _ball_mesh() -> Mesh:
	if _ball == null:
		_ball = Toon.sphere(1.0, 10, 6)
	return _ball


static func _ring_mesh() -> Mesh:
	if _ring == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.86
		t.outer_radius = 1.0
		t.rings = 32
		t.ring_segments = 4
		_ring = t
	return _ring


static func _flash_mat(color: Color) -> StandardMaterial3D:
	var c := color.lerp(Color(1, 1, 0.9), 0.65)
	var key := Color(snappedf(c.r, 0.1), snappedf(c.g, 0.1), snappedf(c.b, 0.1))
	if not _flash_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.no_depth_test = false
		m.albedo_color = key
		m.disable_fog = true
		_flash_mats[key] = m
	return _flash_mats[key]


static func _spark_material() -> StandardMaterial3D:
	if _spark_mat == null:
		_spark_mat = StandardMaterial3D.new()
		_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_mat.vertex_color_use_as_albedo = true
	return _spark_mat


static func _ring_material() -> StandardMaterial3D:
	if _ring_mat == null:
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mat.albedo_color = Color(1.0, 0.95, 0.85, 0.85)
	return _ring_mat
