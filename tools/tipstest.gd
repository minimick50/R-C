extends Node
var main
var t := 0.0
var n := 0
var next := 1.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	if t < next:
		return
	next = t + 0.25
	n += 1
	if n == 1:
		main._talk_captain()
	elif main.state == "dialog" and main.hud.dialog_page < main.hud.dialog_pages.size() - 1 or main.hud.dialog_chars < main.hud.dialog_text.text.length():
		tap("interact")
	elif main.hud.dialog_options.size() == 3 and main.hud.dialog_choice == 0:
		tap("move_back")
	elif main.hud.dialog_options.size() == 3:
		tap("interact")
	else:
		print("state=", main.state, " text=", main.hud.dialog_text.text)
		get_tree().quit()
	if t > 20:
		print("TIMEOUT"); get_tree().quit()
