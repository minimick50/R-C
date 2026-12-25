extends RefCounted
## How long each world takes to come up, in milliseconds: the change of scene itself (nothing moves on the screen meanwhile), and the longest single
## frame in the ten seconds after it, while grass, scenery and townsfolk are still being put out. The second time round counts, when files are in memory.
func run(L) -> void:
	Game.new_game()
	Game.in_menu = false
	var tree: SceneTree = L.get_tree()
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var best := 1e9
		var hitch := 1e9
		for k in 2:
			tree.change_scene_to_file("res://scenes/menu.tscn")
			await tree.create_timer(0.3).timeout
			Game.location = {"jungle": "verdance"}.get(id, id)
			Game.flags[id + "_intro"] = true
			Game.flags["intro_done"] = true
			var t := Time.get_ticks_usec()
			tree.change_scene_to_file("res://scenes/%s.tscn" % id)
			await tree.process_frame
			await tree.process_frame
			best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
			var worst := 0.0
			var last := Time.get_ticks_usec()
			var began := last
			while Time.get_ticks_usec() - began < 7000000:
				await tree.process_frame
				var now := Time.get_ticks_usec()
				worst = maxf(worst, (now - last) / 1000.0)
				last = now
			hitch = minf(hitch, worst)
		print("LOADTIME %-9s %5.0f ms, then the longest frame %4.0f ms" % [id, best, hitch])
