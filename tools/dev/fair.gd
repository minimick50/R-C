extends RefCounted
## Is there a place in a boss's arena where nothing ever hits you? Jax is held still in 13 places for CC_SECS seconds each and every hit is counted, by what
## the boss was doing. CC_WORLD, CC_VAR (the boss's name in the world), CC_PHASE (1). No enemies but the boss.
var last := 0.0

func run(L) -> void:
	var id := OS.get_environment("CC_WORLD")
	var secs := float(OS.get_environment("CC_SECS")) if OS.get_environment("CC_SECS") else 40.0
	var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	if OS.get_environment("CC_SHOW") != "" and w.get(OS.get_environment("CC_VAR")) == null:
		var how := OS.get_environment("CC_SHOW").split(":")
		if how.size() > 1:
			w.call(how[0], how[1] == "true")
		else:
			w.call(how[0])
		await L.wait(0.5)
	var b: Node3D = w.get(OS.get_environment("CC_VAR"))
	if b == null:
		print("FAIR none")
		return
	b.visible = true
	b.process_mode = Node.PROCESS_MODE_INHERIT
	var mid: Vector3 = b.arena_center if "arena_center" in b and b.arena_center != Vector3.ZERO else b.global_position
	var r: float = b.arena_radius if "arena_radius" in b else 16.0
	var p = w.player
	var floor_y: float = b.floor_y if "floor_y" in b else mid.y
	if b.has_method("activate"):
		b.activate()
	var ph := OS.get_environment("CC_PHASE")
	print("FAIR ", id, " ", OS.get_environment("CC_VAR"), " middle ", mid.round(), " radius ", r, " phase ", ph if ph else "1", ", ", secs, " s a place")
	if OS.get_environment("CC_BOT") != "":
		await _play(L, w, b, mid, r, secs, ph)
		return
	var spots := [[0.0, 0.0]]
	for k in 4: spots.append([0.5, k * TAU / 4.0 + 0.4])
	for k in 8: spots.append([0.93, k * TAU / 8.0])
	var space = w.get_world_3d().direct_space_state
	for s in spots:
		var at := mid + Vector3(sin(s[1]), 0, cos(s[1])) * float(s[0]) * r
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, floor_y + 3.0, at.z), Vector3(at.x, floor_y - 6.0, at.z), 1))
		if hit.is_empty():
			print("FAIR   %3d%% %4d deg: no floor" % [s[0] * 100, rad_to_deg(s[1])])
			continue
		at = hit["position"] + Vector3.UP * 0.02
		p.respawn(at, 0.0)
		await L.wait(1.0)
		var by := {}
		var hits := 0
		var hurt := 0.0
		var t := 0.0
		var first := -1.0
		while t < secs:
			if ph and "phase" in b: b.phase = int(ph)
			for e in L.get_tree().get_nodes_in_group("enemy"): e.queue_free()
			Game.health = Game.max_health
			p.global_position = Vector3(at.x, maxf(p.global_position.y, at.y) if p.global_position.y < at.y + 0.3 else at.y, at.z)
			p.velocity = Vector3.ZERO
			await L.get_tree().physics_frame
			t += L.get_physics_process_delta_time()
			if w.dialogue.active: w.dialogue._lines = []; w.dialogue._end()
			if Game.health < Game.max_health - 0.5:
				hits += 1
				hurt += Game.max_health - Game.health
				if first < 0.0: first = t
				var what: String = str(b._state) if "_state" in b else "?"
				by[what] = by.get(what, 0) + 1
		print("FAIR   %3d%% %4d deg: %2d hits, %3d%% of his health a minute, first after %4.1f s %s%s" % [s[0] * 100, rad_to_deg(s[1]), hits, hurt / Game.max_health * 6000.0 / secs, first, by, "   <<< SAFE" if hits == 0 else ""])

func _play(L, w, b, mid: Vector3, r: float, secs: float, ph: String) -> void:
	var p = w.player
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var all := 0.0
	var hits := 0
	var worst := 0.0
	var by := {}
	for n in 4:
		var a := n * TAU / 4.0 + 0.5
		p.respawn(mid + Vector3(sin(a), 0.05, cos(a)) * r * 0.6, 0.0)
		await L.wait(0.6)
		var t := 0.0
		var turn := 0.0
		var hop := 1.0
		var way := "move_left"
		var hurt := 0.0
		while t < secs:
			if ph and "phase" in b: b.phase = int(ph)
			for e in L.get_tree().get_nodes_in_group("enemy"): e.queue_free()
			Game.health = Game.max_health
			var c: Vector3 = b.global_position
			for k in ["_rig", "_frame", "_head"]:
				if k in b and b.get(k) is Node3D and (b.get(k) as Node3D).is_inside_tree():
					c = (b.get(k) as Node3D).global_position
					break
			var to: Vector3 = (c - p.global_position) * Vector3(1, 0, 1)
			p.yaw = atan2(to.x, to.z) + PI
			turn -= 1.0 / 60.0
			hop -= 1.0 / 60.0
			if turn <= 0.0:
				turn = rng.randf_range(1.6, 3.6)
				Input.action_release(way)
				way = "move_left" if way == "move_right" else "move_right"
				Input.action_press(way)
			var off := Vector2(p.global_position.x - mid.x, p.global_position.z - mid.z).length()
			var near := to.length() < r * 0.4
			for k in [["move_forward", off > r * 0.8 and not near], ["move_back", near and off < r * 0.8]]:
				if k[1]: Input.action_press(k[0])
				else: Input.action_release(k[0])
			if hop <= 0.0:
				hop = rng.randf_range(1.3, 2.4)
				Input.action_press("jump")
			elif Input.is_action_pressed("jump"):
				Input.action_release("jump")
			await L.get_tree().physics_frame
			t += 1.0 / 60.0
			if w.dialogue.active: w.dialogue._lines = []; w.dialogue._end()
			if Game.health < Game.max_health - 0.5:
				hits += 1
				hurt += Game.max_health - Game.health
				var what: String = str(b._state) if "_state" in b else "?"
				by[what] = by.get(what, 0) + 1
		all += hurt
		worst = maxf(worst, hurt)
	for k in ["move_left", "move_right", "move_forward", "move_back", "jump"]: Input.action_release(k)
	print("FAIR   running about: %4.1f hits a minute, %3d%% of his health a minute, at worst %3d%% %s" % [hits * 60.0 / secs / 4.0, all / Game.max_health * 6000.0 / secs / 4.0,
		worst / Game.max_health * 6000.0 / secs, by])
