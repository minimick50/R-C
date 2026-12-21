extends Node
var main
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 1.0 and t < 1.1:
		main.has_boomerang = true; main.has_grapple = true; main.fort_freed = true; main.has_conch = true
		main.player.global_position = Vector3(2, 2.5, 11)
	if t > 2.0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/itembar.png")
		get_tree().quit()
