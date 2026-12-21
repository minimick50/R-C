extends Node
var main
var t := 0.0
const Toon = preload("res://scripts/toon.gd")
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	var p = main.player
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
		p.global_position = Vector3(-4, 2.2, 4)
		main.cam_rig.yaw = 0.0
		main.cam_rig.pitch = -0.3
		main.cam_rig.snap()
	if t > 2.0 and not has_meta("b"):
		set_meta("b", 1)
		var cam: Vector3 = get_viewport().get_camera_3d().global_position
		var mid: Vector3 = cam.lerp(p.global_position + Vector3.UP, 0.45)
		Toon.add(main, Toon.box(Vector3(2.5, 2.5, 0.6)), Color(0.9, 0.4, 0.3), mid)
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/fade.png")
		get_tree().quit()
