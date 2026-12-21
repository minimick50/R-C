extends Node
var main
var t := 0.0
var stage := 0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.controls_label.modulate.a = 0.0
	main._board_boat()
	main.boat.global_position = Vector3(40, 0, 30)
	main.rain = 1.0; main.rain_target = 1.0; main.weather_timer = 999
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/" + n + ".png")
func _process(d):
	t += d
	main.hud.banner_time = 0
	if stage == 0 and t > 2.0:
		stage = 1; shot("rain")
		main.weather_timer = 0.0  # end rain -> rainbow
	if stage == 1 and t > 3.0:
		main.rain = 0.0
		var away = -Vector3(main.sun.global_transform.basis.z.x, 0, main.sun.global_transform.basis.z.z).normalized()
		main.cam_rig.yaw = atan2(-away.x, -away.z)
		main.cam_rig.idle_look = 0
	if stage == 1 and t > 12.0:
		stage = 2; shot("rainbow")
	if t > 13: get_tree().quit()
