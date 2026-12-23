extends RefCounted
## The same frozen view just before the welding (scripts/world/weld.gd) and just after it, saved as a.png and b.png. Run it through
## the picture runner with CC_WORLD and CC_VIEWS "x,y,z,tx,ty,tz". What moves by itself (grass, clouds) differs a little anyway.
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
	Engine.time_scale = 0.0
	var a: Image = await shot(L, w, cam)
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
	print("SAME %s: %d -> %d draw calls, %d pieces into %d" % [id, ca, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), g.pieces, g.welds])
	a.save_png(OS.get_environment("CC_SHOTS") + "/a.png")
	b.save_png(OS.get_environment("CC_SHOTS") + "/b.png")
