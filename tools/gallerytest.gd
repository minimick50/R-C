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
				m.fort_freed = true
				p.max_health = 20; p.health = 20
				m._talk_tess()
				print("options: ", m.hud.dialog_options)
				for i in 6: m.hud.dialog_input(true, 0)
				m.hud.dialog_input(false, 0)
				m.hud.dialog_input(true, 0)
				print("gallery state=", m.gallery.state, " objective=", m.objective_text())
				p.global_position = Vector3(0, 3, 3)
				m._board_boat()
				step = 1; t = 0
		1:
			if t > 0.5:
				m.boat.global_position = m.FORT_C + Vector3(-40, 0, 25)
				Engine.time_scale = 2.0
				step = 2; t = 0
		2:
			var g = m.gallery
			m.boat.clear_damage()
			if g.state == "running":
				var best = null
				for tg in g.targets:
					if is_instance_valid(tg) and tg.is_in_group("hittable") and tg.rise > 0.6:
						if best == null or tg.gold: best = tg
				if best and m.cannon_cooldown <= 0.0:
					var to = best.global_position - m.boat.global_position
					m.cam_rig.yaw = atan2(-to.x, -to.z)
					m._fire_cannon()
				if not has_meta("sh") and t > 10:
					set_meta("sh", 1); shot("gallery.png"); print("objective mid: ", m.objective_text())
			if g.state == "" and t > 5:
				Engine.time_scale = 1.0
				print("done: best=%d won=%s glass=%d" % [m.gallery_best, m.gallery_won, m.glass])
				var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved best=%s won=%s" % [s.gallery_best, s.gallery_won])
				get_tree().quit()
			if t > 90: print("TIMEOUT state=", g.state); get_tree().quit()
