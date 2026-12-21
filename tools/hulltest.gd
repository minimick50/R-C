extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.boat.global_position = Vector3(700, 0, 700)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	await get_tree().create_timer(0.5).timeout
	print("in boat=", main.player.in_boat, " planks=", main.planks)
	for k in 3:
		main.player.invuln = 0.0
		main.sea_bite(Vector3(1, 0, 0))
	print("holes=", main.boat.holes.size(), " hp=", main.player.health)
	await get_tree().create_timer(4.0).timeout
	print("water after 4s=", snappedf(main.boat.water, 0.001), " leak=", main.boat.leak_rate())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/hull.png")
	Input.action_press("repair")
	await get_tree().create_timer(0.6).timeout
	print("state=", main.state, " patch_timer=", main.patch_timer, " pressed=", Input.is_action_pressed("repair"))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/hull_patch.png")
	await get_tree().create_timer(3.5).timeout
	Input.action_release("repair")
	print("after holding H 4s: holes=", main.boat.holes.size(), " planks=", main.planks)
	await get_tree().create_timer(0.1).timeout
	Input.action_press("repair")
	await get_tree().create_timer(1.3).timeout
	Input.action_release("repair")
	print("after more: holes=", main.boat.holes.size(), " planks=", main.planks)
	await get_tree().create_timer(3.0).timeout
	print("water draining=", snappedf(main.boat.water, 0.001))
	for k in 6:
		main.player.invuln = 0.0
		main.sea_bite(Vector3(-1, 0, 0))
	main.boat.water = 0.99
	await get_tree().create_timer(1.0).timeout
	print("after swamp: in_boat=", main.player.in_boat, " holes=", main.boat.holes.size(), " water=", main.boat.water, " boat=", main.boat.global_position)
	main.save_game()
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved planks=", data.get("planks"))
	get_tree().quit()
