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
				m.glass = 200; m.has_boomerang = true; m.has_grapple = true
				m._buy(50, m._tonic_bought); m._buy(50, m._tonic_bought)
				print("tonics=%d glass=%d" % [m.tonics, m.glass])
				p.global_position = Vector3(2, 2.2, 6)
				step = 1; t = 0
		1:
			if t > 1.0:
				await shot("tonic_bar.png")
				p.health = 1; p.invuln = 0
				p.take_damage(2, Vector3.FORWARD, true)
				print("after lethal hit: hp=%d/%d died_timer=%.1f tonics=%d" % [p.health, p.max_health, m.died_timer, m.tonics])
				step = 2; t = 0
		2:
			if t > 2.5:
				p.health = 1; p.invuln = 0
				p.take_damage(2, Vector3.FORWARD, true)
				print("second: hp=%d tonics=%d died_timer=%.1f" % [p.health, m.tonics, m.died_timer])
				step = 3; t = 0
		3:
			if t > 2.5:
				p.health = 1; p.invuln = 0
				p.take_damage(2, Vector3.FORWARD, true)
				print("third (no tonic): hp=%d died_timer=%.1f" % [p.health, m.died_timer])
				var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved tonics=", data.get("tonics"))
				get_tree().quit()
