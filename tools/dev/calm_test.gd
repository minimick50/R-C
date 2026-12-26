extends RefCounted
## Where Jax wakes up after a defeat away from the story's path (CC_WORLD, more with commas): he is put at every robot camp in turn, having come from
## 45 m away, and beaten. Says how far he has to walk back, and how far it was to the story's checkpoint.
func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var p = w.player
		var calm = w.get_node("LastCalm")
		var camps := []
		for e in L.get_tree().get_nodes_in_group("enemy"):
			if e is Enemy and camps.all(func(c): return c.distance_to(e.global_position) > 45.0): camps.append(e.global_position)
		var far := []
		var near := []
		var odd := 0
		for c in camps.slice(0, 7):
			var story: Vector3 = w.checkpoint
			var from := Vector3.INF
			# from whichever side one can come
			for k in 12:
				var a := k * TAU / 12.0
				var q: Vector3 = c + Vector3(sin(a), 0, cos(a)) * 45.0
				q.y = Terrain.height_at(q.x, q.z)
				if absf(q.y - c.y) > 7.0 or q.y < Terrain.water_level + 0.3 or q.y < -30.0: continue
				p.respawn(q + Vector3.UP * 0.2, 0.0)
				calm._t = 0.0
				var n: int = calm._spots.size()
				await L.wait(1.0)
				if w.dialogue.active: await L.skip()
				if calm._spots.size() > n or (n > 0 and calm._spots[-1][0].distance_to(p.global_position) < 6.0):
					from = p.global_position
					break
			if from == Vector3.INF: continue
			var c2: Vector3 = c
			c2.y = Terrain.height_at(c.x, c.z) + 0.3
			p.respawn(c2, 0.0)
			await L.wait(1.2)
			if w.dialogue.active: await L.skip()
			var there: Vector3 = p.global_position
			p._invuln = 0.0
			p.take_damage(99999.0, p.global_position + Vector3.RIGHT, "test")
			var t := 0.0
			while p.dead and t < 8.0:
				await L.get_tree().physics_frame
				t += 1.0 / 60.0
			await L.wait(1.5)
			far.append(int(story.distance_to(there)))
			near.append(int(p.global_position.distance_to(there)))
			if w.checkpoint != story: odd += 1
			if p.dead: odd += 100
		print("CALM %-9s camps %d  walk back %s m, it was %s m%s" % [id, near.size(), near, far, "" if odd == 0 else "   <<< checkpoint changed or still down: %d" % odd])
