extends RefCounted
func run(L) -> void:
	L.get_viewport().disable_3d = true
	Weld.wait = true
	var q := OS.get_environment("CC_AT").split_floats(",")
	var w = await L.level(OS.get_environment("CC_WORLD"), {"wait": 1.0, "hud": false, "flags": [OS.get_environment("CC_WORLD") + "_intro", "intro_done"]})
	await L.skip()
	for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or m.mesh.get_surface_count() == 0: continue
		var b := m.global_transform * m.get_aabb()
		var c := b.get_center()
		if Vector2(c.x - q[0], c.z - q[1]).length() > q[2] or maxf(b.size.x, b.size.z) < 1.8 or b.size.y > 2.5: continue
		var mat = m.get_active_material(0)
		var tex := ""
		if mat is ShaderMaterial and mat.shader == Surf.SHADER: tex = "%s %s" % [(mat.get_shader_parameter("surface") as Texture2D).resource_path.get_file(), mat.get_shader_parameter("tint")]
		print("NEAR ", c.snapped(Vector3.ONE * 0.1), " above ground ", snappedf(b.end.y - Terrain.height_at(c.x, c.z), 0.01), " size ", b.size.snapped(Vector3.ONE * 0.1), " ", m.mesh.get_class(), " ", tex, " in ", m.get_parent().name, "/", m.get_parent().get_parent().name)
