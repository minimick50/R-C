extends RefCounted
## Plays Gudrun at stones with real key presses: runs at each stone, lets go at the line, then sweeps until it will reach the middle.
## CC_LAZY=1 never sweeps, which ought to lose.
func run(L) -> void:
	var w = await L.level("tessaly", {"wait": 1.5, "flags": ["tessaly_intro", "intro_done"]})
	await L.skip()
	var g = w.get_node("Stones")
	var p = w.player
	var lazy := OS.get_environment("CC_LAZY") == "1"
	p.respawn(g._her_home + Vector3(0, 0.4, 1.5), 0.0)
	await L.wait(0.5)
	g._talk()
	print("STONES with rimebacks about: ", w.dialogue._lines.map(func(x): return x[1] if x is Array else "choice"))
	w.dialogue._end()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	await L.wait(0.3)
	g._talk()
	print("STONES asked: ", w.dialogue._lines.size(), " lines, last is a choice ", w.dialogue._lines[-1] is Dictionary)
	w.dialogue._end()
	Game.max_health = 9999.0
	Game.health = 9999.0
	for game in 3:
		g.start()
		var t := 0.0
		var ends := []
		while g.playing and t < 220.0:
			if g._state == "his" and g._now and g._now.p.x < g.START + 0.1:
				p.respawn(g._at(g.START - 3.0, 0.02, 0.5), 0.0)
				await L.wait(0.3)
				var s = g._now
				var swept := 0.0
				var tt := 0.0
				while g._state == "his" and tt < 25.0:
					var me := Vector2(p.global_position.x - g.LANE.x, p.global_position.z - g.LANE.y)
					var goal := Vector2(s.p.x + 1.0, 0.0)
					var run_ := true
					if s.loose:
						var will: float = s.p.x + s.v.length_squared() / (2.0 * s.hold)
						if lazy or will > g.TEE - 0.2:
							run_ = false
						else:
							goal = Vector2(s.p.x + 2.4, s.p.y + (0.0 if me.x > s.p.x + 0.7 else 1.15))
							swept += 1.0 / 60.0
					var d := goal - me
					if run_ and d.length() > 0.25:
						p.yaw = atan2(-d.x, -d.y)
						Input.action_press("move_forward")
						Input.action_press("sprint")
					else:
						Input.action_release("move_forward")
					await L.get_tree().physics_frame
					tt += 1.0 / 60.0
					if OS.get_environment("CC_TRACE") == "1" and game == 0 and int(tt * 60.0) % 12 == 0:
						print("STONES t %.1f stone %.1f speed %.1f hold %.1f, Jax %.1f %.1f speed %.1f" % [tt, s.p.x, s.v.length(), s.hold, me.x, me.y, Vector2(p.velocity.x, p.velocity.z).length()])
					t += 1.0 / 60.0
				Input.action_release("move_forward")
				Input.action_release("sprint")
				ends.append("%.1f,%.1f%s after %.1fs swept" % [s.p.x, s.p.y, " OUT" if s.gone else "", swept])
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		print("STONES game %d: %.0f s, he scores %d; his stones stopped at %s (middle %.1f); hers %s" % [game + 1, t, g.points, ends, g.TEE, g._stones.filter(func(s): return not s.his).map(func(s): return "out" if s.gone else "%.1f" % s.p.x)])
		await L.wait(0.3)
		if w.dialogue.active:
			w.dialogue._end()
	print("STONES won %d, lost %d, credits %d" % [g.wins(), int(Game.flags.get("stones_lost", 0)), Game.credits])
