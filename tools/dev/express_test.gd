extends "res://tools/dev/undermail_test.gd"
## Runs a station's Express round with real input: clocks in at the machine by the stair, does every hall, and stops the clock at
## the counter. Prints how long each hall took, which is where the times painted on the machine come from.

func run(_L) -> void:
	L = _L
	var id := OS.get_environment("CC_WORLD")
	w = await L.level(id, {"wait": 0.8, "flags": [id + "_intro", "intro_done", "undermail_intro"]})
	await L.skip()
	if not Game.weapons.has("hammer"):
		Game.weapons.append("hammer")
	Game.max_health = 1000.0
	Game.health = 1000.0
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if not e.elite:
			e.queue_free()
	p = w.player
	u = w.get_node("Undermail")
	Game.quests["um_" + u.world] = {"stage": 2, "done": true, "counter": 0}
	p.global_position = u.kiosk.to_global(Vector3(0, 0.8, 4.4))
	u.enter()
	await L.wait(2.4)
	v = u.vault
	var first = v
	var m: Interactable = null
	for n in v.find_children("*", "Node3D", true, false):
		if n is Interactable and n.prompt.begins_with("Clock in"):
			m = n
	await go(m.global_position, 1.2, 5.0)
	face(m.global_position)
	await L.wait(0.2)
	print("EXPRESS %s: at the machine, prompt '%s', par %s" % [u.world, p.focus.prompt if p.focus else "?", Express.pars(u.world)])
	await L.get_tree().process_frame
	Input.action_press("interact")
	await L.get_tree().process_frame
	await L.get_tree().process_frame
	Input.action_release("interact")
	await L.wait(1.2)
	v = u.vault
	var e: Express = v.get_node_or_null("Express")
	if e == null:
		print("WALK no express started")
		return
	print("EXPRESS new station %s, state %s, held still %s" % [v != first, e.state, not p.controls_enabled])
	while e.state == "ready":
		await tick()
	var bad: int = await halls()
	await until(func(): return e.state == "done", 3.0)
	print("EXPRESS %s: %s, %d halls not done, %.1f s, rank %d, best %.1f, clock on screen '%s'" % [u.world, e.state, bad, e._t, Express.rank(u.world), Express.best(u.world), w.hud.timer_text])
