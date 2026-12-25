extends RefCounted
## Flies a leg with a simple pilot and takes a picture every so often. CC_WORLD=leg  CC_AT="6,9,…" seconds of flight  CC_STAGE=n to skip ahead
func run(L) -> void:
	Game.new_game(); Game.in_menu = false
	var tree: SceneTree = L.get_tree()
	for leg in OS.get_environment("CC_WORLD").split(","):
		Game.flags["flight_leg"] = leg
		tree.change_scene_to_file("res://scenes/flight.tscn")
		await tree.create_timer(0.4).timeout
		var w = tree.current_scene
		L.w = w
		var vp: Viewport = L.get_viewport()
		var skip := int(OS.get_environment("CC_STAGE"))
		var times := OS.get_environment("CC_AT").split(",")
		var t := 0.0
		var k := 0
		L.smooth()
		vp.disable_3d = true
		while k < times.size():
			await tree.process_frame
			var d: float = w.get_process_delta_time()
			t += d
			if w.state == "fly" and skip > 0:
				while skip > 0 and w.stage_i < w.data["stages"].size() - 1:
					skip -= 1
					w._speech.clear()
					for f in w.foes: f.queue_free()
					w.foes.clear()
					w._stage_done() if w.has_method("_stage_done") else null
			if w.state == "fly":
				fly(w, d)
			if t >= float(times[k]):
				vp.disable_3d = false
				await tree.process_frame
				await RenderingServer.frame_post_draw
				await tree.process_frame
				await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_png("%s/f_%s_%02d.png" % [OS.get_environment("CC_SHOTS"), leg, k])
				vp.disable_3d = true
				k += 1
				print("FILM %s %s state %s stage %d foes %d speed %d hull %d" % [leg, times[k - 1], w.state, w.stage_i, w.foes.size(), int(w.speed), int(w.hull)])
		for a in ["sprint", "fire"]: Input.action_release(a)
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
