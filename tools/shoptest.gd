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
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		main.glass = 200
		main._talk_shop()
		main.hud.dialog_input(true, 0)
		print("options: ", main.hud.dialog_options)
		var idx: int = main.hud.dialog_options.find("Bomb Bag with 10 bombs  (70 doubloons)")
		main.hud.dialog_input(false, idx)
		main.hud.dialog_input(true, 0)
		print("bought: has_bombs=%s bombs=%d glass=%d" % [main.has_bombs, main.bombs, main.glass])
		main.bombs = 4
		main._talk_shop()
		print("options now: ", main.hud.dialog_options)
		get_tree().quit()
