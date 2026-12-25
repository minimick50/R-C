extends RefCounted
## How the shade of CC_WORLD looks with different fill light, side by side: CC_VIEWS "x,z,degrees;..." seen from Jax's height, or from the pad if left out;
## CC_FILLS "r,g,b,far side,share,saturation;..." as in Grade.BOUNCE, the last one 0 for what the world has. The first column is the game as it is.
func run(L) -> void:
	L.get_window().size = Vector2i(720, 405)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 3.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	RenderingServer.render_loop_enabled = false
	L.get_viewport().disable_3d = false
	RenderingServer.global_shader_parameter_set("cloud_shade", Vector4(0.0, 0.021, 2.6, 1.0))
	var env: Environment = null
	for e in w.find_children("*", "WorldEnvironment", true, false): env = e.environment
	var sun: DirectionalLight3D = null
	for l in w.find_children("*", "DirectionalLight3D", true, false):
		if l.name != "Bounce" and (sun == null or l.light_energy > sun.light_energy): sun = l
	var b: DirectionalLight3D = sun.get_node_or_null("Bounce")
	var was := [env.ambient_light_color, env.ambient_light_sky_contribution, env.adjustment_saturation, b.light_energy if b else 0.0, b.light_color if b else Color.WHITE]
	if b == null:
		b = DirectionalLight3D.new()
		b.light_specular = 0.0
		b.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		sun.add_child(b)
		var z := sun.global_basis.z
		var from := Vector3(-z.x, 0.0, -z.z).normalized() + Vector3.UP * 0.22
		b.global_basis = Basis.looking_at(-from.normalized())
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 62.0
	cam.far = 2500.0
	var views := OS.get_environment("CC_VIEWS").split(";")
	var fills := [""] + Array(OS.get_environment("CC_FILLS").split(";"))
	for v in views:
		var q := v.split_floats(",")
		var y := Terrain.height_at(q[0], q[1])
		w.player.global_position = Vector3(q[0], y + 0.3, q[1])
		await L.wait(0.7)
		var a := deg_to_rad(q[2])
		var way := Vector3(sin(a), 0, cos(a))
		w.player._facing = atan2(way.x, way.z)
		await L.wait(0.2)
		cam.global_position = w.player.global_position - way * 4.2 + Vector3.UP * 2.3
		cam.look_at(w.player.global_position + way * 6.0 + Vector3.UP * 1.3)
		cam.current = true
		for f in fills:
			if f == "":
				env.ambient_light_color = was[0]
				env.ambient_light_sky_contribution = was[1]
				env.adjustment_saturation = was[2]
				b.light_energy = was[3]
				b.light_color = was[4]
			else:
				var n: PackedFloat64Array = (f as String).split_floats(",")
				b.light_color = Color(n[0], n[1], n[2])
				b.light_energy = n[3]
				if n[4] > 0.0:
					env.ambient_light_color = Color(n[0], n[1], n[2])
					env.ambient_light_sky_contribution = 1.0 - n[4]
				if n[5] > 0.0: env.adjustment_saturation = n[5]
			RenderingServer.render_loop_enabled = true
			for i in 3: await RenderingServer.frame_post_draw
			L.sheet_add(L.get_viewport().get_texture().get_image(), 640)
			RenderingServer.render_loop_enabled = false
	L.sheet_save("fill_" + id, fills.size())
