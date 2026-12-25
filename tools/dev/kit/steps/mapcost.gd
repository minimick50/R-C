extends RefCounted
## What the main map of CC_WORLD costs to draw: from ten places spread over where people, enemies and things to find are, looking four ways, at the
## height of Jax's camera. Prints the four heaviest views; `pic weigh` with CC_AT then says what is in one of them.
func run(L) -> void:
	L.get_window().size = Vector2i(320, 180)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 5.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	RenderingServer.render_loop_enabled = false
	for k in 6000:
		if w.has_node("Weld") and w.get_node("Weld")._stage == Weld.Stage.DONE: break
		await L.get_tree().process_frame
	print("MAPCOST joined: %s" % [w.get_node("Weld")._stage == Weld.Stage.DONE])
	L.get_viewport().disable_3d = false
	var all: Array[Vector3] = []
	for g: String in ["npc", "enemy", "pickup", "interactable", "crate"]:
		for n in L.get_tree().get_nodes_in_group(g):
			if n is Node3D and n.is_inside_tree() and n.global_position.length() < 230.0:
				all.append(n.global_position)
	var places: Array[Vector3] = [w.player.global_position]
	while places.size() < 10 and not all.is_empty():
		var best := all[0]
		var far := -1.0
		for p in all:
			var near := INF
			for q in places:
				near = minf(near, p.distance_to(q))
			if near > far:
				far = near
				best = p
		places.append(best)
	var cam := Camera3D.new()
	cam.far = w.player.camera.far
	cam.fov = w.player.camera.fov
	w.add_child(cam)
	var seen: Array = []
	for p in places:
		w.player.global_position = p + Vector3.UP * 0.5
		w.player.velocity = Vector3.ZERO
		await L.wait(0.5)
		cam.current = true
		for k in 4:
			var a := k * TAU / 4.0
			cam.global_position = p + Vector3.UP * 3.0
			cam.look_at(cam.global_position + Vector3(sin(a), -0.08, cos(a)))
			RenderingServer.render_loop_enabled = true
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
			seen.append([int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), p.snapped(Vector3.ONE), int(rad_to_deg(a))])
			RenderingServer.render_loop_enabled = false
	var tris := 0
	var draws := 0
	for s in seen:
		tris += s[0]
		draws += s[1]
	print("MAPCOST %s: %.2f million triangles and %d draw calls on average over %d views" % [id, tris / 1e6 / seen.size(), draws / seen.size(), seen.size()])
	seen.sort_custom(func(x, y): return x[0] > y[0])
	for s in seen.slice(0, 2):
		print("MAPCOST %s: most triangles %.2f million, %d draw calls at %s looking %d" % [id, s[0] / 1e6, s[1], s[2], s[3]])
	seen.sort_custom(func(x, y): return x[1] > y[1])
	for s in seen.slice(0, 2):
		print("MAPCOST %s: most draw calls %d, %.2f million triangles at %s looking %d" % [id, s[1], s[0] / 1e6, s[2], s[3]])
