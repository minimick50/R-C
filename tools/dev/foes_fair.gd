extends RefCounted
## How hard are the robots of a world (CC_WORLD, more with commas)? Six fights with four of its own kind each, picked the way they are spread over the
## land, against somebody who runs round them sideways, turns back now and then and jumps now and then (tools/dev/fair.gd has the same one for bosses).
## Says how much of his health he loses in a minute if he does not hit back, and how long the four would take to beat with the weapon he has.
func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var kinds := []
		for e in L.get_tree().get_nodes_in_group("enemy"):
			if e is Enemy and not e.elite: kinds.append(e.type)
		for e in L.get_tree().get_nodes_in_group("enemy"): e.queue_free()
		var count := {}
		for k in kinds: count[k] = count.get(k, 0) + 1
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var p = w.player
		var home: Vector3 = p.global_position
		var mids := []
		# Open, level places away from walls
		for tries in 4000:
			if mids.size() >= 6: break
			var q := Vector3(rng.randf_range(-150, 150), 0, rng.randf_range(-150, 150))
			var flat := true
			var h := Terrain.height_at(q.x, q.z)
			if h < -30.0 or h < Terrain.water_level + 0.5: continue
			for k in 12:
				var a := k * TAU / 12.0
				var at := q + Vector3(sin(a), 0, cos(a)) * 11.0
				var hh := Terrain.height_at(at.x, at.z)
				var ray := PhysicsRayQueryParameters3D.create(Vector3(q.x, h + 1.2, q.z), Vector3(at.x, hh + 1.2, at.z), 1)
				if absf(hh - h) > 1.6 or not w.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					flat = false
					break
			if flat: mids.append(Vector3(q.x, h, q.z))
		var all := 0.0
		var hits := 0
		var hp := 0.0
		var secs := 25.0
		for m in mids:
			p.respawn(m + Vector3(0, 0.1, 7.0), 0.0)
			await L.wait(0.5)
			var gang := []
			for k in 4:
				var a := k * TAU / 4.0
				var kind: String = kinds[rng.randi() % kinds.size()] if not kinds.is_empty() else "trooper"
				var e := Enemy.create(kind, m + Vector3(sin(a) * 4.0, 5.0 if kind in ["hornet", "paperwing"] else 0.4, cos(a) * 4.0))
				e.aggro_range = 40.0
				w.add_child(e)
				gang.append(e)
				hp += e.max_hp
			var t := 0.0
			var turn := 0.0
			var hop := 1.0
			var way := "move_left"
			while t < secs:
				Game.health = Game.max_health
				var c := Vector3.ZERO
				var n := 0
				for e in gang:
					if is_instance_valid(e): c += e.global_position; n += 1
				if n == 0: break
				var to: Vector3 = (c / n - p.global_position) * Vector3(1, 0, 1)
				p.yaw = atan2(to.x, to.z) + PI
				turn -= 1.0 / 60.0
				hop -= 1.0 / 60.0
				if turn <= 0.0:
					turn = rng.randf_range(1.6, 3.6)
					Input.action_release(way)
					way = "move_left" if way == "move_right" else "move_right"
					Input.action_press(way)
				for k in [["move_forward", to.length() > 12.0], ["move_back", to.length() < 5.0]]:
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
					all += Game.max_health - Game.health
			for e in gang:
				if is_instance_valid(e): e.queue_free()
		for k in ["move_left", "move_right", "move_forward", "move_back", "jump"]: Input.action_release(k)
		var mins := maxf(mids.size(), 1) * secs / 60.0
		print("FOES %-9s level %2d  %4.1f hits a minute, %3d%% of his health a minute; four of them have %4d health, his blaster does %4.1f a shot; %d places, %s" % [id, Game.level, hits / mins,
			all / Game.max_health * 100.0 / mins, hp / maxf(mids.size(), 1), Game.weapon_damage("blaster", 9.0), mids.size(), count])
