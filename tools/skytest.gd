extends Node
var main
var t := 0.0
var step := 0
var leg := 0
var sky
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
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n + ".png")
func _physics_process(d):
	t += d
	var p = main.player
	sky = main.sky
	match step:
		0:
			if t > 1.0:
				main.has_glider = true
				for e in get_tree().get_nodes_in_group("enemies"):
					if e != sky.hawk: e.queue_free()
				p.global_position = sky.BASE + Vector3(0, 2.3, 0)
				main.cam_rig.yaw = 0.0
				main.cam_rig.snap()
				leg = 0
				step = 1
				t = 0
		1:
			# Ride the vent; once above the next isle's height + 3, glide toward it.
			p.health = p.max_health
			var target: Vector3 = sky.ISLES[leg].c
			if p.global_position.y > target.y + 3.0 or has_meta("gliding"):
				set_meta("gliding", 1)
				Input.action_press("jump")
				var to: Vector3 = target - p.global_position
				to.y = 0
				main.cam_rig.yaw = atan2(-to.x, -to.z)
				Input.action_press("move_forward")
			if leg == 0 and t > 2.0 and not has_meta("s0"):
				set_meta("s0", 1)
				shot("sky_ride")
			if p.is_on_floor() and has_meta("gliding") and absf(p.global_position.y - target.y) < 1.5:
				Input.action_release("jump")
				Input.action_release("move_forward")
				remove_meta("gliding")
				print("leg %d: landed on sky isle %d at %s (t=%.1f)" % [leg, leg, p.global_position, t])
				leg += 1
				if leg >= sky.ISLES.size():
					step = 2
					t = 0
				else:
					# walk to the next vent on this isle
					var vents = [sky.ISLES[0].c + Vector3(-1.5, 0, -2.0), sky.ISLES[1].c + Vector3(2.0, 0, -2.5)]
					p.global_position = vents[leg - 1] + Vector3(0, 0.5, 0)
					t = 0
			elif p.global_position.y < 5.0 and t > 3.0:
				print("FELL on leg %d, pos=%s" % [leg, p.global_position]); get_tree().quit()
			elif t > 25:
				print("TIMEOUT leg %d pos=%s" % [leg, p.global_position]); get_tree().quit()
		2:
			if t > 0.4 and not has_meta("s1"):
				set_meta("s1", 1)
				shot("sky_top")
			if t > 1.5:
				var h = sky.hawk
				print("hawk active=%s hp=%d" % [h.active, h.health])
				main.set_lock(h)
				Input.action_press("shield")
				step = 3
				t = 0
		3:
			var h = sky.hawk
			p.health = maxi(p.health, 4)
			if not is_instance_valid(h) or h.dead:
				Input.action_release("shield")
				print("hawk defeated at t=%.1f sky_cleared=%s glass=%d" % [t, main.sky_cleared, main.glass])
				step = 4
				t = 0
				return
			if h.mode == "stunned":
				if not has_meta("stun_seen"):
					set_meta("stun_seen", 1)
					print("hawk stunned by shield block, hp=%d" % h.health)
					shot("sky_stun")
				Input.action_release("shield")
				var to: Vector3 = h.global_position - p.global_position
				to.y = 0
				if to.length() > 2.6:
					p.velocity.x = to.normalized().x * 7.0
					p.velocity.z = to.normalized().z * 7.0
				elif p.attack_timer <= 0.05:
					tap("attack")
			else:
				Input.action_press("shield")
				if main.lock_target == null and h.active: main.set_lock(h)
			if h.health < 24 and not has_meta("dmg_seen"):
				set_meta("dmg_seen", 1)
				print("first damage on hawk at t=%.1f mode=%s hp=%d" % [t, h.mode, h.health])
			if t > 120:
				print("TIMEOUT boss hp=%d mode=%s" % [h.health, h.mode]); get_tree().quit()
		4:
			if t > 1.0 and not has_meta("s2"):
				set_meta("s2", 1)
				shot("sky_win")
				var top: Vector3 = sky.ISLES[2].c
				p.global_position = top + Vector3(0, 1.0, -3.2)
			if t > 1.6 and not has_meta("open"):
				set_meta("open", 1)
				tap("interact")
			if t > 3.5 and not has_meta("exit"):
				set_meta("exit", 1)
				print("max hp after chest: ", p.max_health)
				p.global_position = sky.exit_spot + Vector3(0, 0.6, 0)
			if t > 4.0 and not has_meta("e2"):
				set_meta("e2", 1)
				tap("interact")
			if t > 5.0:
				print("after exit pos=%s" % p.global_position)
				var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved sky_cleared=%s" % s.sky_cleared)
				get_tree().quit()
