extends RefCounted
func run(L) -> void:
	Game.new_game()
	var file := "jubilee__the_big_top__2_0"
	for f in DirAccess.get_files_at("@S@/saves"):
		if f.begins_with("jubilee__the_big_top__2"): file = f.get_basename()
	var g := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	g.store_string(FileAccess.get_file_as_string("@S@/saves/" + file + ".json")); g.close()
	Game.load_game(); Game.in_menu = false
	L.get_viewport().disable_3d = true
	L.get_tree().change_scene_to_file("res://scenes/jubilee.tscn")
	for i in 3: await L.get_tree().process_frame
	var w: Node = L.get_tree().current_scene; L.w = w; L.t.w = w
	await L.wait(4.0)
	await L.skip()
	var m = w.find_children("*", "", true, false).filter(func(n): return n is GameMenus)[0]
	for s in OS.get_environment("CC_SHAPES").split(","):
		var size := Vector2i(int(s.get_slice("x", 0)), int(s.get_slice("x", 1)))
		L.get_window().size = size
		await L.get_tree().process_frame
		await L.get_tree().process_frame
		var view: Rect2 = L.get_viewport().get_visible_rect()
		for page in ["hud", "pause", "journal", "map", "training", "rogues", "pastimes", "stamps", "settings", "shop", "contracts"]:
			if page != "hud":
				m.open(page)
			else:
				Game.say("Pip", "A line of talk over the picture, about as long as they get, to see where it sits.")
				Game.notify.emit("A notice about something that was found.", Color(0.6, 1.0, 0.7))
			await L.wait(0.5)
			var off := []
			for c in w.find_children("*", "Control", true, false) + m.find_children("*", "Control", true, false):
				if not c.is_visible_in_tree() or c.size.x < 2 or c.size.y < 2: continue
				var clip: Node = c.get_parent(); var scrolled := false
				while clip and clip != w:
					if clip is ScrollContainer: scrolled = true
					clip = clip.get_parent()
				var r: Rect2 = c.get_global_rect()
				if not scrolled and (r.position.x < -1 or r.position.y < -1 or r.end.x > view.size.x + 1 or r.end.y > view.size.y + 1) and (c is Label or c is Button or c is RichTextLabel):
					off.append("%s '%s' %s" % [c.get_class(), str(c.get("text")).left(24), r])
			if not off.is_empty(): print("SHAPE %s %s off the edge: %s" % [s, page, off.slice(0, 4)])
			for i in 2:
				await L.get_tree().process_frame
				await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/u_%s_%s.png" % [OS.get_environment("CC_SHOTS"), s, page])
			if page != "hud": m.close()
			await L.get_tree().process_frame
		print("SHAPE %s done, view %s" % [s, view.size])
