extends RefCounted
## Plays Whack-a-Board for its forty-five seconds with real key presses, leaving the ones with wings alone, then hits Pip on purpose.
func run(L) -> void:
	seed(11)
	var w = await L.level("jubilee", {"wait": 1.0, "flags": ["jubilee_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	if not Game.weapons.has("wrench"):
		Game.weapons.append("wrench")
	var s = w.get_node("WhackABoard")
	var p = w.player
	p.respawn(s._c + Vector3(1.9, 0.5, 1.2), 0.0)
	await L.wait(0.5)
	s.start()
	var t := 0.0
	var cool := 0.0
	var seen := [0, 0, 0]
	var up := {}
	while s.busy and t < (50.0 if OS.get_environment("CC_QUICK") == "" else 1.0):
		var pick = null
		var near := 99.0
		for k in s.holes.size():
			var h = s.holes[k]
			if h["state"] == "up" and not up.get(k, false):
				seen[h["kind"]] += 1
			up[k] = h["state"] == "up"
			if h["state"] == "up" and h["kind"] != 2 and h["t"] > 0.25:
				var d: float = Vector2(p.global_position.x - h["at"].x, p.global_position.z - h["at"].z).length()
				if d < near:
					near = d
					pick = h
		cool -= 1.0 / 60.0
		if pick:
			var d: Vector3 = pick["at"] - p.global_position
			p.yaw = atan2(-d.x, -d.z)
			if near > 1.7:
				Input.action_press("move_forward")
				Input.action_press("sprint")
			else:
				Input.action_release("move_forward")
				if cool <= 0.0:
					Input.action_press("melee")
					cool = 0.4
		else:
			Input.action_release("move_forward")
		await L.get_tree().process_frame
		await L.get_tree().process_frame
		Input.action_release("melee")
		t += 2.0 / 60.0
	for k in ["move_forward", "sprint", "melee"]:
		Input.action_release(k)
	print("WHACK %d points from %d hits in %.0f s; out came %d directors, %d chairmen, %d Pips; best %d, prize %s" % [s.points, s.hits, t, seen[0], seen[1], seen[2], int(Pastime.best("whack")), Pastime.won("whack")])
	s.stop()
	await L.wait(0.5)
	for k in 5:
		if w.dialogue.active:
			w.dialogue._end()
		await L.wait(0.3)
	s.start()
	s.points = 5
	s._pop()
	for h in s.holes:
		if h["state"] == "up":
			h["kind"] = 2
			p.global_position = h["at"] + Vector3(1.6, 0.1, 0)
	await L.wait(0.3)
	await L.get_tree().process_frame
	Input.action_press("melee")
	await L.wait(0.05)
	Input.action_release("melee")
	await L.wait(0.3)
	print("WHACK hit Pip: '%s', %d points left" % [s._words.text, s.points])
	s.stop()
