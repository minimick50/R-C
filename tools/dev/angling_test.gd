extends RefCounted
## Fishes on one world with real key presses until all three kinds are caught, and tries each way of getting it wrong.
func key(L, on: bool) -> void:
	if on:
		Input.action_press("interact")
	else:
		Input.action_release("interact")
	await L.get_tree().process_frame
	await L.get_tree().process_frame

func run(L) -> void:
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.8, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var a = w.get_node("Angling")
	var p = w.player
	var name_: String = Game.location
	var use = null
	for n in a.get_children():
		if n is Interactable and n.prompt.begins_with("Cast"):
			use = n
	# Walk up to it from three metres back
	var from: Vector3 = a.stand - a.out * 3.0
	p.respawn(Vector3(from.x, Terrain.height_at(from.x, from.z) + 0.7, from.z), 0.0)
	await L.wait(0.6)
	var t := 0.0
	while t < 3.0 and Vector2(p.global_position.x - a.stand.x, p.global_position.z - a.stand.z).length() > 0.7:
		p.yaw = atan2(-(a.stand.x - p.global_position.x), -(a.stand.z - p.global_position.z))
		Input.action_press("move_forward")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	await L.wait(0.3)
	if t >= 3.0:
		var hit = p.get_last_slide_collision()
		print("ANGLE %s: stopped %.1f m short at height %+.1f against %s in %s" % [name_, Vector2(p.global_position.x - a.stand.x, p.global_position.z - a.stand.z).length(), p.global_position.y - a.stand.y, hit.get_collider().name if hit else "nothing", hit.get_collider().get_parent().name if hit else ""])
	print("ANGLE %s: reached it %s, focus on '%s', water %.1f below his feet, ground under the float %.1f" % [name_, t < 3.0, p.focus.prompt if "focus" in p and p.focus else "?", a.stand.y - a._where.y, Terrain.height_at(a._where.x, a._where.z) - a._where.y])
	# Too soon, then walk off
	use.interact()
	while a.state != "wait":
		await L.get_tree().process_frame
	await L.wait(0.6)
	await key(L, true)
	await key(L, false)
	print("ANGLE   struck too soon: %s '%s'" % [a.state, a._words.text])
	Input.action_press("move_back")
	await L.get_tree().process_frame
	Input.action_release("move_back")
	await L.wait(0.6)
	print("ANGLE   packed up: busy %s, his own man again %s" % [a.busy, p.controls_enabled])
	# Missed
	use.interact()
	while a.state != "bite":
		await L.get_tree().process_frame
	while a.state == "bite":
		await L.get_tree().process_frame
	print("ANGLE   missed it: %s '%s'" % [a.state, a._words.text])
	# Never lets go
	while a.state != "bite":
		await L.get_tree().process_frame
	await key(L, true)
	t = 0.0
	while a.busy and a.state != "show" and t < 20.0:
		await L.get_tree().process_frame
		t += 1.0 / 60.0
	print("ANGLE   never eased off: %s after %.1f s" % ["snapped" if not a.busy else a.state, t])
	await key(L, false)
	if a.busy:
		a.stop()
	# And properly, until there are none left to meet
	var money: int = Game.credits
	var casts := 0
	var took := 0.0
	while Fish.count(name_) < 3 and casts < 60:
		casts += 1
		if casts > 14:
			seed(casts * 991)
		await L.wait(0.2)
		use.interact()
		await L.get_tree().process_frame
		t = 0.0
		while a.busy and t < 60.0:
			var press := false
			if a.state == "bite" and a._t > 0.25:
				press = true
			elif a.state == "fight":
				press = not a.pulling and a.strain < 0.85
			elif a.state == "show" and a._t > 1.2:
				press = not a._held
			if a.state == "wait" and a._next > a._t + 0.2:
				a._next = a._t + 0.1      # patience is not what is being tested
			await key(L, press)
			t += 1.0 / 60.0
			if a.state == "fight":
				took += 1.0 / 60.0
		await key(L, false)
		await L.wait(0.5)
	print("ANGLE   caught %d of 3 in %d casts, %.0f s of reeling each; best %s; +%d credits; free to go %s" % [Fish.count(name_), casts, took / casts, Fish.KINDS[name_].map(func(k): return "%s %d" % [k[1], Fish.best(k[0])]), Game.credits - money, p.controls_enabled])
