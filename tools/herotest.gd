extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.2).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.player.global_position = Vector3(2, 2.5, 6)
	main.player.facing = Vector3(0, 0, 1)
	main.cam_rig.yaw = PI
	main.cam_rig.distance = 4.0
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/hero_front.png")
	main.player.facing = Vector3(1, 0, 0)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/hero_side.png")
	get_tree().quit()
