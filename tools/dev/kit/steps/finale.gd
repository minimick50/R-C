extends RefCounted
## The pages at the end of the game, one picture each (CC_PAGES, all)
func run(L) -> void:
	L.get_window().size = Vector2i(1280, 720)
	L.get_viewport().disable_3d = true
	Game.in_menu = false
	UI.setup()
	var im := Image.load_from_file(OS.get_environment("CC_PHOTO"))
	var f := Finale.play(L.get_tree().root, ImageTexture.create_from_image(im) if im else null)
	await L.get_tree().process_frame
	for page in 15:
		while f._at < page: f._next()
		var stop := 2.4 if page < 14 else 4.6
		while f._t < stop: await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/p_%02d.png" % [OS.get_environment("CC_SHOTS"), page])
	print("PAGES done")
