extends Node
var main
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	process_mode = Node.PROCESS_MODE_ALWAYS
	main.player.health = 2
func _process(d):
	t += d
	if t > 1.0 and not get_tree().paused: main.set_paused(true)
	if t > 2.0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/pause.png")
		get_tree().quit()
