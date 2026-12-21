extends Node
var main
var t := 0.0
var last_mode := ""
var shot := false
var hp_log := []
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	var m = main
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		m.player.global_position = Vector3(0, 3, 3)
	if t > 1.5 and not has_meta("b"):
		set_meta("b", 1)
		m._board_boat()
	if t > 2.0 and not has_meta("c"):
		set_meta("c", 1)
		m.player.max_health = 40
		m.player.health = 40
		m.boat.global_position = m.TidecoilScript.LAIR + Vector3(10, 0, 8)
		print("tidecoil valid: ", is_instance_valid(m.tidecoil))
	if t > 2.0 and is_instance_valid(m.tidecoil):
		var tc = m.tidecoil
		if tc.mode != last_mode:
			print("t=%.1f mode %s hp=%d player=%d boss='%s'" % [t, tc.mode, tc.health, m.player.health, m.hud.boss_name])
			last_mode = tc.mode
		if tc.is_in_group("hittable") and m.cannon_cooldown <= 0.0 and t > 3.0:
			var to = tc.global_position - m.boat.global_position
			m.cam_rig.yaw = atan2(-to.x, -to.z)
			m._fire_cannon()
		if tc.mode == "surfaced" and not shot and t > 8.0:
			shot = true
			m.cam_rig.yaw = atan2(-(tc.global_position - m.boat.global_position).x, -(tc.global_position - m.boat.global_position).z) + 0.5
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/tidecoil.png")
	if has_meta("c") and not has_meta("done") and (m.tide_slain or t > 90.0):
		set_meta("done", 1)
		print("t=%.1f slain=%s glass=%d player hp=%d/40" % [t, m.tide_slain, m.glass, m.player.health])
	if has_meta("done") and not has_meta("e") and t > 0:
		if not has_meta("dt"): set_meta("dt", t)
		if t > get_meta("dt") + 3.0:
			set_meta("e", 1)
			print("dialog open: ", m.hud.dialog_open if "dialog_open" in m.hud else "?")
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/tidecoil_win.png")
			for i in 4: m.hud.dialog_input(true, 0)
			m.cannon_cooldown = 0
			var n0 = m.get_children().filter(func(c): return c.get_script() == m.CannonballScript).size()
			m._fire_cannon()
			var n1 = m.get_children().filter(func(c): return c.get_script() == m.CannonballScript).size()
			print("cannonballs per shot: ", n1 - n0, " cooldown ", m.cannon_cooldown)
			var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
			print("saved tide_slain=", s.tide_slain)
			print("completion part ok: ", m.progress_text().contains("Tidecoil  slain"))
			get_tree().quit()
