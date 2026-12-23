extends RefCounted
## Walks over to the Court from the Promenade and keeps the ball up with real key presses for as long as it can (75 s at most).
func run(L) -> void:
	var w = await L.level("halcyon", {"wait": 1.0, "flags": ["halcyon_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("KeepUp")
	var p = w.player
	p.respawn(Vector3(-34.0, 22.6, 18.6), 0.0)
	await L.wait(0.4)
	var t := 0.0
	for g in [Vector2(-39, 19.1), Vector2(-60, 20.9), Vector2(-72, 22)]:
		while t < 9.0 and Vector2(p.global_position.x, p.global_position.z).distance_to(g) > 1.0:
			p.yaw = atan2(-(g.x - p.global_position.x), -(g.y - p.global_position.z))
			Input.action_press("move_forward")
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
	Input.action_release("move_forward")
	print("BALL over the bridge in %.1f s, at %s (court %s)" % [t, p.global_position.round(), s._c])
	for go in 2:
		s.start()
		t = 0.0
		var most := 1
		while s.busy and t < 38.0:
			var pick = null
			var soon := 99.0
			for b in s.balls:
				var g: float = s._weight()
				var v: float = b["go"].y
				var h: float = maxf(b["at"].y - s.BALL - s._c.y - 1.75, 0.0)
				var when := (v + sqrt(maxf(v * v + 2.0 * g * h, 0.0))) / g
				if when < soon:
					soon = when
					pick = b
			most = maxi(most, s.balls.size())
			if pick:
				var d: Vector3 = pick["mark"].global_position - p.global_position
				p.yaw = atan2(-d.x, -d.z)
				if Vector2(d.x, d.z).length() > 0.35:
					Input.action_press("move_forward")
				else:
					Input.action_release("move_forward")
				if soon < 0.3 and go == 1 and p.is_on_floor():
					Input.action_press("jump")
				else:
					Input.action_release("jump")
			await L.get_tree().process_frame
			t += 1.0 / 60.0
		Input.action_release("move_forward")
		Input.action_release("jump")
		var why := "dropped it" if not s.busy else "still going"
		var n: int = s.points
		if s.busy:
			s._finish()
		await L.wait(0.3)
		if w.dialogue.active:
			w.dialogue._end()
		print("BALL %s: %d points in %.0f s (%s), %d balls at once, best %d, prize %s" % [["standing", "jumping"][go], n, t, why, most, int(Pastime.best("ball")), Pastime.won("ball")])
		await L.wait(0.4)
