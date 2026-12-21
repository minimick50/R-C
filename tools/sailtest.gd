extends Node
var main
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/sail_"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func tap(a):
	Input.action_press(a)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(a)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	main._board_boat()
	var b = main.boat
	b.global_position = Vector3(700, 0, 700)
	var wa: float = main.wind_angle
	print("wind ", main.wind_dir, " anchored ", b.anchored)
	for label in [["run", 0.0], ["broad", 0.8], ["beam", PI / 2], ["close", 2.2], ["irons", PI]]:
		# heading h means forward = (-sin h, 0, -cos h); wind_dir = (sin wa, 0, cos wa)
		b.heading = wa + PI + label[1]
		b.global_position = Vector3(700, 0, 700)
		b.speed = 0.0
		await tap("move_forward")
		await tap("move_forward")
		await get_tree().create_timer(9.0).timeout
		print(label[0], ": pos=", snappedf(b.point_of_sail(), 0.01), " speed=", snappedf(b.speed, 0.1), " level=", b.sail_level, " anchored=", b.anchored)
		if label[0] == "beam":
			main.cam_rig.yaw = b.heading + 0.9
			await get_tree().create_timer(0.8).timeout
			await shot("beam")
		await tap("move_back")
		await tap("move_back")
	await tap("anchor")
	await get_tree().create_timer(3.0).timeout
	print("after anchor speed=", snappedf(b.speed, 0.1), " anchored=", b.anchored)
	main.cam_rig.yaw = b.heading + 2.6
	main.tod = 0.9
	await get_tree().create_timer(1.0).timeout
	await shot("night")
	get_tree().quit()
