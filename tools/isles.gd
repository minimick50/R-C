extends Node
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	for isl in main.islands:
		print("ISLE %s|%s|%s|%s" % [isl.get("name", "?"), isl.pos.snapped(Vector3.ONE), isl.r, isl.get("hill", "")])
	get_tree().quit()
