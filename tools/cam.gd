extends Node
## Dev-only: a free camera shot. Args after "--": name tx ty tz yaw dist up [tod] [hide_player]
var main
var cam: Camera3D
var args: PackedStringArray
var t := 0.0
func _ready():
	args = OS.get_cmdline_user_args()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	if args.size() > 7: main.tod = float(args[7])
	var target := Vector3(float(args[1]), float(args[2]), float(args[3]))
	main.player.global_position = target + Vector3(0, 2, 0)
	cam = Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var yaw := float(args[4])
	cam.global_position = target + Vector3(sin(yaw), 0, cos(yaw)) * float(args[5]) + Vector3(0, float(args[6]), 0)
	cam.look_at(target)
	cam.make_current()
func _process(d):
	t += d
	main.hud.visible = false
	if args.size() > 7: main.tod = float(args[7])
	if args.size() > 8: main.player.visible = false
	if t > 2.5:
		set_process(false)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/cam_" + args[0] + ".png")
		get_tree().quit()
