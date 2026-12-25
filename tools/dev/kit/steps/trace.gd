extends RefCounted
func run(L) -> void:
	for file in OS.get_environment("CC_FILES").split(","):
		Game.new_game()
		var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
		f.store_string(FileAccess.get_file_as_string("@S@/saves/" + file + ".json")); f.close()
		Game.load_game(); Game.in_menu = false
		var at := Game.player_position
		L.get_tree().change_scene_to_file("res://scenes/%s.tscn" % file.get_slice("__", 0))
		for i in 3: await L.get_tree().process_frame
		var w: Node = L.get_tree().current_scene; L.w = w; L.t.w = w
		print("TRACE %s saved %s ship %s" % [file, at, w.markers["ship_hatch"].global_position])
		for i in 360:
			await L.get_tree().physics_frame
			if i in [0, 1, 2, 5, 10, 20, 40, 60, 80, 100, 140, 200, 280, 359]:
				print("TRACE  f%d %s vel %s floor %s controls %s talk %s hp %.0f" % [i, w.player.global_position.snapped(Vector3.ONE * 0.1), w.player.velocity.snapped(Vector3.ONE * 0.1), w.player.is_on_floor(), w.player.controls_enabled, w.dialogue.active, Game.health])
			if w.dialogue.active and i == 100: await L.skip()
