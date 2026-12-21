extends Node
var main
var t := 0.0
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
func _process(d):
	t += d
	if t > 1.5 and not has_meta("a"):
		set_meta("a", 1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/title.png")
		get_tree().quit()
