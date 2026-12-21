extends Node
var main
var t := 0.0
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		main.player.global_position = main.sky.ISLES[0].c + Vector3(0, 1, 0)
	if t > 5.0:
		print("sky playing=%s vol=%.1f sea vol=%.1f loop_mode=%d len=%.1f" % [main.music_sky.playing, main.music_sky.volume_db, main.music_sea.volume_db, main.music_sky.stream.loop_mode, main.music_sky.stream.get_length()])
		get_tree().quit()
