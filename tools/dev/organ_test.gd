extends RefCounted
## Climbs the Cinder Organ from the ground to the top with real key presses, waiting for each geyser, and lights it.
func run(L) -> void:
	var w = await L.level("embrys", {"wait": 1.5, "flags": ["embrys_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	Game.max_health = 9999.0
	Game.health = 9999.0
	var o = w.get_node("CinderOrgan")
	var p = w.player
	var c: Vector3 = o.global_position
	print("ORGAN top %.1f, steps %s" % [o.top_y, o.steps.map(func(s): return snappedf(s["top"], 0.1))])
	var first: Vector3 = c + (o.steps[0]["at"] as Vector3) * 1.26
	p.respawn(first + Vector3.UP * 0.6, 0.0)
	await L.wait(0.6)
	var falls := 0
	var i := 0
	var t := 0.0
	var notes := 0
	while i <= o.STEPS and t < 150.0:
		var goal: Vector3 = c + (o.steps[i]["at"] if i < o.STEPS else Vector3(0, 0, 0) + (o.steps[-1]["at"] as Vector3).normalized() * 2.0)
		var top: float = c.y + (o.steps[i]["top"] if i < o.STEPS else o.top_y)
		# Wait on the near side of a geyser until it is asleep, step on, and let it throw him
		var tt := 0.0
		var jumped := false
		var landed := false
		var from_y: float = p.global_position.y
		while tt < 7.0:
			var d: Vector3 = goal - p.global_position
			var flat := Vector2(d.x, d.z).length()
			p.yaw = atan2(-d.x, -d.z)
			var stop := false
			if i > 0 and o.GEYSERS.has(i - 1) and p.is_on_floor():
				stop = true         # still standing on the vent: it will go off by itself
			if flat > 0.35 and not stop:
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
			if p.is_on_floor() and not stop and not jumped and top - p.global_position.y > 0.3:
				Input.action_press("jump")
				jumped = true
			elif jumped and p.velocity.y < 1.0 and not p.is_on_floor() and p._air_jumps > 0 and (flat > 2.0 or p.global_position.y < top + 0.2) and p.global_position.y < top + 1.0:
				Input.action_release("jump")
				await L.get_tree().physics_frame
				Input.action_press("jump")
				await L.get_tree().physics_frame
			else:
				Input.action_release("jump")
			await L.get_tree().physics_frame
			tt += 1.0 / 60.0
			t += 1.0 / 60.0
			if flat < 1.05 and p.is_on_floor() and absf(p.global_position.y - top) < (0.5 if not (i < o.STEPS and o.SINKERS.has(i)) else 1.2):
				landed = true
				break
			if i < o.STEPS and o.GEYSERS.has(i) and flat < 1.0 and p.velocity.y > 9.0:
				landed = true       # it was awake, and has thrown him already
				break
			if p.is_on_floor() and tt > 0.4:
				jumped = false
		Input.action_release("move_forward")
		Input.action_release("jump")
		if landed:
			for k in 3:
				await L.get_tree().physics_frame
			if o._on == i:
				notes += 1
			i += 1
		else:
			falls += 1
			print("ORGAN fell short of step %d: he is at %s (height %.1f), it is at %s, height %.1f" % [i, p.global_position.snapped(Vector3.ONE * 0.1), p.global_position.y - c.y, goal.snapped(Vector3.ONE * 0.1), top - c.y])
			if falls > 4:
				break
			var back := maxi(i - 1, 0)
			while o.GEYSERS.has(back):
				back -= 1
			i = back + 1
			p.respawn(c + o.steps[back]["at"] + Vector3.UP * (o.steps[back]["top"] + 0.4), 0.0)
			await L.wait(0.4)
	print("ORGAN climbed to step %d of %d in %.0f s with %d falls; %d notes; height %.1f of %.1f" % [i, o.STEPS, t, falls, notes, p.global_position.y - c.y, o.top_y])
	await L.wait(0.3)
	var use = null
	for n in o.get_children():
		if n is Interactable and n.prompt.begins_with("Light"):
			use = n
	print("ORGAN may light it: ", use.can_interact(), ", ", snappedf(use.global_position.distance_to(p.global_position), 0.1), " m away")
	var money: int = Game.credits
	use.interact()
	await L.wait(9.0)
	print("ORGAN lit %s, +%d, tune finished %s, flames %d, may light it again %s" % [Game.flags.has("organ_lit"), Game.credits - money, o._tune < 0, o._flames.filter(func(f): return f.visible).size(), use.can_interact()])
