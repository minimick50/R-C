extends Node
var main
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n + ".png")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(120.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.player.global_position = Vector3(7.0, 2.2, 4.3)
	main.cam_rig.yaw = 0.0
	await get_tree().create_timer(1.0).timeout
	print("prompt=", main.hud.prompt_label.text if "prompt_label" in main.hud else "?")
	await shot("cargo_board")
	var offers = main.cargo.offers("Home Isle")
	for o in offers:
		print("offer: ", main.cargo.offer_text(o))
	var offers2 = main.cargo.offers("Home Isle")
	print("same offers twice: ", offers[0].to == offers2[0].to)
	main._read_trade_board("Home Isle")
	print("state=", main.state)
	main.state = "play"
	await shot("cargo_dialog")
	main.hud.dialog_panel.visible = false
	main.player.controls_enabled = true
	var o = offers[0]
	o.to = "Breezy Isle"
	main.cargo.start(o)
	print("active=", main.cargo.active(), " hud=", main.objective_text())
	main.boat.global_position = Vector3(40, 0, 10)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	await get_tree().create_timer(0.5).timeout
	main.cam_rig.distance = 9.0
	await get_tree().create_timer(1.0).timeout
	await shot("cargo_boat")
	main.player.invuln = 0.0
	main.sea_bite(Vector3(1, 0, 0))
	print("after hit condition=", main.cargo.job.condition, " fragile=", main.cargo.job.fragile)
	main.boat.clear_damage()
	main.save_game()
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved job to=", data.cargo_job.get("to"), " cond=", data.cargo_job.get("condition"))
	var tp: Vector3 = main.cargo.target_pos()
	print("target=", tp)
	main.boat.global_position = tp + Vector3(0, 0, 25)
	main.boat.heading = 0.0
	main.boat.speed = 0.0
	await get_tree().create_timer(1.0).timeout
	main.cam_rig.yaw = 0.0
	await shot("cargo_ring")
	var g0: int = main.glass
	main.boat.global_position = tp + Vector3(2, 0, 0)
	await get_tree().create_timer(0.5).timeout
	print("delivered: active=", main.cargo.active(), " glass ", g0, " -> ", main.glass, " voyages=", main.voyages_done)
	print("msg=", "")
	main.cargo.start(main.cargo.offers("Home Isle")[1])
	main.boat.punch_hole(Vector3(1, 0, 0))
	main.boat.water = 1.0
	await get_tree().create_timer(0.5).timeout
	print("after founder: active=", main.cargo.active(), " in_boat=", main.player.in_boat)
	main.voyages_done = 4
	main.cargo.start(main.cargo.offers("Home Isle")[0])
	main.on_cargo_delivered(10, true, 100, "x", "y")
	print("trader dye=", main.sail_dye, " log has cargo=", main.progress_text().contains("Cargo voyages"))
	main.cargo.cancel()
	main.cargo.start(main.cargo.offers("Home Isle")[0])
	main.save_game()
	main.queue_free()
	await get_tree().create_timer(0.3).timeout
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	print("reloaded: active=", main.cargo.active(), " voyages=", main.voyages_done, " hud=", main.cargo.hud_text())
	get_tree().quit()
