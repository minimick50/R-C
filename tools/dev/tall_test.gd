extends RefCounted
## Carries Mrs Abernathy's parcels over the field with real key presses: once walking the way that is laid, once charging at the hedges.
func run(L) -> void:
	var w = await L.level("farthing", {"wait": 1.0, "flags": ["farthing_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("TallOrder")
	var p = w.player
	var way := [Vector2(-9, 13), Vector2(-1.5, 10.6), Vector2(8.5, 17.6), Vector2(18.5, 10.6), TallOrder.B]
	for go in ["carefully", "straight at it"]:
		p.respawn(s._at(TallOrder.A.x + 1.0, TallOrder.A.y, 0.5), 0.0)
		await L.wait(0.5)
		s.start()
		var i := 1
		var t := 0.0
		var stuck := 0.0
		var safe := []
		var had := 0
		while s.busy and t < 84.0:
			var here := Vector2(p.global_position.x, p.global_position.z)
			var out: bool = s.load_ > 0
			if had > 0 and not out:
				safe.append(s.got)
				i = 3
			elif had == 0 and out:
				i = 1
			had = s.load_
			var line: Array = way if out or go == "carefully" else [TallOrder.A, TallOrder.B]
			if go != "carefully":
				line = [TallOrder.A, TallOrder.A, TallOrder.A, TallOrder.A, TallOrder.B] if not out else [TallOrder.B, TallOrder.B, TallOrder.B, TallOrder.B, TallOrder.B]
			var g: Vector2 = line[clampi(i, 0, line.size() - 1)]
			if not out and i < 0:
				g = TallOrder.A
			if here.distance_to(g) < 0.9:
				i += 1 if out else -1
			var want := atan2(-(g.x - here.x), -(g.y - here.y))
			p.yaw = want if go != "carefully" else lerp_angle(p.yaw, want, 0.12)
			Input.action_press("move_forward")
			if go != "carefully" or not out:
				Input.action_press("sprint")
			else:
				Input.action_release("sprint")
			stuck = stuck + 1.0 / 60.0 if Vector2(p.velocity.x, p.velocity.z).length() < 2.0 else 0.0
			if stuck > 0.1 and p.is_on_floor() or Input.is_action_pressed("jump") and p.velocity.y > 0.5:
				Input.action_press("jump")
			else:
				Input.action_release("jump")
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		for k in ["move_forward", "sprint", "jump"]:
			Input.action_release(k)
		await L.wait(0.3)
		if w.dialogue.active:
			w.dialogue._end()
		print("TALL %s: %d parcels (%d dropped) in %.0f s, running total %s, best %d, prize %s" % [go, s.got, s.dropped, t, safe, int(Pastime.best("tall")), Pastime.won("tall")])
