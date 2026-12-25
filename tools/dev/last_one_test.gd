extends RefCounted
## The end of a fight: two robots down is nothing special, the last of three is, and then everything loose comes to Jax from wherever it
## lies. While somebody is still after him nothing moves.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	Game.new_game()
	var s = await L.arena(Vector3(0, 0, 0))
	await L.wait(0.5)
	var loose := func() -> int: return s.find_children("*", "Pickup", true, false).filter(func(p): return p.uid == "" and p.kind == "credits").size()
	for n in [2, 4]:
		var gang := []
		for i in n:
			var e := Enemy.create("scrapper", Vector3(16.0 + i * 3.0, 0.3, 14.0))
			s.add_child(e)
			gang.append(e)
		await L.wait(0.3)
		var before: int = Game.credits
		for e in gang:
			e.set_physics_process(false)
			e.active = true
		for i in n:
			gang[i].take_damage(999.0, gang[i].global_position + Vector3(1, 0, 0), "blaster")
			if n == 4 and i == 2:
				await L.wait(1.4)
				print("LASTONE one still up: loose ", loose.call(), " gained ", Game.credits - before)
		await L.wait(3.0)
		print("LASTONE ", n, " down: loose ", loose.call(), " gained ", Game.credits - before)
		for p in s.find_children("*", "Pickup", true, false):
			p.queue_free()
		await L.wait(0.3)
	# A health pack that was not wanted at the time stays where it fell when he is hurt later
	Game.health = Game.max_health
	var pack := Pickup.drop(s, Vector3(22.0, 0.5, 16.0), "health", 20)
	await L.wait(0.3)
	Pickup.call_in(s, Vector3.ZERO, 60.0)
	await L.wait(1.5)
	Game.health = Game.max_health - 30.0
	await L.wait(2.5)
	print("LASTONE pack left alone: ", is_instance_valid(pack), " health ", Game.max_health - Game.health, " short")
	# Nor does one that was on its way when he got well
	Game.health = Game.max_health - 30.0
	var other := Pickup.drop(s, Vector3(40.0, 0.5, 30.0), "health", 20)
	await L.wait(0.3)
	Pickup.call_in(s, Vector3.ZERO, 80.0)
	await L.wait(0.75)
	Game.health = Game.max_health
	await L.wait(0.5)
	var where: Vector3 = other.global_position if is_instance_valid(other) else Vector3.INF
	Game.health = Game.max_health - 30.0
	await L.wait(1.0)
	print("LASTONE pack on its way let go: ", is_instance_valid(other) and other.global_position.distance_to(where) < 0.3, " ", where.round())
