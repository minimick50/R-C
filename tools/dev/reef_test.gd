extends RefCounted
## Oriel's clams: takes every pearl by wading in while the clam is open, is spat out by one that shuts, and bounces on one that is shut.
func run(L) -> void:
	var w = await L.level("oriel", {"wait": 1.5, "flags": ["oriel_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("Shallows")
	var p = w.player
	var clams := []
	for n in s.get_children():
		if n is GiantClam:
			clams.append(n)
	var money: int = Game.credits
	var c0: GiantClam = clams[9]
	# Shut in his face
	c0._t = GiantClam.OPEN - 0.4
	p.respawn(c0.global_position + c0.global_basis.z * 0.5 + Vector3.UP * 0.4, 0.0)
	var high := -9.0
	for i in 90:
		await L.get_tree().physics_frame
		high = maxf(high, p.global_position.y)
	print("REEF spat out: rose to %.1f, %.1f m away" % [high, Vector2(p.global_position.x - c0.global_position.x, p.global_position.z - c0.global_position.z).length()])
	# Shut and springy
	c0._t = GiantClam.OPEN + 0.2
	p.respawn(c0.global_position + Vector3.UP * 2.4, 0.0)
	high = -9.0
	for i in 80:
		await L.get_tree().physics_frame
		if i > 20:
			high = maxf(high, p.global_position.y)
	print("REEF sprung: rose to %.1f" % high)
	for i in clams.size():
		var c: GiantClam = clams[i]
		var out: Vector3 = c.global_basis.z
		c._t = 0.0
		p.respawn(c.global_position + out * 3.2 + Vector3.UP * 0.6, 0.0)
		var t := 0.0
		while c.full and t < 2.4:
			var d: Vector3 = c.global_position - p.global_position
			p.yaw = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		Input.action_release("move_forward")
		if c.full:
			print("REEF clam %d NOT taken, he is at %s, it is at %s" % [i, p.global_position.snapped(Vector3.ONE * 0.1), c.global_position.snapped(Vector3.ONE * 0.1)])
	await L.wait(0.5)
	print("REEF pearls %d of %d, credits +%d, all done %s" % [Shallows.got(), clams.size(), Game.credits - money, Game.flags.has("clams_done")])
	# Along the jetty from the sand to the hut
	p.respawn(Vector3(Shallows.SHORE.x, 3.0, Shallows.SHORE.y - 5.0), 0.0)
	await L.wait(0.6)
	var to := Vector3(Shallows.DECK.x - 1.0, 1.0, Shallows.DECK.y - 2.6)
	var t := 0.0
	while t < 9.0 and Vector2(to.x - p.global_position.x, to.z - p.global_position.z).length() > 1.0:
		p.yaw = atan2(-(to.x - p.global_position.x), -(to.z - p.global_position.z))
		Input.action_press("move_forward")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	print("REEF walked the jetty in %.1f s, height %.2f" % [t, p.global_position.y])
