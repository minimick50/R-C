extends Node
var main
var t := 0.0
var step := 0
func _ready():
	var f := FileAccess.open("user://gale_isles_save.json", FileAccess.WRITE)
	f.store_string('{"glass": 77}')
	f.close()
	main = load("res://main.tscn").instantiate()
	add_child(main)
func btn(name_start: String) -> Button:
	for c in main.hud.title_box.get_node("Menu").get_children():
		if c.text.begins_with(name_start): return c
	return null
func _process(d):
	t += d
	if step == 0 and t > 0.5:
		btn("New Game").pressed.emit()
		print("after 1 click: label='", btn("Erase").text if btn("Erase") else "none", "' save exists=", FileAccess.file_exists("user://gale_isles_save.json"))
		step = 1
	elif step == 1 and t > 4.0:
		print("after 3.5 s: label=", btn("New Game") != null)
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
		get_tree().quit()
