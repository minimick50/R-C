extends RefCounted
## Wakes every robot of a level in turn with Jax standing a dozen metres off, once in plain sight and once with something in between,
## and says which of them neither gets to him nor hits him. The others are held still meanwhile.
## Run through _look.gd (CC_TEST=script, CC_WORLD=...). One line per fault, starting AUDIT|.

const LIMIT := {"open": 480, "behind": 720}

func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 3.0, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			f._veil(false)
			f.set_process(false)
		await L.wait(3.0)
		var p: Player = w.player
		var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
		var all: Array = L.get_tree().get_nodes_in_group("enemy")
		for e in all:
			e.set_physics_process(false)
		Game.max_health = 100000.0
		var tally := {"open": [0, 0], "behind": [0, 0]}
		for e: Enemy in all:
			if not is_instance_valid(e) or e._dead or not e.is_visible_in_tree():
				continue
			var stands := _stands(space, e)
			if stands["open"] == Vector3.INF:
				print("AUDIT|%s|robot|%s|%s|nowhere round it is in plain sight" % [id, e.type, e.global_position.snapped(Vector3.ONE * 0.1)])
			var from := e.global_position
			for how in ["open", "behind"]:
				if stands[how] == Vector3.INF or not is_instance_valid(e) or e._dead:
					continue
				e.global_position = from
				e.velocity = Vector3.ZERO
				e.active = false
				e._state = "idle"
				if e.type == "boxer":              # waits, got up as a parcel, until somebody comes close
					e.active = true
					e._state = "chase"
				p.respawn(stands[how], 0.0)
				Game.health = 100000.0
				e.set_physics_process(true)
				var got := false
				var close := 99.0
				for i in LIMIT[how]:
					await L.get_tree().physics_frame
					if not is_instance_valid(e) or e._dead:
						got = true
						break
					var d := e.global_position.distance_to(p.global_position)
					close = minf(close, d)
					if Game.health < 99999.0 or d < 2.4 + e.hit_radius:
						got = true
						break
				if is_instance_valid(e):
					e.set_physics_process(false)
				tally[how][1] += 1
				if got:
					tally[how][0] += 1
				elif how == "open":
					print("AUDIT|%s|robot|%s|%s|never reached Jax at %s, closest %.1f m, stopped at %s, %s" % [id, e.type, from.snapped(Vector3.ONE * 0.1),
						stands[how].snapped(Vector3.ONE * 0.1), close, e.global_position.snapped(Vector3.ONE * 0.1), e._state])
				if is_instance_valid(e):
					e.global_position = from
			await L.get_tree().physics_frame
		print("AUDITED %s robots: in plain sight %d of %d got to him, round something %d of %d" % [id, tally["open"][0], tally["open"][1],
			tally["behind"][0], tally["behind"][1]])

func _stands(space: PhysicsDirectSpaceState3D, e: Enemy) -> Dictionary:
	var out := {"open": Vector3.INF, "behind": Vector3.INF}
	var eye := e.global_position + Vector3.UP * 1.2
	var spin := absi(hash(e.global_position)) % 16
	for r: float in [11.0, 14.0, 8.0]:
		for i in 16:
			var at := e.global_position + Vector3.RIGHT.rotated(Vector3.UP, (i + spin) * TAU / 16.0) * r
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at - Vector3.UP * 5.0, 1))
			if hit.is_empty() or hit["normal"].y < 0.8:
				continue
			var stand: Vector3 = hit["position"]
			if absf(stand.y - Terrain.height_at(stand.x, stand.z)) > 0.6 or Terrain.water_level > stand.y - 0.2:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			var c := CapsuleShape3D.new()
			c.radius = 0.45
			c.height = 1.5
			q.shape = c
			q.transform.origin = stand + Vector3.UP * 1.1
			q.collision_mask = 1
			if not space.intersect_shape(q, 1).is_empty():
				continue
			# In plain sight means a way wide enough for it, not only a crack to look through
			var side := (stand - eye).cross(Vector3.UP).normalized() * (e.hit_radius + 0.2)
			var clear := true
			for s: Vector3 in [Vector3.ZERO, side, -side]:
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye + s - Vector3.UP * 0.6, stand + s + Vector3.UP * 0.9, 1)).is_empty():
					clear = false
			var how := "open" if clear else "behind"
			if out[how] == Vector3.INF:
				out[how] = stand
		if out["open"] != Vector3.INF and out["behind"] != Vector3.INF:
			break
	return out
