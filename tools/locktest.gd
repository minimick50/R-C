extends Node
var main
var t := 0.0
var step := 0
var sb
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	var p = main.player
	match step:
		0:
			if t > 1.0:
				for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
				p.global_position = Vector3(-3, 2.2, 6)
				main.cam_rig.yaw = 0.0
				sb = main.spawn_enemy(Vector3(2, 2.5, 0), Vector3(2, 0, 0), 3.0, Color(0.6, 0.35, 0.9))
				step = 1
				t = 0
		1:
			if t > 0.5:
				tap("lock")
				step = 2
				t = 0
		2:
			if t > 0.2 and not has_meta("l"):
				set_meta("l", 1)
				print("locked on target: ", main.lock_target == sb)
				Input.action_press("move_right")
			if t > 2.0:
				Input.action_release("move_right")
				var to: Vector3 = sb.global_position - p.global_position
				to.y = 0
				var want := atan2(-to.x, -to.z)
				print("cam yaw error %.2f rad, facing dot %.2f, player moved to %s" % [absf(wrapf(main.cam_rig.yaw - want, -PI, PI)), p.facing.dot(to.normalized()), p.global_position])
				await RenderingServer.frame_post_draw
				if step != 2: return
				get_viewport().get_texture().get_image().save_png(SHOTS + "lockon.png")
				sb.die(false)
				step = 3
				t = 0
		3:
			if t > 0.3:
				print("after kill lock cleared: ", main.lock_target == null)
				tap("lock")
				step = 4
				t = 0
		4:
			if t > 0.2:
				print("lock with nobody around: ", main.lock_target)
				get_tree().quit()
