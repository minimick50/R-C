extends Node
var main
var t := 0.0
var step := 0
var sl
var hp0 := 0
var fired := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				p.global_position = Vector3(0, 3, 3)
				m._board_boat()
				p.max_health = 40; p.health = 40
				m.pearls = 1
				m.tod = 0.4
				step = 1; t = 0
		1:
			if t > 0.5:
				m.boat.global_position = Vector3(60, 0, 20)
				m.sloop_timer = 0.05
				step = 2; t = 0
		2:
			var g = m.get_tree().get_nodes_in_group("sloops")
			if g.size() > 0:
				sl = g[0]
				print("sloop spawned at dist %.0f" % (sl.global_position - m.boat.global_position).length())
				hp0 = p.health
				step = 3; t = 0
			elif t > 3: print("FAIL no spawn"); get_tree().quit()
		3:
			var dd = (sl.global_position - m.boat.global_position).length()
			if t > 14.0:
				print("after 14s: dist=%.1f engaged=%s hp %d -> %d" % [dd, sl.engaged, hp0, p.health])
				var to = sl.global_position - m.boat.global_position
				m.cam_rig.yaw = atan2(-to.x, -to.z)
				await shot("sloop.png")
				step = 4; t = 0
		4:
			if is_instance_valid(sl) and not sl.dead:
				var to = sl.global_position - m.boat.global_position
				m.cam_rig.yaw = atan2(-to.x, -to.z)
				if m.cannon_cooldown <= 0.0:
					m._fire_cannon(); fired += 1
				if t > 30: print("FAIL not sunk, hp=", sl.health, " fired=", fired); get_tree().quit()
			else:
				if not has_meta("s"):
					set_meta("s", 1); print("sunk after %d shots, %.1fs" % [fired, t]); t = 0
				elif t > 1.0:
					var pk = m.get_children().filter(func(c): return c.is_in_group("pickups")).size()
					var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
					var data = JSON.parse_string(f.get_as_text())
					print("pickups=%d sloops_sunk=%d saved=%s" % [pk, m.sloops_sunk, str(data.get("sloops_sunk"))])
					print(m.progress_lines() if m.has_method("progress_lines") else "")
					get_tree().quit()
