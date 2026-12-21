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
				print("before: raid_state='%s'" % m.raid_state)
				m.pearls = 2
				p.global_position = Vector3(0, 2.5, 6)
				step = 1; t = 0
		1:
			if t > 1.0:
				print("raid_state=%s nodes=%d objective=%s" % [m.raid_state, m.raid_nodes.size(), m.objective_text()])
				for i in 6: m.hud.dialog_input(true, 0)
				step = 2; t = 0
		2:
			if t > 1.5 and not has_meta("s"):
				set_meta("s", 1); shot("raid.png")
			if t > 2.0:
				for n in m.raid_nodes:
					if is_instance_valid(n) and not n.dead:
						if "hurt" in n: n.hurt = 0
						if "hurt_timer" in n: n.hurt_timer = 0
						n.hit(Vector3.FORWARD, 2)
			if m.raid_done:
				print("raid done t=%.1f glass=%d hp=%d" % [t, m.glass, p.health])
				step = 3; t = 0
			if t > 30: print("TIMEOUT nodes=", m.raid_nodes.size()); get_tree().quit()
		3:
			if t > 0.5:
				print("dialog visible=", m.hud.dialog_panel.visible, " objective=", m.objective_text())
				var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved raid_done=", s.raid_done)
				get_tree().quit()
