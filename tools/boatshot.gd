extends Node
## Dev-only: the player's boat under sail with a Redsail sloop alongside.
var main
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	var tag: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "x"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	main.boat.global_position = Vector3(60, 0, 210)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	main.boat.anchored = false
	main.boat.set_sail_level(2)
	var s = main.SloopScript.new()
	s.main = main
	s.position = Vector3(75, 0, 195)
	main.add_child(s)
	await get_tree().create_timer(6.0).timeout
	print("speed=", main.boat.speed)
	main.cam_rig.distance = 11.0
	main.cam_rig.pitch = -0.18
	main.cam_rig.yaw = main.boat.heading + 2.4
	main.cam_rig.snap()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "boat_" + tag + ".png")
	get_tree().quit()
