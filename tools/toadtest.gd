extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.player.global_position = Vector3(2.1, 2.5, 1.5)
	var cols := [Color(0.5, 0.8, 0.4), Color(0.95, 0.35, 0.15), Color(0.62, 0.35, 0.9)]
	var gs := []
	for i in 3:
		var g = main.spawn_enemy(Vector3(0.5 + i * 1.6, 3, -1), Vector3(0.5 + i * 1.6, 2, -1), 1.0, cols[i])
		gs.append(g)
	await get_tree().create_timer(0.8).timeout
	for i in 3:
		gs[i].set_physics_process(false)
		gs[i].face_dir = Vector3(0.3 * (i - 1), 0, 1).normalized()
		gs[i].visual.rotation.y = atan2(-gs[i].face_dir.x, -gs[i].face_dir.z)
	main.cam_rig.yaw = 0.0
	main.cam_rig.pitch = -0.3
	main.cam_rig.distance = 4.0
	main.player.visible = false
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/toads.png")
	get_tree().quit()
