extends Node
var main
var t := 0.0
var step := 0
var i := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func chest(id):
	for c in main.get_children():
		if c.get_script() == main.ChestScript and c.chest_id == id: return c
func aim(pos):
	var to = pos - main.player.global_position
	main.cam_rig.yaw = atan2(-to.x, -to.z)
func close_dialog():
	for k in 12:
		if main.hud.dialog_panel.visible: main.hud.dialog_input(true, 0)
func pt():
	return main.grapple.points[main.grapple_spots.size() + main.HOOK_PILLARS.size() + i]
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				m.has_grapple = true
				p.max_health = 20; p.health = 20
				step = 1; t = 0
		1:
			var info = m.PERCHES[i]
			var isl = m.islands.filter(func(x): return x.pos.distance_to(info[0]) < 1.0)[0]
			var out = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(info[1]))
			p.global_position = info[0] + out * (isl.r * 0.8 - 1.5) + Vector3(0, 2.6, 0)
			p.velocity = Vector3.ZERO
			step = 2; t = 0
		2:
			aim(pt().pos)
			if t > 1.0:
				var tg = m.grapple.target
				print("perch %d: dist to ring %.1f target ok=%s" % [i, p.global_position.distance_to(pt().pos), tg != null and tg.pos == pt().pos])
				if tg == null or tg.pos != pt().pos:
					var q = PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 1.0, pt().pos, 1)
					var r = p.get_world_3d().direct_space_state.intersect_ray(q)
					print(" target=", tg, " ray hit ", r.get("position"), " ", r.get("collider"), " ring ", pt().pos)
				await shot("perch_aim_%d.png" % i)
				if not m.grapple.fire(): print(" FIRE FAILED"); m.grapple.target = pt(); m.grapple.fire()
				step = 3; t = 0
		3:
			if not m.grapple.busy() and t > 0.3:
				step = 4; t = 0
			if t > 6: print("TIMEOUT"); get_tree().quit()
		4:
			if t > 1.0:
				var c = chest(m.PERCHES[i][3])
				print(" landed dist %.2f on_floor=%s chest dist %.2f" % [p.global_position.distance_to(pt().land), p.is_on_floor(), p.global_position.distance_to(c.global_position)])
				var cam = get_viewport().get_camera_3d()
				print(" player ", p.global_position, " cam ", cam.global_position, " cam fwd ", -cam.global_transform.basis.z, " cur cam=", cam.name)
				await shot("perch_top_%d.png" % i)
				c.open()
				step = 5; t = 0
		5:
			if t > 2.0:
				close_dialog()
				i += 1
				if i < m.PERCHES.size(): step = 1; t = 0
				else:
					m.save_game()
					var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
					var data = JSON.parse_string(f.get_as_text())
					print("chests=", data["chests"], " glass=", m.glass, " max_hp=", p.max_health)
					get_tree().quit()
