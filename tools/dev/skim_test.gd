extends RefCounted
## Skims three stones off Bram's pier with real key presses: a careless one, a good one with sloppy timing, and a very good one.
func run(L) -> void:
	var w = await L.level("haven", {"wait": 1.0, "flags": ["haven_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("Skimming")
	var p = w.player
	var from := Vector3(s.X, 0, s._pier.z + 14.0)
	p.respawn(Vector3(from.x, Terrain.height_at(from.x, from.z) + 0.6, from.z), 0.0)
	await L.wait(0.4)
	var t := 0.0
	while t < 4.0 and Vector2(s._pier.x - p.global_position.x, s._pier.z - p.global_position.z).length() > 0.9:
		p.yaw = atan2(-(s._pier.x - p.global_position.x), -(s._pier.z - p.global_position.z))
		Input.action_press("move_forward")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	print("SKIM walked the pier in %.1f s, height %.2f, focus '%s'" % [t, p.global_position.y, p.focus.prompt if p.focus else "?"])
	for g in [["careless", 0.4, 99.0], ["sloppy", 0.95, 0.075], ["very good", 0.99, 0.02]]:
		s.start()
		for k in 4:
			await L.get_tree().process_frame
		Input.action_press("interact")
		t = 0.0
		while s.wind < g[1] and t < 3.0:
			await L.get_tree().process_frame
			t += 1.0 / 60.0
		Input.action_release("interact")
		while s.state == "wind":
			await L.get_tree().process_frame
		var n := -1
		var when := 0.0
		t = 0.0
		while s.state == "fly" and t < 40.0:
			if s.skips != n:
				n = s.skips
				when = s._hop + randf_range(-g[2], g[2])
			if s._t >= when - 0.017 and g[2] < 9.0:
				Input.action_press("interact")
				await L.get_tree().process_frame
				await L.get_tree().process_frame
				Input.action_release("interact")
				when = 99.0
			await L.get_tree().process_frame
			t += 1.0 / 60.0
		print("SKIM %s: wound to %.2f, %d skips (%d clean), %.0f m, '%s'" % [g[0], s.wind, s.skips, s._clean, s._to.x - s.X, s._words.text.replace("\n", " ")])
		t = 0.0
		while s.busy and t < 6.0:
			await L.get_tree().process_frame
			t += 1.0 / 60.0
		await L.wait(0.4)
		if w.dialogue.active:
			w.dialogue._end()
			await L.wait(0.3)
	print("SKIM best %d, beaten Bram %s, controls back %s, own camera %s" % [int(Pastime.best("skim")), Pastime.won("skim"), p.controls_enabled, p.camera.current])
