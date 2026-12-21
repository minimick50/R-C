extends Node
var main
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n + ".png")
func close_dialog():
	main.hud.dialog_panel.visible = false
	main.state = "play"
	main.player.controls_enabled = true
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(80.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.pearls = 1
	main.boat.global_position = Vector3(60, 0, 210)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	await get_tree().create_timer(0.5).timeout
	var c = main.caches
	c.timer = 0.01
	await get_tree().create_timer(0.3).timeout
	print("tin spawned=", is_instance_valid(c.tin))
	if is_instance_valid(c.tin):
		var tp: Vector3 = c.tin.global_position
		print("tin dist=", main.boat.global_position.distance_to(tp))
		main.cam_rig.global_position = main.boat.global_position
		await shot("cache_tin")
		main.boat.global_position = Vector3(tp.x, 0, tp.z)
	await get_tree().create_timer(0.4).timeout
	print("dig active=", c.active(), " dig=", c.dig, " state=", main.state)
	print("pages=", main.hud.dialog_pages)
	close_dialog()
	if not c.active():
		get_tree().quit()
		return
	var spot: Vector3 = c.dig_pos()
	main._leave_boat()
	main.player.global_position = spot + Vector3(1.5, 1.0, 0)
	await get_tree().create_timer(1.0).timeout
	print("player y=", main.player.global_position.y, " spot y=", spot.y)
	await shot("cache_mound")
	main.save_game()
	main.cache_saved = {}
	main._load_game()
	print("cache_saved after load=", main.cache_saved)
	var g0: int = main.glass
	c.dig_up()
	print("dug=", main.caches_dug, " glass +", main.glass - g0, " active=", c.active())
	await get_tree().create_timer(0.3).timeout
	await shot("cache_dug")
	main.caches_dug = 4
	c.start_dig("Home Isle", Vector3(3, 2, 3))
	c.dig_up()
	print("dye=", main.sail_dye)
	var fails := 0
	var seen := {}
	for isl in main.islands:
		if c.ISLES.has(isl.name) and not seen.has(isl.name):
			seen[isl.name] = true
			var ok := 0
			for k in 6:
				var sp: Vector3 = c._pick_spot(isl)
				if sp != Vector3.INF:
					ok += 1
			print("spots ", isl.name, ": ", ok, "/6")
	get_tree().quit()
