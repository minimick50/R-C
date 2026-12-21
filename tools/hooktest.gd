extends Node
var main
var t := 0.0
var step := 0
var ring := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func pirates():
	return get_tree().get_nodes_in_group("enemies").filter(func(n): return n.get_script() == main.PirateScript and n.global_position.distance_to(main.HOOK_C) < 25)
func chest(id):
	for c in main.get_children():
		if c.get_script() == main.ChestScript and c.chest_id == id: return c
func aim(pos):
	var p = main.player
	var to = pos - p.global_position
	main.cam_rig.yaw = atan2(-to.x, -to.z)
func close_dialog():
	for i in 12:
		if main.hud.dialog_panel.visible: main.hud.dialog_input(true, 0)
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				p.global_position = m.HOOK_C + Vector3(0, 3, 9)
				p.max_health = 20; p.health = 20
				step = 1; t = 0
		1:
			if t > 1.0:
				print("pirates near: ", pirates().size(), " left(): ", m._hook_pirates_left(), " has_grapple=", m.has_grapple)
				aim(m.HOOK_C + Vector3(-3, 2, 2))
				shot("hook_camp.png")
				for e in pirates():
					for k in 10:
						if is_instance_valid(e) and e.is_inside_tree(): e.hit(Vector3(0,0,-1), 3)
				step = 2; t = 0
		2:
			if t > 3.0:
				for e in pirates(): print("pirate still alive hp=", e.health); e.queue_free()
				step = 3; t = 0
		3:
			if t > 0.5:
				print("left after: ", m._hook_pirates_left())
				p.global_position = m.HOOK_C + Vector3(-3, 2.5, 3.5)
				var c = chest("grapple")
				c.open()
				step = 4; t = 0
		4:
			if t > 2.5:
				close_dialog()
				print("has_grapple=", m.has_grapple)
				p.global_position = m.HOOK_C + Vector3(11, 2.5, -7)
				step = 5; t = 0
		5:
			if t > 0.6:
				var pt = m.grapple.points[ring + m.grapple_spots.size()]
				aim(pt.pos)
				step = 6; t = 0
		6:
			if t > 0.3:
				var tg = m.grapple.target
				print("ring %d target ok=%s" % [ring, tg != null and tg.pos == m.grapple.points[ring + m.grapple_spots.size()].pos])
				if ring == 0: shot("hook_aim.png")
				var ok = m.grapple.fire()
				print(" fired=", ok)
				if not ok:
					m.grapple.target = m.grapple.points[ring + m.grapple_spots.size()]; m.grapple.fire()
				step = 7; t = 0
		7:
			if t > 0.15 and ring == 1 and not has_meta("mid"):
				set_meta("mid", 1); shot("hook_pull.png")
			if not m.grapple.busy() and t > 0.2:
				step = 8; t = 0
			if t > 6: print("TIMEOUT pull"); get_tree().quit()
		8:
			if t > 1.0:
				var land = m.grapple.points[ring + m.grapple_spots.size()].land
				print(" landed at %s, want %s, dist %.2f, on_floor=%s" % [p.global_position, land, p.global_position.distance_to(land), p.is_on_floor()])
				ring += 1
				if ring + m.grapple_spots.size() < m.grapple.points.size():
					step = 5; t = 0
				else:
					step = 9; t = 0
		9:
			aim(m.HOOK_C)
			m.cam_rig.pitch = -0.35 if "pitch" in m.cam_rig else 0
			if t > 0.5:
				shot("hook_summit.png")
				var c = chest("hook_summit")
				print("summit chest dist=%.2f" % p.global_position.distance_to(c.global_position))
				c.open()
				step = 10; t = 0
		10:
			if t > 1.0:
				close_dialog()
				m.save_game()
				var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
				var data = JSON.parse_string(f.get_as_text())
				print("saved grapple=", data["has_grapple"], " chests=", data["chests"], " max_hp=", p.max_health, " completion=", m.completion())
				get_tree().quit()
