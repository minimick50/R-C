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
	if t > 1.0 and t < 1.1:
		main.player.global_position = Vector3(0, 3, 3)
		main._board_boat()
	if t > 1.8 and t < 2.2:
		main.boat.global_position = main.STACK_SPOTS[0] + Vector3(3, 0, 12)
		main.cam_rig.yaw = atan2(3, 12)
	if t > 3.0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/stack.png")
		get_tree().quit()
