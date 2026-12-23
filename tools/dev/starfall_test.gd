extends RefCounted
## Catches falling stars for a minute with real key presses, jumping for some of them.
func run(L) -> void:
	var w = await L.level("meridian", {"wait": 1.2, "flags": ["meridian_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("Starfall")
	var p = w.player
	# On to the chart from the road side
	var out: Vector2 = (Twilight.CAMP - Starfall.SPOT).normalized()
	p.respawn(s._c + Vector3(out.x, 0.0, out.y) * 21.5 + Vector3.UP * 2.0, 0.0)
	await L.wait(0.6)
	var t := 0.0
	var tries := 0
	while t < 5.0 and Vector2(p.global_position.x - s._c.x, p.global_position.z - s._c.z).length() > 12.0:
		p.yaw = atan2(-(s._c.x - p.global_position.x), -(s._c.z - p.global_position.z))
		Input.action_press("move_forward")
		if fmod(t, 1.2) > 1.1:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("jump")
	print("STAR walked on to the chart in %.1f s; floor %.2f, feet %.2f" % [t, s._c.y, p.global_position.y])
	s.start()
	t = 0.0
	var highs := 0
	while s.busy and t < 70.0:
		var pick = null
		for m in s.stars:
			if pick == null or m["time"] - m["t"] < pick["time"] - pick["t"]:
				pick = m
		if pick:
			var d: Vector3 = pick["at"] - p.global_position
			p.yaw = atan2(-d.x, -d.z)
			if Vector2(d.x, d.z).length() > 0.6:
				Input.action_press("move_forward")
				Input.action_press("sprint")
			else:
				Input.action_release("move_forward")
				if pick["time"] - pick["t"] < 0.42 and p.is_on_floor():
					Input.action_press("jump")
					highs += 1
				else:
					Input.action_release("jump")
		else:
			Input.action_release("move_forward")
			Input.action_release("jump")
		await L.get_tree().process_frame
		t += 1.0 / 60.0
	for k in ["move_forward", "sprint", "jump"]:
		Input.action_release(k)
	await L.wait(1.0)
	print("STAR %d points (wanted %d), jumped for %d, best %d, prize %s, picture %d of %d dots" % [s.points, s.WANT, highs, int(Pastime.best("starfall")), Pastime.won("starfall"), s._sky.filter(func(n): return n.visible).size(), s.DOTS.size()])
