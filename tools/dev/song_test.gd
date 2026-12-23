extends RefCounted
## Hops over the stepping stones to the singing flowers and gives them their tune back with real key presses, then gets one wrong.
func run(L) -> void:
	seed(5)
	var w = await L.level("seren", {"wait": 1.0, "flags": ["seren_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("Singing")
	var p = w.player
	var c := Garden.isle_centre("chime_bells")
	var home := Garden.isle_centre("terrace")
	var from := Garden.rim("terrace", c, 4.0)
	p.respawn(Garden.point(from.x, from.y, 0.6), 0.0)
	await L.wait(0.5)
	var t := 0.0
	var low := 99.0
	var stones: Array = s.get_children().filter(func(n): return n is Node3D and not n is StaticBody3D and n.get_child_count() == 3 and Vector2(n.position.x, n.position.z).distance_to(c) > 12.0 and absf(n.position.y - 14.5) < 1.5)
	stones.sort_custom(func(a, b): return Vector2(a.position.x, a.position.z).distance_to(home) < Vector2(b.position.x, b.position.z).distance_to(home))
	var hops: Array = stones.map(func(n): return Vector2(n.position.x, n.position.z)) + [Garden.rim("chime_bells", home, 3.0), c]
	for g in hops:
		var spent := 0.0
		while spent < 3.0 and Vector2(p.global_position.x, p.global_position.z).distance_to(g) > 0.7:
			p.yaw = atan2(-(g.x - p.global_position.x), -(g.y - p.global_position.z))
			Input.action_press("move_forward")
			await L.get_tree().physics_frame
			spent += 1.0 / 60.0
			low = minf(low, p.global_position.y)
		t += spent
		if spent > 2.9:
			for k in p.get_slide_collision_count():
				var hit = p.get_slide_collision(k)
				var o = hit.get_collider()
				print("SONG stuck on %s / %s at %s normal %s, shapes %s" % [o.name, o.get_parent().name, hit.get_position(), hit.get_normal(), o.get_child_count()])
			break
		print("SONG   at %s, %.1f high, after %.1f s; wanted %s" % [Vector2(p.global_position.x, p.global_position.z).round(), p.global_position.y, spent, g.round()])
	Input.action_release("move_forward")
	Input.action_release("jump")
	print("SONG %d stones, across in %.1f s, lowest %.1f, now %.1f m from the middle" % [stones.size(), t, low, Vector2(p.global_position.x, p.global_position.z).distance_to(c)])
	s.start()
	t = 0.0
	var goal := -1
	while s.busy and t < 75.0:
		var here := Vector2(p.global_position.x, p.global_position.z)
		var to := c
		if s.state == "turn":
			var k: int = s.tune[s._i]
			if s.done >= 7:
				k = (k + 1) % 5
			to = Vector2(s._pads[k].x, s._pads[k].z)
			# Round by the middle, so as not to tread on anybody else's
			if goal != k:
				goal = k
			var on := false
			for q in s._pads:
				if here.distance_to(Vector2(q.x, q.z)) < 1.7 and q != s._pads[k]:
					on = true
			if on:
				to = c
			elif here.distance_to(c) > 3.5 and here.direction_to(to).dot(c.direction_to(to)) < 0.75:
				to = c
		if here.distance_to(to) > 0.4:
			p.yaw = atan2(-(to.x - here.x), -(to.y - here.y))
			Input.action_press("move_forward")
			Input.action_press("sprint")
		else:
			Input.action_release("move_forward")
		await L.get_tree().process_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	Input.action_release("sprint")
	print("SONG %d notes in %.0f s, tune %s, best %d, prize %s, busy %s" % [s.done, t, s.tune, int(Pastime.best("song")), Pastime.won("song"), s.busy])
