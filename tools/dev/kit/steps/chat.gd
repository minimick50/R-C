extends RefCounted
## A real conversation as it is seen, a picture for every line: CC_WORLD, CC_CHAT the key of somebody in the world's `npcs`, CC_LINES how many lines
## (4), CC_ANGLE where Jax stands, in degrees round them from the front (0).
func run(L) -> void:
	L.get_window().size = Vector2i(1280, 720)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.5, "hud": true, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	for who in OS.get_environment("CC_CHAT").split(","):
		var n = w.npcs[who]
		var turn := deg_to_rad(float(OS.get_environment("CC_ANGLE")))
		var f: Vector3 = Basis(Vector3.UP, n._base_yaw + turn) * Vector3(0, 0, 1)
		w.player.global_position = n.global_position + f * 2.3 + Vector3.UP * 0.2
		w.player._facing = atan2(-f.x, -f.z)
		w.player.yaw = atan2(f.x, f.z)
		await L.wait(0.8)
		var t0 := Time.get_ticks_usec()
		n.interact_point.interact()
		print("CHAT opens in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		var d = w.dialogue
		print("CHAT ", who, " active ", d.active)
		for i in int(OS.get_environment("CC_LINES")) if OS.get_environment("CC_LINES") else 4:
			if not d.active or d._choosing:
				break
			await L.wait(1.1)
			var c = L.get_viewport().get_camera_3d()
			print("CHAT line %d %s: %s" % [i, d.speaker_label.text, "own camera" if c is TalkCam else "the usual view"])
			await L.grab("%s_%d" % [who, i])
			d._index += 1
			d._show_current()
		await L.skip()
		await L.wait(0.8)
		print("CHAT over: ", "the usual view again" if L.get_viewport().get_camera_3d() == w.player.camera else "NOT GIVEN BACK")
