extends Node
var main
var t := 0.0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func _process(d):
	t += d
	var m = main
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		m.glass = 100
		m._talk_shop()
		print("shop options: ", m.hud.dialog_options)
		var idx = m.hud.dialog_options.find("Sail dyes...")
		m.hud.dialog_input(true, 0)
		m.hud.dialog_input(false, idx)
		m.hud.dialog_input(true, 0)
	if t > 1.3 and not has_meta("b"):
		set_meta("b", 1)
		print("dye options: ", m.hud.dialog_options)
		var idx = m.hud.dialog_options.find("Royal dye  (40 sea glass)")
		m.hud.dialog_input(true, 0)
		m.hud.dialog_input(false, idx)
		m.hud.dialog_input(true, 0)
	if t > 1.8 and not has_meta("c"):
		set_meta("c", 1)
		print("glass=%d dyes=%s current=%s" % [m.glass, m.sail_dyes, m.sail_dye])
		m.player.global_position = Vector3(27, 2, 2.6)
		m._board_boat()
		m.cam_rig.yaw = PI * 0.6
	if t > 2.8 and not has_meta("e"):
		set_meta("e", 1)
		shot("dye_royal.png")
		var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
		print("saved dyes=%s dye=%s" % [s.sail_dyes, s.sail_dye])
		get_tree().quit()
