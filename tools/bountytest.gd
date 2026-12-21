extends Node
var main
var t := 0.0
var step := 0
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
	var p = m.player
	match step:
		0:
			if t > 1.0:
				p.global_position = Vector3(-9.5, 2.5, -3.0)
				m.cam_rig.yaw = atan2(1.0, 4.5)
				step = 1; t = 0
		1:
			if t > 1.0:
				await shot("bounty.png")
				m.pearls = 1; m.sloops_sunk = 3
				m._read_bounty(); print("dialog: ", m.hud.dialog_pages if "dialog_pages" in m.hud else "")
				var g0 = m.glass
				m.sloops_sunk = 5
				m._read_bounty()
				print("claimed=%s glass %d->%d dye=%s" % [m.bounty_claimed, g0, m.glass, m.sail_dye])
				var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
				var data = JSON.parse_string(f.get_as_text())
				print("saved bounty=", data.get("bounty_claimed"), " dye=", data.get("sail_dye"))
				m.load_game() if m.has_method("load_game") else null
				print("after load dye=", m.sail_dye, " claimed=", m.bounty_claimed)
				m._dye_menu()
				step = 2; t = 0
		2:
			if t > 0.5:
				await shot("bounty_dye.png")
				get_tree().quit()
