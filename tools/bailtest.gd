extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.boat.global_position = Vector3(700, 0, 700)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	await get_tree().create_timer(0.5).timeout
	print("start planks=", main.planks)
	main.planks = 0
	for k in 2:
		main.player.invuln = 0.0
		main.sea_bite(Vector3(1, 0, 0))
	main.boat.water = 0.5
	Input.action_press("repair")
	await get_tree().create_timer(3.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/bail.png")
	Input.action_release("repair")
	print("bailing 3s with 2 holes: water 0.5 -> ", snappedf(main.boat.water, 0.001), " holes=", main.boat.holes.size())
	main._leave_boat()
	await get_tree().create_timer(0.3).timeout
	var w0: float = main.boat.water
	await get_tree().create_timer(4.0).timeout
	print("ashore 4s: in_boat=", main.player.in_boat, " water ", snappedf(w0, 0.001), " -> ", snappedf(main.boat.water, 0.001))
	for k in 12:
		main.boat.patch_hole()
		main.player.invuln = 0.0
		main.boat.punch_hole(Vector3(1, 0, 0))
	print("patches kept=", main.boat.patches.size(), " holes=", main.boat.holes.size())
	main.boat.clear_damage()
	print("after clear: patches=", main.boat.patches.size(), " holes=", main.boat.holes.size())
	get_tree().quit()
