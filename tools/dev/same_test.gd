extends RefCounted
## The same frozen view just before the welding (scripts/world/weld.gd) and just after it, saved as a.png and b.png. Run it through
## the picture runner with CC_WORLD and CC_VIEWS "x,y,z,tx,ty,tz". What moves by itself (grass, clouds) differs a little anyway.
## Everything that could change the light: every lamp near enough, the sun, and the air.
func lamps(L, cam) -> Dictionary:
	var out := {}
	for l: Light3D in L.get_tree().root.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree() and (l is DirectionalLight3D or l.global_position.distance_to(cam.global_position) < 60.0):
			out[String(l.get_path()).right(70)] = "%.3f %s at %s facing %s" % [l.light_energy, l.light_color, l.global_position.snapped(Vector3.ONE * 0.1), l.global_basis.z.snapped(Vector3.ONE * 0.01)]
	for e: WorldEnvironment in L.get_tree().root.find_children("*", "WorldEnvironment", true, false):
		for q in e.environment.get_property_list():
			if q["usage"] & PROPERTY_USAGE_STORAGE: out["air " + q["name"]] = str(e.environment.get(q["name"]))
	return out

func shot(L, w, cam) -> Image:
	for k in 6:
		await L.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return L.get_viewport().get_texture().get_image()
func run(L) -> void:
	L.get_window().size = Vector2i(800, 450)
	var id := OS.get_environment("CC_WORLD")
	Weld.wait = true
	var w = await L.level(id, {"wait": 0.1, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	var v := OS.get_environment("CC_VIEWS").split_floats(",")
	var g = null
	w.player.global_position = Vector3(v[0], v[1] - 1.0, v[2])
	w.player.visible = false

	L.get_viewport().disable_3d = true
	for k in 700:
		g = w.get_node_or_null("Weld")
		if g and k > 560: break
		await L.get_tree().process_frame
	for n in w.find_children("*", "", true, false):
		if n is NPC or n is Enemy or n is Townsfolk or n is Wildlife or n is Traffic or n is Pickup or n is CPUParticles3D or n is Pip:
			n.visible = false
	w.process_mode = Node.PROCESS_MODE_DISABLED
	g.process_mode = Node.PROCESS_MODE_ALWAYS
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 70.0
	cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
	cam.current = true
	L.get_viewport().disable_3d = false
	# The shadows of clouds wander over the land, and would be somewhere else in the second picture
	RenderingServer.global_shader_parameter_set("cloud_shade", Vector4(0.0, 0.021, 2.6, 1.0))
	Engine.time_scale = 0.0
	var a: Image = await shot(L, w, cam)
	var lit: Dictionary = lamps(L, cam)
	var ca := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("SAME before: pieces so far %d" % g.pieces)
	L.get_viewport().disable_3d = true
	for k in 40:
		await L.get_tree().process_frame
	L.get_viewport().disable_3d = false
	var again: Image = await shot(L, w, cam)
	again.save_png(OS.get_environment("CC_SHOTS") + "/again.png")
	L.get_viewport().disable_3d = true
	Weld.wait = false
	while not g.finished:
		await L.get_tree().process_frame
	L.get_viewport().disable_3d = false
	Engine.time_scale = 0.0
	var b: Image = await shot(L, w, cam)
	var now: Dictionary = lamps(L, cam)
	for k in lit:
		if now.get(k, "out") != lit[k]: print("SAME lamp ", k, " was ", lit[k], ", now ", now.get(k, "out"))
	print("SAME %s: %d -> %d draw calls, %d pieces into %d" % [id, ca, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), g.pieces, g.welds])
	a.save_png(OS.get_environment("CC_SHOTS") + "/a.png")
	b.save_png(OS.get_environment("CC_SHOTS") + "/b.png")
