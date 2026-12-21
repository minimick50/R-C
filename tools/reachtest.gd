extends Node
var main
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/reach_"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func wreckers() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return e.get_script() == main.MusketeerScript and not e.dead)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	var c: Vector3 = main.REACH_POS
	print("wreckers=", wreckers().size(), " left=", main.wreckers_left)
	# Approach by boat: they should hole the hull.
	main.boat.global_position = c + Vector3(0, 0, 24)
	main.boat.heading = 0.0
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	main.cam_rig.yaw = 0.0
	await get_tree().create_timer(8.0).timeout
	print("boat holes after 8s offshore=", main.boat.holes.size(), " water=", snappedf(main.boat.water, 0.01))
	await shot("boat")
	main._leave_boat()
	main.player.global_position = c + Vector3(0, 2.5, 11)
	main.player.max_health = 40
	main.player.health = 40
	main.cam_rig.yaw = 0.0
	main.cam_rig.pitch = -0.2
	var hp0: int = main.player.health
	var aimed := false
	for i in 300:
		await get_tree().physics_frame
		if not aimed:
			for w in wreckers():
				if w.mode == "aim" and w.timer < 0.6:
					aimed = true
					await shot("aim")
					break
	print("player hp ", hp0, " -> ", main.player.health, " (shot at on foot)")
	main.cam_rig.yaw = PI
	await shot("island")
	for w in wreckers():
		w.health = 1
		w.hit(Vector3.FORWARD, 2)
	await get_tree().create_timer(1.0).timeout
	print("cleared=", main.reach_cleared, " glass=", main.glass, " planks=", main.planks, " msg=", main.hud.message_label.text if "message_label" in main.hud else "")
	main.glass = 300
	main._talk_tamsin()
	main.hud.dialog_input(true, 0)
	print("tamsin options=", main.hud.dialog_options)
	var idx: int = -1
	for k in main.hud.dialog_options.size():
		if "Ironbound" in main.hud.dialog_options[k]: idx = k
	main.hud.dialog_input(false, idx)
	main.hud.dialog_input(true, 0)
	print("ironbound=", main.boat.ironbound, " glass=", main.glass)
	main.boat.punch_hole(Vector3.RIGHT)
	print("leak with 1 hole=", main.boat.leak_rate())
	main.save_game()
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved reach_cleared=", data.get("reach_cleared"), " ironbound=", data.get("ironbound"))
	get_tree().quit()
