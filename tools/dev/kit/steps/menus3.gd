extends RefCounted
func run(L) -> void:
	var w = await L.level("jubilee", {"wait": 3.0, "flags": ["jubilee_intro", "intro_done"]})
	await L.skip()
	var lines = JSON.parse_string(FileAccess.get_file_as_string("@S@/lines.json"))
	var d = w.dialogue
	var worst := 0.0
	var view: Rect2 = L.get_viewport().get_visible_rect()
	var out := 0
	for l in (lines if DisplayServer.get_name() == "headless" else []):
		d.start([[l[1], l[2]]])
		await L.get_tree().process_frame
		var r: Rect2 = d.find_children("*", "PanelContainer", true, false)[0].get_global_rect()
		worst = maxf(worst, r.size.y)
		if not view.encloses(r): out += 1
		d._lines = []; d._end()
	print("BOX %d lines, tallest %.0f, off the screen %d, screen %s" % [lines.size(), worst, out, view.size])
	var opts := []
	for k in ["Jubilee", "Farthing", "Vesper", "Verdance", "Seren", "Meridian", "Kaldra", "Oriel", "Embrys", "Solenne", "Tessaly", "Port Halcyon"]: opts.append(["Fly to %s." % k, func(): pass])
	opts.append(["Not yet.", func(): pass])
	d.start([["Pip", lines[0][2]], w._choice(opts)])
	await L.wait(0.3)
	d._index = 1; d._show_current()
	await L.wait(0.5)
	print("BOX choices ", d.find_children("*", "PanelContainer", true, false)[0].get_global_rect())
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	L.get_viewport().get_texture().get_image().save_png(OS.get_environment("CC_SHOTS") + "/m_choice.png")
	d._lines = []; d._end()
	var m = w.find_children("*", "", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("menus.gd"))[0]
	m.open("pause")
	await L.wait(0.6)
	await RenderingServer.frame_post_draw
	L.get_viewport().get_texture().get_image().save_png(OS.get_environment("CC_SHOTS") + "/m_pause.png")
