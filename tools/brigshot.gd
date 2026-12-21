extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	var x := 0
	for w in main.WANTED:
		var s = main.CaptainShipScript.new()
		s.main = main
		s.captain_name = w.captain
		s.ship_name = w.ship
		s.sail_color = w.sail
		s.hp_max = w.hp
		s.position = Vector3(30 + x, 0, 40)
		s.set_physics_process(false)
		main.add_child(s)
		x += 22
	var sl = main.SloopScript.new()
	sl.main = main
	sl.position = Vector3(96, 0, 40)
	sl.set_physics_process(false)
	main.add_child(sl)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.global_position = Vector3(63, 9, 72)
	cam.look_at(Vector3(63, 3, 40))
	cam.current = true
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/brigs.png")
	get_tree().quit()
