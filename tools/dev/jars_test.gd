extends RefCounted
## Bottles lightning for a minute with real key presses: runs into each ring, sets a jar, runs out again. Stands in one on purpose first.
func run(L) -> void:
	var w = await L.level("vesper", {"wait": 1.0, "flags": ["vesper_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("StormJars")
	var p = w.player
	Game.max_health = 999.0
	Game.health = 999.0
	p.respawn(s._c + Vector3(0, 0.6, 4), 0.0)
	await L.wait(0.4)
	print("JARS floor under him %.2f, arena at %.2f" % [p.global_position.y, s._c.y])
	s.start()
	var zapped := false
	var t := 0.0
	while s.busy and t < 70.0:
		var pick = null
		for m in s.marks:
			if m["jar"] == null and m["t"] < s.WARN - 0.55 and (pick == null or m["t"] > pick["t"]):
				pick = m
		var goal := Vector3.INF
		if pick:
			goal = pick["at"]
		else:
			# Get out of any that are about to go
			for m in s.marks:
				var d: Vector3 = (p.global_position - m["at"]) * Vector3(1, 0, 1)
				if d.length() < s.REACH + 0.7:
					goal = p.global_position + (d.normalized() if d.length() > 0.1 else Vector3(1, 0, 0)) * 4.0
		if not zapped and pick and pick["t"] > 0.0:
			# The first one: go and stand in it
			while s.busy and s.marks.has(pick):
				var d: Vector3 = pick["at"] - p.global_position
				p.yaw = atan2(-d.x, -d.z)
				if Vector2(d.x, d.z).length() > 0.5:
					Input.action_press("move_forward")
				else:
					Input.action_release("move_forward")
				await L.get_tree().process_frame
				t += 1.0 / 60.0
			await L.get_tree().process_frame
			print("JARS stood in one: '%s', stunned %.1f s, health %.0f" % [s._words.text, s._stun, Game.health])
			zapped = true
			continue
		if goal != Vector3.INF:
			var d: Vector3 = goal - p.global_position
			p.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
			Input.action_press("sprint")
			if pick and Vector2(d.x, d.z).length() < s.REACH - 0.5:
				Input.action_press("interact")
				await L.get_tree().process_frame
				await L.get_tree().process_frame
				Input.action_release("interact")
				t += 2.0 / 60.0
		else:
			Input.action_release("move_forward")
		await L.get_tree().process_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	Input.action_release("sprint")
	print("JARS %d in a minute (wanted %d), best %d, prize %s, health %.0f" % [s.got, s.WANT, int(Pastime.best("jars")), Pastime.won("jars"), Game.health])
