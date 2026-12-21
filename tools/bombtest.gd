extends Node
var main
var t := 0.0
var step := 0
var sb
var g0 := 0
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
				for e in get_tree().get_nodes_in_group("enemies"):
					e.queue_free()
				main.has_bombs = true
				main.bombs = 10
				p.global_position = Vector3(0, 2.2, -5.5)
				main.cam_rig.yaw = 0.0
				p.facing = Vector3(0, 0, -1)
				step = 1
				t = 0
		1:
			main.cam_rig.yaw = 0.0
			if t > 0.6:
				var rocks = get_tree().get_nodes_in_group("bombable")
				print("bombable rocks: ", rocks.size())
				rocks[0].hit(Vector3.FORWARD, 1) if false else null
				for r in rocks:
					if r.rock_id == "home":
						r.hit(Vector3.FORWARD, 1)
				print("after sword: broken=", main.rocks_broken, " msg=", main.hud.message_label.text if "message_label" in main.hud else "")
				tap("bomb")
				step = 2
				t = 0
		2:
			main.cam_rig.yaw = 0.0
			if t > 1.2 and not has_meta("shot"):
				set_meta("shot", 1)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "bomb_boom.png")
			if t > 3.2:
				print("after bomb: broken=%s bombs=%d hp=%d/%d" % [main.rocks_broken, main.bombs, p.health, p.max_health])
				g0 = main.glass
				p.global_position = Vector3(0, 2.2, -8.6)
				step = 3
				t = 0
		3:
			main.cam_rig.yaw = 0.0
			if t > 0.4 and not has_meta("opened"):
				set_meta("opened", 1)
				print("prompt at chest: ", main.hud.prompt_label.text if "prompt_label" in main.hud else "?")
				tap("interact")
			if t > 2.5:
				await RenderingServer.frame_post_draw
				if step != 3: return
				get_viewport().get_texture().get_image().save_png(SHOTS + "bomb_chest.png")
				print("glass gained from chest: ", main.glass - g0)
				# Bomb a shellback head-on.
				p.global_position = Vector3(-4, 2.2, 6)
				sb = main.spawn_shellback(Vector3(-4, 2.5, 1.5), Vector3(-4, 0, 1.5), 6.0)
				step = 4
				t = 0
		4:
			main.cam_rig.yaw = 0.0
			if t > 0.5 and not has_meta("b2"):
				set_meta("b2", 1)
				sb.face = Vector3(0, 0, 1)
				sb.timer = 99.0
				tap("bomb")
			if t > 3.3:
				print("sb pos ", sb.global_position if is_instance_valid(sb) else Vector3.ZERO, " shellback hp after front bomb: ", sb.health if is_instance_valid(sb) else "dead", " player hp=", p.health)
				main.save_game()
				var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved: has_bombs=%s bombs=%s rocks=%s" % [s.has_bombs, s.bombs, s.rocks_broken])
				get_tree().quit()
