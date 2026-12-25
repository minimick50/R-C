extends RefCounted
# every page of the menu, one after another, on a game that is well under way (CC_SIZE="1280x720")
func run(L) -> void:
	var z := (OS.get_environment("CC_SIZE") if OS.get_environment("CC_SIZE") != "" else "1280x720").split("x")
	L.get_window().size = Vector2i(int(z[0]), int(z[1]))
	var w = await L.level("jubilee", {"wait": 2.0, "flags": ["jubilee_intro", "intro_done"]})
	await L.skip()
	Game.credits = 1240
	for q in ["blaster", "hammer", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost"]:
		Game.give_weapon(q)
	var m = w.menus
	for t in (OS.get_environment("CC_TABS").split(",") if OS.get_environment("CC_TABS") != "" else PackedStringArray(m.TABS.map(func(a): return a[0]) + ["shop"])):
		m.open(t)
		await L.wait(0.7)
		await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/t_%s.png" % [OS.get_environment("CC_SHOTS"), t])
	print("TABS done")
