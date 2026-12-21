extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(20.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.player.global_position = Vector3(-2, 2.5, 6)
	var p = main.spawn_pickup("pearl", 1, Vector3(-2, 3.3, 2.5))
	main.tod = 0.02
	main.cam_rig.distance = 10.0
	main.player.global_position = Vector3(2, 2.5, 8)
	main.cam_rig.yaw = 0.0
	main.cam_rig.pitch = -0.1
	
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/night.png")
	get_tree().quit()
