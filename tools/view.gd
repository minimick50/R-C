extends Node
## Dev-only: screenshot from a given spot. Args after "--": name x y z yaw [tod]
var main
var t := 0.0
var args: PackedStringArray
func _ready():
	args = OS.get_cmdline_user_args()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.controls_label.visible = false
	main.hud.banner_time = 0.0
	if args.size() > 5: main.tod = float(args[5])
	main.player.global_position = Vector3(float(args[1]), float(args[2]), float(args[3]))
	main.cam_rig.yaw = float(args[4])
	main.cam_rig.snap()
func _process(d):
	t += d
	main.hud.banner_time = 0.0
	main.hud.controls_label.modulate.a = 0.0
	if args.size() > 5: main.tod = float(args[5])
	if t > 2.0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/view_" + args[0] + ".png")
		get_tree().quit()
