extends RefCounted
## Rides the log run with real key presses: once standing still until the log goes under, then twice hopping from log to log.
func run(L) -> void:
	var w = await L.level("jungle", {"wait": 1.0, "flags": ["jungle_intro", "intro_done"]})
	await L.skip()
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var s = w.get_node("LogRun")
	var p = w.player
	Game.max_health = 999.0
	Game.health = 999.0
	# From Otis on the grass, down the stairs, and back up again
	for leg in ["down", "up"]:
		var a: Vector3 = s.get_child(0).global_transform * Vector3(-8.6, 0, -8.6)
		var b: Vector3 = s.get_child(0).global_transform * Vector3(-8.6, 0, -5.7)
		var c: Vector3 = s.get_child(0).global_transform * Vector3(0.4, 0, -5.7)
		var way: Array = [a, b, c] if leg == "down" else [c, b, a]
		p.respawn(Vector3(way[0].x, 5.4 if leg == "down" else 0.4, way[0].z), 0.0)
		await L.wait(0.6)
		var clock := 0.0
		for g in way.slice(1):
			var spent := 0.0
			while spent < 4.0 and Vector2(g.x - p.global_position.x, g.z - p.global_position.z).length() > 0.5:
				p.yaw = atan2(-(g.x - p.global_position.x), -(g.z - p.global_position.z))
				Input.action_press("move_forward")
				await L.get_tree().physics_frame
				spent += 1.0 / 60.0
			clock += spent
			print("LOGS   leg %s: now %s after %.1f s" % [leg, s.get_child(0).to_local(p.global_position), spent])
		Input.action_release("move_forward")
		if leg == "up" and p.global_position.y < 3.8:
			for k in p.get_slide_collision_count():
				var hit = p.get_slide_collision(k)
				print("LOGS stuck on %s of %s at %s, normal %s" % [hit.get_collider().name, hit.get_collider().get_parent().name, s.get_child(0).to_local(hit.get_position()), hit.get_normal()])
		print("LOGS stairs %s in %.1f s, height %.2f" % [leg, clock, p.global_position.y])
	for go in ["stands about", "hops", "hops", "hops"]:
		var mid: float = Terrain.river_z(LogRun.PIER)
		p.respawn(Vector3(LogRun.PIER, 0.5, mid - 5.0), 0.0)
		await L.wait(0.5)
		s.start()
		var t := 0.0
		var hops := 0
		var target = null
		var air := 0.0
		while s.busy and t < 45.0:
			var here = {}
			for l in s.logs:
				if p.is_on_floor() and s._under(l["body"], p.global_position, l["kind"]):
					here = l
			var want = null
			var best := 99.0
			var idle: bool = go == "stands about" and s._started
			if not idle and p.is_on_floor():
				for l in s.logs:
					if l == here or l["sunk"] > 0.1 or l["x"] > LogRun.TO + 1.0:
						continue
					var q: Vector3 = l["body"].global_position - p.global_position
					var gap := Vector2(q.x + 0.5, q.z).length()
					var worth := gap - q.x * 0.55 + (2.5 if l["kind"] == 2 else 0.0)
					if gap < 7.2 and (here.is_empty() or q.x > (0.5 if here.is_empty() or here["held"] < 1.2 else -1.5)) and worth < best:
						best = worth
						want = l
			if want and (here.is_empty() or here["held"] > 0.35):
				target = want
				Input.action_press("jump")
				hops += 1
				air = 0.0
			elif air > 0.12 and air < 0.36:
				Input.action_release("jump")
			elif air > 0.36 and air < 0.44 and target and Vector2(target["body"].global_position.x - p.global_position.x, target["body"].global_position.z - p.global_position.z).length() > 1.6:
				Input.action_press("jump")
			elif air > 0.44:
				Input.action_release("jump")
			air += 1.0 / 60.0
			if target and not p.is_on_floor() or target and air < 0.2:
				var q: Vector3 = target["body"].global_position + Vector3(0.5, 0, 0) - p.global_position
				p.yaw = atan2(-q.x, -q.z)
				if Vector2(q.x, q.z).length() > 0.35:
					Input.action_press("move_forward")
				else:
					Input.action_release("move_forward")
			else:
				Input.action_release("move_forward")
			if OS.get_environment("CC_TRACE") != "" and fmod(t, 0.1) < 0.017:
				print("TR %.1f at %.1f %.2f %.1f floor %s here %s target %s" % [t, p.global_position.x, p.global_position.y, p.global_position.z - Terrain.river_z(p.global_position.x), p.is_on_floor(), here.get("lane", "-"), (target["body"].global_position - p.global_position).round() if target else "-"])
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
		Input.action_release("jump")
		Input.action_release("move_forward")
		print("LOGS %s: %.0f m in %.1f s, %d hops, best %d, prize %s" % [go, s.far, t, hops, int(Pastime.best("logs")), Pastime.won("logs")])
		await L.wait(0.5)
	var deck = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0.6, -0.4, 55), Vector3(0.6, 9, 55)))
	print("LOGS underside of the bridge at %.2f, logs ride at %.2f" % [deck.position.y if deck else 99.0, Terrain.WATER_LEVEL + 0.55])
	print("LOGS after: health %.0f, dead %s, height %.1f" % [Game.health, p.dead, p.global_position.y])
