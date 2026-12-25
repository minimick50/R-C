extends RefCounted
## What a pilot sees of the enemy: a simple pilot flies the legs in CC_LEGS, and four times a second the raider nearest the crosshair is
## measured, in pixels on a screen 1080 high. Prints how the sizes and distances are spread.
func run(L) -> void:
	Game.new_game()
	Game.in_menu = false
	var tree: SceneTree = L.get_tree()
	for leg in OS.get_environment("CC_LEGS").split(","):
		Game.flags["flight_leg"] = leg
		tree.change_scene_to_file("res://scenes/flight.tscn")
		await tree.create_timer(0.4).timeout
		var w = tree.current_scene
		L.w = w
		L.get_viewport().disable_3d = true
		var t := 0.0
		var next := 0.0
		var tall := []
		var far := []
		var none := 0
		while w.state in ["intro", "fly", "dead"] and t < 150.0:
			await tree.process_frame
			var d: float = w.get_process_delta_time()
			t += d
			if w.state != "fly":
				continue
			fly(w, d)
			next -= d
			if next > 0.0:
				continue
			next = 0.25
			var best = null
			var most := 0.9
			for q in w.foes:
				var off: float = w.aim_dir().dot((q.global_position - w.ship_pos()).normalized())
				if q.awake and off > most:
					most = off
					best = q
			if best == null:
				none += 1 if w.foes.any(func(q): return q.awake) else 0
				continue
			var from: Vector3 = L.get_viewport().get_camera_3d().global_position
			var away: float = best.global_position.distance_to(from)
			far.append(away)
			tall.append(best.size() / away / tan(deg_to_rad(L.get_viewport().get_camera_3d().fov * 0.5)) * 1080.0)
		for a in ["sprint", "fire"]: Input.action_release(a)
		tall.sort()
		far.sort()
		if tall.size() > 4:
			var at := func(l: Array, u: float) -> float: return l[int(u * (l.size() - 1))]
			print("DOGFIGHT %s %.0f s: in front %d times, not in front %d; pixels tall: a tenth under %.0f, half under %.0f, a tenth over %.0f; metres off: %.0f, %.0f, %.0f" % [leg, t, tall.size(), none,
				at.call(tall, 0.1), at.call(tall, 0.5), at.call(tall, 0.9), at.call(far, 0.1), at.call(far, 0.5), at.call(far, 0.9)])

func fly(w, d: float) -> void:
	var here: Vector3 = w.ship_pos()
	var aim := Vector3.INF
	var bd := 1e9
	for f in w.foes:
		var q: float = f.global_position.distance_to(here)
		if (f.awake or w.stage.get("do", "") == "wave") and q < bd:
			bd = q; aim = w.lead_point(f.global_position, f.vel)
	var doing: String = w.stage.get("do", "")
	if doing in ["reach", "gate"] or doing in ["collect", "locks", "strike"] and bd > 260.0:
		aim = w.goal.global_position
		bd = here.distance_to(aim)
	if aim == Vector3.INF:
		aim = here + w.forward() * 100.0
	var r: int = w.rock_near(here + w.vel * 0.8, 16.0)
	if r >= 0:
		aim = here + (here + w.vel * 0.8 - w.rock_pos[r]).normalized() * 100.0 + w.forward() * 40.0
	var l: Vector3 = Transform3D(w.look, here).affine_inverse() * aim
	var want := Vector2(l.x, l.y).limit_length(1.0) if l.z > 0.0 else Vector2(atan2(l.x, -l.z), atan2(l.y, -l.z)) * 2.4
	w.stick = want.limit_length(1.0)
	if bd > 500.0: Input.action_press("sprint")
	else: Input.action_release("sprint")
	if doing != "talk" and doing != "reach": Input.action_press("fire")
