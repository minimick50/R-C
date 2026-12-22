class_name Finish
extends RefCounted
## The last look over a level once it is built: see-through sheets become walls of force, and square specks become soft ones.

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
		var b := ShaderMaterial.new()
		b.shader = preload("res://shaders/barrier.gdshader")
		var c := m.albedo_color
		var top := maxf(c.r, maxf(c.g, maxf(c.b, 0.01)))
		b.set_shader_parameter("tint", Color(c.r / top, c.g / top, c.b / top))
		b.set_shader_parameter("extent", s)
		mi.material_override = b
	var dot := load("res://assets/fx/glow.png")
	for n in scene.find_children("*", "CPUParticles3D", true, false):
		var p := n as CPUParticles3D
		var m := p.material_override as StandardMaterial3D
		if m and p.mesh is QuadMesh and m.albedo_texture == null:
			m.albedo_texture = dot
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			(p.mesh as QuadMesh).size *= 2.0
