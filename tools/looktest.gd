extends Node
var main
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/look_"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.5).timeout
	main.player.global_position = Vector3(4, 2.5, 9)
	main.cam_rig.yaw = 0.3
	main.hud.show_message("Welcome aboard, sailor!", 3.0)
	await get_tree().create_timer(1.0).timeout
	await shot("isle")
	main._board_boat()
	await get_tree().create_timer(0.3).timeout
	main.boat.global_position = Vector3(30, 0, 25)
	main.cam_rig.yaw = 2.4
	await get_tree().create_timer(1.5).timeout
	await shot("sea")
	main._leave_boat()
	main.player.global_position = Vector3(10, 2.5, -1)
	await get_tree().create_timer(0.8).timeout
	main.open_dialog("Captain Brine", ["Ahoy there! The sea's been restless since the storms rolled in."])
	await get_tree().create_timer(1.2).timeout
	await shot("dialog")
	get_tree().quit()
