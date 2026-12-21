extends Node
var main
var t := 0.0
var step := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var pir
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func towers():
	return get_tree().get_nodes_in_group("hittable").filter(func(n): return n.get_script() == main.FortTowerScript)
func pirates():
	return get_tree().get_nodes_in_group("enemies").filter(func(n): return n.get_script() == main.PirateScript)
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
				m.boat.global_position = m.FORT_C + Vector3(-45, 0, 30)
				print("towers: ", towers().size(), " gate valid: ", is_instance_valid(m.fort_gate))
				step = 2; t = 0
		2:
			var tw = towers()
			if tw.size() > 0 and m.cannon_cooldown <= 0.0:
				var tgt = tw[0]
				var to = tgt.global_position - m.boat.global_position
				m.cam_rig.yaw = atan2(-to.x, -to.z)
				if to.length() > 30:
					m.boat.global_position += to.normalized() * (to.length() - 26)
				m._fire_cannon()
			if t > 2.0 and not has_meta("s2"):
				set_meta("s2", 1); shot("fort_towers.png")
			if tw.size() == 0 and t > 3:
				print("towers down t=%.1f, hp=%d/12, saved towers=%s" % [t, p.health, m.fort_towers])
				step = 3; t = 0
			if t > 60: print("TIMEOUT towers"); get_tree().quit()
		3:
			if t > 2.0:
				print("gate gone=", not is_instance_valid(m.fort_gate))
				m._leave_boat()
				p.global_position = m.FORT_C + Vector3(-5, 3, 4)
				p.health = 12
				var ps = pirates()
				print("pirates: ", ps.size())
				for x in ps.slice(1): x.queue_free()
				pir = ps[0]
				pir.global_position = p.global_position + Vector3(0, 0, -3)
				step = 4; t = 0
		4:
			if t > 0.3 and not has_meta("s4"):
				set_meta("s4", 1)
				var parries = 0
				pir.health = 99
				for i in 10:
					pir.hurt = 0
					var h0 = pir.health
					pir.mode = "approach"
					pir.face = Vector3(0, 0, 1)
					pir.hit(Vector3(0, 0, -1), 1)
					if pir.health == h0: parries += 1
				print("parried %d of 10 front hits, pirate hp=%d" % [parries, pir.health])
				pir.health = 4
				shot("fort_pirate.png")
			if t > 0.5:
				var to = pir.global_position - p.global_position
				m.cam_rig.yaw = atan2(-to.x, -to.z)
				Input.action_press("shield")
				if pir.mode == "staggered":
					Input.action_release("shield")
					print("staggered after blocking at t=%.1f, player hp=%d" % [t, p.health])
					step = 5; t = 0
				if t > 10: print("no stagger; mode=", pir.mode, " hp=", p.health); Input.action_release("shield"); step = 5; t = 0
		5:
			for x in pirates():
				x.hurt = 0; x.hit(Vector3.FORWARD, 2)
			if pirates().size() == 0 and t > 1.0:
				var tess_pos = null
				p.global_position = m.FORT_C + Vector3(0, 2.6, 0)
				m._talk_tess()
				print("fort_freed=", m.fort_freed)
				for i in 10: m.hud.dialog_input(true, 0)
				step = 6; t = 0
		6:
			if t > 0.3:
				if not has_meta("mv"):
					set_meta("mv", 1)
					p.global_position = m.FORT_C + (Vector3(0,0,0) - m.FORT_C).normalized() * 12.5 + Vector3(0, 2.4, 0)
				Input.action_press("spyglass")
				m.cam_rig.yaw = atan2(m.FORT_C.x, m.FORT_C.z); m.cam_rig.pitch = -0.02
			if t > 1.6 and not has_meta("s6"):
				set_meta("s6", 1)
				print("zoom=%.2f fov=%.1f dialog=%s map=%s pressed=%s state=%s" % [m.cam_rig.zoom, m.cam_rig.cam.fov, m.hud.dialog_panel.visible, m.hud.map_open, Input.is_action_pressed("spyglass"), m.state])
				var c = m.cam_rig.cam
				print("cam pos=", c.global_position, " fwd=", -c.global_transform.basis.z, " up=", c.global_transform.basis.y, " player=", p.global_position, " spring=", m.cam_rig.spring.get_hit_length(), " pitch=", m.cam_rig.pitch)
				shot("spyglass.png")
			if t > 2.0:
				Input.action_release("spyglass")
				var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved towers=%s freed=%s" % [s.fort_towers, s.fort_freed])
				print(Array(m.progress_text().split("\n")).filter(func(l): return l.begins_with("Redsail") or l.begins_with("Isles")))
				step = 7; t = 0
		7:
			if t > 1.0:
				shot("fort_inside.png")
				get_tree().quit()
