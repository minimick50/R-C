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
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.reach_cleared = true
	main.glass = 300
	main._talk_tamsin()
	var opts: Array = main.hud.dialog_options
	var idx := -1
	for i in opts.size():
		if str(opts[i]).begins_with("Hire Ollie"):
			idx = i
	print("ollie option idx=", idx)
	var cb: Callable = main.hud.dialog_callback
	main.hud.dialog_panel.visible = false
	main.state = "play"
	cb.call(idx)
	await get_tree().create_timer(0.3).timeout
	main.hud.dialog_panel.visible = false
	main.state = "play"
	main.player.controls_enabled = true
	print("hired=", main.has_deckhand, " glass=", main.glass, " node=", main.boat.deckhand != null)
	main.boat.global_position = Vector3(60, 0, 210)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	await get_tree().create_timer(0.5).timeout
	main.planks = 2
	main.boat.punch_hole(Vector3.RIGHT)
	main.boat.punch_hole(Vector3.LEFT)
	main.boat.punch_hole(Vector3.RIGHT)
	print("holes=", main.boat.holes.size())
	await get_tree().create_timer(2.0).timeout
	await shot("crew_work")
	await get_tree().create_timer(4.5).timeout
	print("after 6.5s holes=", main.boat.holes.size(), " planks=", main.planks)
	await get_tree().create_timer(6.5).timeout
	print("after 13s holes=", main.boat.holes.size(), " planks=", main.planks, " bailing=", main.boat.bailing)
	main.save_game()
	main.has_deckhand = false
	main._load_game()
	print("reloaded has_deckhand=", main.has_deckhand)
	get_tree().quit()
