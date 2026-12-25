extends RefCounted
## Does an extra land ever get the title of a place in the old one? Jax stands in many spots of the frontier of every CC_WORLD, and the level says which area it thinks that is.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var f = Frontier.here
		if f == null or not w.has_method("_check_area"):
			print("TITLES %s: nothing to ask" % id)
			continue
		w.set_process(false)
		w.player.set_physics_process(false)
		var wrong := {}
		var n := 0
		for a in range(-100, 101, 10):
			for b in range(-100, 101, 10):
				w.player.global_position = f.at(a, b, 0.4)
				if not Frontier.inside(w.player.global_position.x, w.player.global_position.z): continue
				w._area = ""
				w._check_area()
				n += 1
				if not w._area in ["", "beyond"]: wrong[w._area] = wrong.get(w._area, 0) + 1
		print("TITLES %s: %d places, wrong ones %s" % [id, n, wrong])
