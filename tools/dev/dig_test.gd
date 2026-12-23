extends RefCounted
## Borrows Zeb's detector and digs up everything in the Dune Sea, walking the last few metres to each find with real key presses.
func run(L) -> void:
	var w = await L.level("solenne", {"wait": 1.2, "flags": ["solenne_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var d = w.get_node("DuneDig")
	var p = w.player
	print("DIG %d sites: %s" % [d.sites.size(), d.sites.map(func(s): return Vector2(s.x, s.z).round())])
	d._talk()
	for k in 12:
		if w.dialogue.active:
			w.dialogue._lines = []
			w.dialogue._end()
		await L.get_tree().process_frame
	Game.flags["detector"] = true
	var money: int = Game.credits
	var walked := 0
	for i in d.sites.size():
		var s: Vector3 = d.sites[i]
		var from := s + Vector3(sin(i * 2.1), 0, cos(i * 2.1)) * 7.0
		p.respawn(Vector3(from.x, Terrain.height_at(from.x, from.z) + 0.6, from.z), 0.0)
		await L.wait(0.4)
		var said: String = d._meter
		var t := 0.0
		while t < 3.0 and d._near < 0:
			p.yaw = atan2(-(s.x - p.global_position.x), -(s.z - p.global_position.z))
			Input.action_press("move_forward")
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		Input.action_release("move_forward")
		await L.wait(0.15)
		var focus: String = p.focus.prompt if p.focus else "?"
		Input.action_press("interact")
		await L.get_tree().process_frame
		await L.get_tree().process_frame
		Input.action_release("interact")
		await L.wait(1.9)
		var got := Game.flags.has("relic_%d" % i)
		if got:
			walked += 1
		else:
			print("DIG %d NOT found: near %d, focus '%s', %.1f m off, height %+.1f" % [i, d._near, focus, Vector2(p.global_position.x - s.x, p.global_position.z - s.z).length(), p.global_position.y - s.y])
		if i == 0:
			print("DIG at 7 m Pip says '%s'; prompt '%s'; it spoke %s" % [said, focus, w.dialogue.active])
		if w.dialogue.active:
			w.dialogue._end()
		if d._shown:
			d._shown.queue_free()
			d._shown = null
		await L.wait(0.35)
	print("DIG found %d of %d, on the table %d, +%d credits, all done %s" % [DuneDig.found(), d.RELICS.size(), d._table.filter(func(r): return r.visible).size(), Game.credits - money, Game.flags.has("won_dig")])
