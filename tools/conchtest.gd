extends Node
var main
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	var m = main
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		print("visited at start: ", m.visited)
		m.pearls = 1
		m._talk_captain()
		for i in 4: m.hud.dialog_input(true, 0)
		print("has_conch=", m.has_conch)
		m.player.global_position = Vector3(105, 3, -50)
	if t > 2.5 and not has_meta("b"):
		set_meta("b", 1)
		print("visited after walking on Breezy: ", m.visited)
		m.player.global_position = Vector3(0, 3, 3)
	if t > 3.2 and not has_meta("c"):
		set_meta("c", 1)
		m._board_boat()
	if t > 3.6 and not has_meta("d"):
		set_meta("d", 1)
		print("prompt: ", m.hud.prompt_label.text if "prompt_label" in m.hud else "?")
		tap("warp")
	if t > 3.9 and not has_meta("e"):
		set_meta("e", 1)
		print("conch options: ", m.hud.dialog_options)
		var idx: int = m.hud.dialog_options.find("Breezy Isle")
		m.hud.dialog_input(true, 0)
		m.hud.dialog_input(false, idx)
		m.hud.dialog_input(true, 0)
	if t > 4.8 and not has_meta("f"):
		set_meta("f", 1)
		print("boat now at %s (Breezy at (105,0,-50)), dist=%.1f" % [m.boat.global_position, Vector2(m.boat.global_position.x - 105, m.boat.global_position.z + 50).length()])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/conch.png")
		m.save_game()
		var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
		print("saved has_conch=%s visited=%s" % [s.has_conch, s.visited])
		get_tree().quit()
