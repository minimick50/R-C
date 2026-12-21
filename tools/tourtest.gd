extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(120.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60
	var only: String = OS.get_environment("TOUR")
	for isl in main.islands:
		if isl.name == "" or (only != "" and not only.contains(isl.name)):
			continue
		var c: Vector3 = isl.pos
		var r: float = isl.r
		main.player.global_position = c + Vector3(0, 3, 0)
		cam.global_position = c + Vector3(r * 1.5, r * 0.75 + 3.0, r * 1.5)
		cam.look_at(c + Vector3(0, 2.5, 0))
		await get_tree().create_timer(1.2).timeout
		cam.current = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/tour_" + isl.name.replace(" ", "_") + ".png")
		print("shot ", isl.name)
	get_tree().quit()
