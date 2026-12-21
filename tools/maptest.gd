extends Node
var main
var t := 0.0
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 1.0 and not has_meta("m"):
		set_meta("m", 1)
		Input.action_press("map")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("map")
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/map.png")
		get_tree().quit()
