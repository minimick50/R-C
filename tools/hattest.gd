extends Node
var main
var t := 0.0
var step := 0
var i := 0
const HATS := ["Straw Hat", "Sailor Cap", "Tricorn", "Gale Crown"]
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func close():
	for k in 8:
		if main.hud.dialog_panel.visible: main.hud.dialog_input(true, 0)
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				m.glass = 300
				m._hat_menu()
				print("menu shown=", m.hud.dialog_panel.visible)
				close()
				m._hat_pick(0, [["buy", "Straw Hat"]])
				m._hat_pick(0, [["buy", "Sailor Cap"]])
				print("owned=%s hat=%s glass=%d" % [m.hats_owned, m.hat, m.glass])
				m._hat_pick(0, [["use", "Tricorn"]])
				print("locked tricorn -> hat=%s" % m.hat)
				m.flagship_beaten = true; m.golden = true
				p.global_position = Vector3(2, 2.2, 6)
				step = 1; t = 0
		1:
			m.cam_rig.yaw = PI
			m.player.facing = Vector3(0, 0, 1)
			if t > 0.6:
				m.hat = HATS[i]; m.apply_hat()
				step = 2; t = 0
		2:
			m.cam_rig.yaw = PI
			if t > 0.4:
				await shot("hat_%d.png" % i)
				i += 1
				if i < HATS.size(): step = 1; t = 0
				else:
					m.save_game()
					var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
					print("saved hat=%s owned=%s" % [data.hat, data.hats_owned])
					get_tree().quit()
