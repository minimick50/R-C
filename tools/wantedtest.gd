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
	main.player.global_position = Vector3(-7.4, 2.2, -6.6)
	main.cam_rig.yaw = 0.0
	await get_tree().create_timer(0.8).timeout
	print("prompt=", main.hud.prompt_label.text)
	await shot("wanted_board")
	main._read_wanted()
	print("before lodestone: ", main.hud.dialog_pages)
	main.hud.dialog_panel.visible = false
	main.state = "play"
	main.pearls = 1
	main._read_wanted()
	print("options=", main.hud.dialog_options)
	main.hud.dialog_panel.visible = false
	main.state = "play"
	main.wanted_active = "vey"
	var w: Dictionary = main.wanted_info("vey")
	main.boat.global_position = w.lair + Vector3(0, 0, 60)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	main.tod = 0.45
	await get_tree().create_timer(1.0).timeout
	print("spawned=", is_instance_valid(main.wanted_ship), " sloops=", main.get_tree().get_nodes_in_group("sloops").size(), " hp=", main.wanted_ship.health if is_instance_valid(main.wanted_ship) else -1)
	await get_tree().create_timer(6.0).timeout
	var ws: Node3D = main.wanted_ship
	var dd: Vector3 = ws.global_position - main.boat.global_position
	main.cam_rig.yaw = atan2(-dd.x, -dd.z)
	main.cam_rig.distance = 14.0
	await get_tree().create_timer(0.3).timeout
	print("boss bar=", main.hud.boss_name, " holes=", main.boat.holes.size(), " dist=", dd.length())
	await shot("wanted_ship")
	main.hud.map_open = true
	await get_tree().create_timer(0.2).timeout
	await shot("wanted_map")
	main.hud.map_open = false
	var g0: int = main.glass
	ws.health = 1
	ws.hurt = 0.0
	ws.hit(Vector3.FORWARD, 3)
	await get_tree().create_timer(0.5).timeout
	print("sunk: done=", main.wanted_done, " active='", main.wanted_active, "' glass ", g0, "->", main.glass, " chain=", main.chain_shot, " fire=", main.fire_shot, " bar='", main.hud.boss_name, "'")
	main.wanted_done = ["maddox", "vey"]
	main.on_wanted_sunk("rook", Vector3.ZERO)
	print("all done dye=", main.sail_dye, " log=", main.progress_text().contains("Wanted captains sunk  3 / 3"))
	main.save_game()
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved wanted_done=", data.get("wanted_done"))
	get_tree().quit()
