extends Node
var main
var t := 0.0
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 0.5 and not has_meta("a"):
		set_meta("a", 1)
		main.tod = 0.97
		for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
		main.player.global_position = Vector3(2, 2.2, 6)
		main.cam_rig.yaw = 0.35
		main.cam_rig.pitch = -0.2
		main.cam_rig.snap()
	if t > 6.0:
		print("night=%.2f fireflies=%d emitting=%s" % [main.night, main.fireflies.size(), main.fireflies[0].emitting])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/night_ff.png")
		get_tree().quit()
