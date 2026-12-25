extends RefCounted
## Does everybody turn to Jax when he comes up to them? Puts him by each person of CC_WORLD, on four sides, waits, and prints who is still looking elsewhere.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		w.player.set_physics_process(false)
		var n := 0
		var bad := 0
		NPC.speaker = null
		for q in L.get_tree().get_nodes_in_group("npc"):
			if not q.is_visible_in_tree() or q.model == null:
				continue
			n += 1
			var worst := 0.0
			for side in 4:
				var a := side * PI * 0.5 + 0.4
				w.player.global_position = q.global_position + Vector3(sin(a), 0, cos(a)) * 2.4
				await L.wait(1.3)
				if w.dialogue.active:
					await L.skip()
					await L.wait(1.3)
				var f: Vector3 = q.model.global_basis.z
				worst = maxf(worst, absf(angle_difference(atan2(f.x, f.z) + q.model._rig._watch.x, a)))
			if worst > 0.25:
				bad += 1
				print("FACING %s: %s is off by %d degrees" % [id, q.display_name, int(rad_to_deg(worst))])
		print("FACING %s: %d people, %d not looking at him" % [id, n, bad])
