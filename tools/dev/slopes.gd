extends RefCounted
## Jax and others on slopes of 0, 15, 25 and 35 degrees and across a step, standing and running: how far each sole is from the ground under it
func run(L) -> void:
	L.get_window().size = Vector2i(1500, 620)
	var s = await L.arena(Vector3(0, 0, 60))
	L.hide_ui()
	var pics := OS.get_environment("CC_PICS") != ""
	var all := []
	var i := 0
	for deg: float in [0.0, 15.0, 25.0, 35.0, 99.0]:
		for who in ["hero", "Bo"]:
			var x := -5.6 + i * 1.25
			var b := StaticBody3D.new()
			s.add_child(b)
			b.position = Vector3(x, 1.0, 0)
			var m: Vector3 = Vector3(1.15, 0.4, 3.0)
			if deg == 99.0:
				Build.collider_box(b, m, Vector3(0, -0.2, -1.5))
				Build.box(b, m, Build.mat(Color(0.6, 0.6, 0.65), 0.8), Vector3(0, -0.2, -1.5))
				Build.collider_box(b, m, Vector3(0, -0.42, 1.5))
				Build.box(b, m, Build.mat(Color(0.6, 0.6, 0.65), 0.8), Vector3(0, -0.42, 1.5))
			else:
				b.rotation.x = deg_to_rad(deg) * (1 if i % 4 < 2 else -1)
				Build.collider_box(b, m, Vector3(0, -0.2, 0))
				Build.box(b, m, Build.mat(Color(0.6, 0.6, 0.65), 0.8), Vector3(0, -0.2, 0))
			var h := Humanoid.new()
			s.add_child(h)
			h.build({"hero": true} if who == "hero" else Cast.style(who, {}))
			h.position = Vector3(x, 1.0, 0.0)
			h.rotation.y = 0.0 if deg != 99.0 else PI
			h.set("plants", OS.get_environment("CC_OFF") == "")
			all.append([h, who, deg])
			i += 1
	await L.wait(1.5)
	for speed: float in [0.0, 1.4, 7.0]:
		for q in all: q[0].speed = speed
		await L.wait(0.8)
		var worst := all.map(func(_q): return [0.0, 0.0, 0.0])
		for k in 60:
			await L.get_tree().physics_frame
			var space = s.get_world_3d().direct_space_state
			for j in all.size():
				var h: Humanoid = all[j][0]
				var sk: Skeleton3D = h._rig.skel
				for f in ["foot_l", "foot_r"]:
					var b: int = sk.find_bone(f)
					var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(b).origin
					var rest: float = (sk.global_transform.basis * sk.get_bone_global_rest(b).origin).y
					var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at - Vector3.UP * 2.0, 1))
					if hit.is_empty(): continue
					var gap: float = at.y - hit["position"].y - rest
					worst[j][0] = minf(worst[j][0], gap)
					worst[j][1] = maxf(worst[j][1], gap)
		print("SLOPE at %.1f m/s: " % speed + "  ".join(range(all.size()).map(func(j): return "%s %d: %+.2f/%+.2f" % [all[j][1], all[j][2], worst[j][0], worst[j][1]])))
		if pics:
			await L.cam("slope_%d" % int(speed), Vector3(6.5, 2.6, 7.0), Vector3(-0.2, 1.7, 0), 48.0)
