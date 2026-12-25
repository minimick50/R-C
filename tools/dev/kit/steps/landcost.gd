extends RefCounted
# what the extra land of CC_WORLD costs to draw, from eight places in it, looking four ways: triangles and draw calls, shadows included
func run(L) -> void:
	L.get_window().size = Vector2i(320, 180)
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 5.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var f := Frontier.here
	var cam := Camera3D.new()
	w.add_child(cam)
	var worst := [0, 0, Vector2.ZERO]
	var sum := 0
	var n := 0
	for q in [Vector2(-60, 0), Vector2(-20, -30), Vector2(-20, 30), Vector2(20, 0), Vector2(50, -40), Vector2(50, 40)]:
		w.player.respawn(f.at(q.x, q.y, 0.3), 0.0)
		await L.wait(0.7)
		cam.current = true
		for k in 3:
			var a := k * TAU / 3.0
			cam.global_position = f.at(q.x, q.y, 3.0)
			cam.look_at(cam.global_position + Vector3(sin(a), -0.08, cos(a)))
			L.get_viewport().disable_3d = false
			for i in 2: await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
			var t := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			var d := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			L.get_viewport().disable_3d = true
			sum += t
			n += 1
			if t > worst[0]:
				worst = [t, d, q]
	print("COST %s: triangles about %.1f million, at most %.1f million with %d draw calls at %s" % [id, sum / 1e6 / n, worst[0] / 1e6, worst[1], worst[2]])
