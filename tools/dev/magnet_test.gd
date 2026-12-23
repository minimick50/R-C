extends RefCounted
## Works Hedda's crane with real key presses: sorts the whole heap, and puts one piece in the wrong skip on the way.
func steer(want: Vector2) -> void:
	for g in [["move_left", want.x > 0.0], ["move_right", want.x < 0.0], ["move_forward", want.y > 0.0], ["move_back", want.y < 0.0]]:
		if g[1]:
			Input.action_press(g[0])
		else:
			Input.action_release(g[0])

func go(L, m, to: Vector2) -> void:
	var t := 0.0
	while m.busy and t < 8.0:
		var d: Vector2 = to - m.at - m._v * 0.3
		steer(Vector2(d.x if absf(d.x) > 0.25 else 0.0, d.y if absf(d.y) > 0.25 else 0.0))
		if (to - m.at).length() < 0.6 and m._v.length() < 0.6:
			break
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	steer(Vector2.ZERO)

func tap(L) -> void:
	Input.action_press("interact")
	await L.get_tree().physics_frame
	await L.get_tree().physics_frame
	Input.action_release("interact")
	await L.get_tree().physics_frame

func run(L) -> void:
	var w = await L.level("kaldra", {"wait": 1.2, "flags": ["kaldra_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var m = w.get_node("BigMagnet")
	var p = w.player
	# Up the steps
	p.respawn(m.to_global(Vector3(9.4, 0.8, m._cab.z)), 0.0)
	await L.wait(0.3)
	var t := 0.0
	var top: Vector3 = m.to_global(m._cab)
	while t < 4.0 and Vector2(top.x - p.global_position.x, top.z - p.global_position.z).length() > 0.8:
		p.yaw = atan2(-(top.x - p.global_position.x), -(top.z - p.global_position.z))
		Input.action_press("move_forward")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	print("MAGNET up the steps in %.1f s, %.1f m above the yard, focus '%s'" % [t, p.global_position.y - m.global_position.y, p.focus.prompt if p.focus else "?"])
	m.start()
	await L.wait(0.3)
	var wrong := true
	var misses := 0
	while m.busy and m.sorted < m.pieces.size() and misses < 12:
		var pick = null
		for q in m.pieces:
			if q["state"] == "heap" and (pick == null or Vector2(q["node"].position.x, q["node"].position.z).distance_to(m.at) < Vector2(pick["node"].position.x, pick["node"].position.z).distance_to(m.at)):
				pick = q
		if pick == null:
			await L.get_tree().physics_frame
			continue
		await go(L, m, Vector2(pick["node"].position.x, pick["node"].position.z))
		await L.wait(0.25)
		await tap(L)
		while m.busy and m._going != 0:
			await L.get_tree().physics_frame
		if m.held.is_empty():
			misses += 1
			continue
		var i: int = m.held["kind"]
		if wrong:
			i = (i + 1) % 3
		var s: Vector3 = m.SKIPS[i]
		await go(L, m, Vector2(s.x, s.z))
		await L.wait(0.25)
		var before: float = m.left
		await tap(L)
		await L.wait(0.75)
		if wrong:
			print("MAGNET wrong skip cost %.1f s; sorted %d" % [before - m.left, m.sorted])
			wrong = false
	print("MAGNET sorted %d of %d with %d misses; %.1f s left; busy %s; best %.1f; his own camera %s; controls back soon %s" % [m.sorted, m.pieces.size(), misses, m.left, m.busy, Pastime.best("magnet"), p.camera.current, not m.busy])
