class_name Finish
extends RefCounted
## The last look over a level once it is built: see-through sheets become walls of force, square specks become soft ones, and
## nothing is drawn that is too small to be seen.

## Smoke made of see-through balls becomes smoke made of soft puffs.
static func soften(p: CPUParticles3D) -> void:
	var ball := p.mesh as SphereMesh
	if ball == null:
		return
	var m := (p.material_override if p.material_override else ball.material) as StandardMaterial3D
	if m == null or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED or m.albedo_color.a > 0.9:
		return
	var puff := FX._puff_material().duplicate() as StandardMaterial3D
	puff.albedo_color = Color(m.albedo_color, minf(1.0, m.albedo_color.a * 1.7))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * ball.radius * 3.4
	p.mesh = q
	p.material_override = puff
	p.angle_min = -180.0
	p.angle_max = 180.0

const TINY := 0.4              # metres corner to corner: below this a shadow is only a speck
const SMALL := 1.3             # below this a thing stops being drawn once it is about five dots tall
const REACH := 140.0           # how many times its own size away that is

static func thrift(scene: Node) -> void:
	if scene == null or scene.has_meta("thrifty_level"):
		return
	scene.set_meta("thrifty_level", true)
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var s := mi.global_basis.get_scale().abs()
		var size := (mi.mesh.get_aabb().size * s).length()
		if size < TINY:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if size < SMALL and size > 0.01 and mi.visibility_range_end == 0.0 and not _shines(mi) and not _alive(mi, scene):
			mi.visibility_range_end = maxf(size * REACH, 45.0)

## Lamps and lights are seen from much further off than their size.
static func _shines(mi: MeshInstance3D) -> bool:
	var m := mi.get_active_material(0)
	return m is ShaderMaterial and (m as ShaderMaterial).shader == Surf.GLOW or m is BaseMaterial3D and ((m as BaseMaterial3D).emission_enabled or (m as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)

static func _alive(n: Node, scene: Node) -> bool:
	while n != null and n != scene:
		if n is CharacterBody3D or n.is_in_group("boss") or n.is_in_group("enemy") or n.is_in_group("player") or n.is_in_group("pip"):
			return true
		n = n.get_parent()
	return false

const LOW := 0.75               # lower than this, and near the ground, is a floor

## Snow, sand and moss lie thick on roofs, ruins and anything that stands about, but floors, boards and paving are walked on:
## those keep only patches. Nothing settles on whoever can shake it off.
static func settle(scene: Node) -> void:
	if scene == null or scene.has_meta("settled") or float(Grade.WEATHER.get(Game.location, [0, 0.0])[1]) <= 0.0:
		return
	scene.set_meta("settled", true)
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or _goes(mi, scene):
			continue
		var amount := _lies(mi.global_transform * mi.mesh.get_aabb())
		if mi.material_override:
			mi.material_override = Surf.settle(mi.material_override, amount)
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			var t := Surf.settle(m, amount)
			if t != m:
				mi.set_surface_override_material(i, t)
	for n in scene.find_children("*", "MultiMeshInstance3D", true, false):
		var many := n as MultiMeshInstance3D
		if many.multimesh == null or many.multimesh.instance_count == 0 or many.multimesh.mesh == null or many.material_override == null:
			continue
		many.material_override = Surf.settle(many.material_override,
			_lies(many.global_transform * many.multimesh.get_instance_transform(0) * many.multimesh.mesh.get_aabb()))

static func _lies(box: AABB) -> float:
	if box.size.y >= LOW:
		return 0.8
	# Not only in the middle: there may be a lake there
	var c := box.get_center()
	for d in [Vector2.ZERO, Vector2(0.36, 0.0), Vector2(-0.36, 0.0), Vector2(0.0, 0.36), Vector2(0.0, -0.36)]:
		if box.end.y - Terrain.height_at(c.x + box.size.x * d.x, c.z + box.size.z * d.y) < 1.1:
			return 0.3
	return 0.8

static func _goes(n: Node, scene: Node) -> bool:
	while n != null and n != scene:
		if n is CharacterBody3D or n is Pickup or n is NPC or n is AnimatableBody3D or n is Mover or n.is_in_group("boss") or n.is_in_group("enemy") or n.is_in_group("wildlife") or n is Wildlife or n is Townsfolk or n is Pip:
			return true
		n = n.get_parent()
	return false

static func run(scene: Node) -> void:
	if scene == null or scene.has_meta("finished_level"):
		return
	scene.set_meta("finished_level", true)
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		if m == null or mi.mesh == null or m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED or m.albedo_color.a > 0.75 or m.albedo_texture != null:
			continue
		if mi.mesh is TorusMesh or mi.mesh is SphereMesh or mi.mesh is CylinderMesh:
			continue
		var s := mi.mesh.get_aabb().size
		if s.y < 3.0 or maxf(s.x, s.z) < 4.0 or minf(s.x, s.z) > 1.5 or mi.mesh.surface_get_array_len(0) > 260:
			continue
		mi.material_override = barrier(m.albedo_color, s)
	var dot := load("res://assets/fx/glow.png")
	for n in scene.find_children("*", "CPUParticles3D", true, false):
		var p := n as CPUParticles3D
		var m := p.material_override as StandardMaterial3D
		soften(p)
		if m and p.mesh is QuadMesh and m.albedo_texture == null:
			m.albedo_texture = dot
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			(p.mesh as QuadMesh).size *= 2.0

## A pane of force of this size: a net of hexagons that shimmers, denser at the edges.
static func barrier(c: Color, size: Vector3) -> ShaderMaterial:
	var b := ShaderMaterial.new()
	b.shader = preload("res://shaders/barrier.gdshader")
	var top := maxf(c.r, maxf(c.g, maxf(c.b, 0.01)))
	b.set_shader_parameter("tint", Color(c.r / top, c.g / top, c.b / top))
	b.set_shader_parameter("extent", size)
	return b
