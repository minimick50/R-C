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
func find_it(txt):
	for it in main.interactables:
		if it.prompt.contains(txt): return it
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				print("tod=%.2f nyx visible=%s" % [m.tod, m.nyx.visible])
				p.global_position = Vector3(8.5, 2.5, 8.5)
				step = 1; t = 0
		1:
			if t > 0.5:
				var it = find_it("hammock")
				print("hammock in reach=", p.global_position.distance_to(it.pos) < it.r)
				it.action.call()
				step = 2; t = 0
		2:
			if t > 0.3:
				m.hud.dialog_input(true, 0)
				m.hud.dialog_input(false, 0)
				step = 3; t = 0
		3:
			if t > 0.3:
				m.hud.dialog_input(true, 0)
				step = 4; t = 0
		4:
			if t > 1.5:
				print("after rest tod=%.3f night=%.2f nyx visible=%s state=%s" % [m.tod, m.night, m.nyx.visible, m.state])
				p.global_position = Vector3(-11, 2.0, 2.5)
				var to = m.nyx.global_position - p.global_position
				m.cam_rig.yaw = atan2(-to.x, -to.z) + 0.5
				m.glass = 800
				step = 5; t = 0
		5:
			if t > 1.0:
				shot("nyx.png")
				var it = find_it("Nyx")
				print("nyx talk valid=", it.valid.call(), " reach=", p.global_position.distance_to(it.pos) < it.r)
				buy(0)
				step = 6; t = 0
		6:
			if t > 2.0:
				buy(0); step = 7; t = 0
		7:
			if t > 2.0:
				buy(0); step = 8; t = 0
		8:
			if t > 2.0:
				print("chart=%s charm=%s heart=%s glass=%d maxhp=%d" % [m.treasure_chart, m.moon_charm, m.nyx_heart, m.glass, p.max_health])
				var g0 = m.glass
				m.spawn_pickup("glass", 5, p.global_position + Vector3(0, 0.5, 0))
				step = 9; t = 0
		9:
			if t > 1.5:
				print("glass after 5-pickup: +", m.glass - 300 + 0)
				m.hud.map_open = true
				step = 10; t = 0
		10:
			if t > 0.5:
				step = 11
				await shot("chart.png")
				m.hud.map_open = false
				m.save_game()
				var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
				var data = JSON.parse_string(f.get_as_text())
				print("saved chart=", data["treasure_chart"], " charm=", data["moon_charm"], " heart=", data["nyx_heart"])
				get_tree().quit()
func buy(_i):
	var it = find_it("Nyx")
	it.action.call()
	await get_tree().create_timer(0.2).timeout
	main.hud.dialog_input(true, 0)
	await get_tree().create_timer(0.1).timeout
	main.hud.dialog_input(true, 0)
	await get_tree().create_timer(0.1).timeout
	main.hud.dialog_input(true, 0)
	await get_tree().create_timer(0.2).timeout
	main.hud.dialog_input(true, 0)
	await get_tree().create_timer(0.1).timeout
	for k in 4:
		if main.hud.dialog_panel.visible: main.hud.dialog_input(true, 0); await get_tree().create_timer(0.1).timeout
