extends Node
var main
var t := 0.0
var step := 0
var sb
var shots_taken := 0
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
					if e.global_position.distance_to(p.global_position) < 40: e.queue_free()
				p.facing = Vector3(0, 0, -1)
				sb = main.spawn_shellback(p.global_position + Vector3(0, 0.5, -7), p.global_position + Vector3(0, 0, -3), 9.0)
				step = 1
		1:
			if t > 2.0: main.cam_rig.yaw = 0.0
			if t > 1.6 and not has_meta("side"):
				set_meta("side", 1)
				p.global_position = sb.global_position + Vector3(-5, 0.3, 0)
				main.cam_rig.yaw = -PI / 2.0
				p.controls_enabled = false
				sb.timer = 99.0
				await get_tree().create_timer(0.3).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "shellback_side.png")
				p.controls_enabled = true
				sb.timer = 0.5
			if t > 2.2:
				# Sword at its front: should clang.
				p.global_position = sb.global_position + Vector3(0, 0, 1.8)
				p.facing = Vector3(0, 0, -1)
				sb.face = Vector3(0, 0, 1)
				var hp: int = sb.health
				sb.hit(Vector3(0, 0, -1), 1)
				print("front sword hit: hp %d -> %d" % [hp, sb.health])
				sb.hurt = 0.0
				Input.action_press("shield")
				p.global_position = sb.global_position + Vector3(0, 0, 6)
				step = 2
				t = 0.0
		2:
			main.cam_rig.yaw = 0.0
			if sb.mode == "charge" and shots_taken == 0:
				shots_taken = 1
				await get_tree().create_timer(0.2).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "shellback_charge.png")
			if sb.mode == "stunned":
				print("stunned by blocked charge; player hp=%d/%d" % [p.health, p.max_health])
				Input.action_release("shield")
				step = 3
				t = 0.0
			elif t > 8.0:
				print("FAIL no stun, mode=", sb.mode, " hp=", p.health); get_tree().quit()
		3:
			await RenderingServer.frame_post_draw
			if step != 3: return
			get_viewport().get_texture().get_image().save_png(SHOTS + "shellback_stun.png")
			step = 4
		4:
			# walk up and slash
			var to_s: Vector3 = sb.global_position - p.global_position
			to_s.y = 0
			if to_s.length() > 2.0:
				Input.action_press("move_forward")
				main.cam_rig.yaw = atan2(-to_s.x, -to_s.z)
			else:
				Input.action_release("move_forward")
				if p.attack_timer <= 0.05: tap("attack")
			if not is_instance_valid(sb) or sb.dead:
				print("shellback defeated at t=%.1f" % t)
				get_tree().quit()
			elif t > 6.0:
				print("FAIL not defeated, hp=", sb.health, " mode=", sb.mode); get_tree().quit()
