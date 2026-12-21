extends Node
var main
var t := 0.0
var step := 0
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
				p.max_health = 12; p.health = 12
				step = 1; t = 0
		1:
			if t > 0.5:
				m.boat.global_position = Vector3(60, 0, 60)
				m.rain = 1.0; m.rain_target = 1.0; m.weather_timer = 999
				m.spout_timer = 0.1
				step = 2; t = 0
		2:
			if is_instance_valid(m.spout):
				var to = m.spout.global_position - m.boat.global_position
				m.cam_rig.yaw = atan2(-to.x, -to.z)
				if t > 3.0 and not has_meta("s"):
					set_meta("s", 1); print("spout at dist %.0f grow=%.2f" % [to.length(), m.spout.grow]); shot("spout.png")
				if t > 4.0 and not has_meta("pull"):
					set_meta("pull", 1)
					m.boat.global_position = m.spout.global_position + Vector3(4, 0, 0)
					print("moved boat beside spout, hp=", p.health)
				if t > 6.5 and not has_meta("f"):
					set_meta("f", 1)
					print("after 2.5s beside spout: hp=%d dist=%.1f" % [p.health, (m.spout.global_position - m.boat.global_position).length()])
					m.boat.global_position = m.spout.global_position + Vector3(-22, 0, 0)
				if has_meta("f") and m.cannon_cooldown <= 0.0 and m.spout.is_in_group("hittable"):
					m._fire_cannon()
			elif t > 2.0:
				var g = m.get_children().filter(func(c): return c.is_in_group("pickups")).size()
				print("spout gone t=%.1f, pickups in world=%d" % [t, g])
				get_tree().quit()
			if t > 40: print("TIMEOUT"); get_tree().quit()
