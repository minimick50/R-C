extends Node
var main
var out := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var t := 0.0
var i := 0
var plan := [[0.74, "dusk"], [0.95, "night"], [0.5, "storm"]]
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.player.global_position = Vector3(-2, 2.5, 12)
	main.cam_rig.yaw = 0.3
	main.cam_rig.pitch = -0.15
	main.cam_rig.snap()
func _process(d):
	t += d
	if i < plan.size():
		main.tod = plan[i][0]
		if plan[i][1] == "storm" and not main.storm_spawned:
			main.pearls = 3
			main._spawn_storm_isle()
			main.player.global_position = main.STORM_CENTER + Vector3(0, 3, 40)
			main.cam_rig.snap()
	if t > 2.0:
		t = 0.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "atmo_" + plan[i][1] + ".png")
		i += 1
		if i >= plan.size(): get_tree().quit()
