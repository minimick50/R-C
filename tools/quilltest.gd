extends Node
var main
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	var m = main
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		m.player.global_position = Vector3(30, 3, 150)
	if t > 2.0 and not has_meta("b"):
		set_meta("b", 1)
		var q = 0
		for n in m.get_children():
			if n is Node3D and "style" in n and n.style == "scholar": q += 1; print("quill at ", n.global_position)
		print("scholars: ", q)
		m.player.global_position = Vector3(30, 2.2, 146)
		pass
		m._talk_quill()
		print("dialog: ", m.hud.dialog_pages if "dialog_pages" in m.hud else "?")
		for i in 4: m.hud.dialog_input(true, 0)
	if t > 3.0 and not has_meta("c"):
		set_meta("c", 1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/quill.png")
		for n in m.CHART_ISLES: if not m.visited.has(n): m.visited.append(n)
		var g = m.glass
		var c0 = m.completion()
		m._talk_quill()
		for i in 4: m.hud.dialog_input(true, 0)
		print("glass +%d paid=%s completion %.3f -> %.3f" % [m.glass - g, m.quill_paid, c0, m.completion()])
		var g2 = m.glass
		m._talk_quill()
		for i in 4: m.hud.dialog_input(true, 0)
		print("second talk glass +%d" % (m.glass - g2))
		var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
		print("saved quill_paid=", s.quill_paid)
		print(m.progress_text())
		get_tree().quit()
