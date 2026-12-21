extends Node
var main
var t := 0.0
var presses := 0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.player.global_position = Vector3(11.5, 2.2, -1.0)
var held := false
func _process(d):
	t += d
	# tap E every 0.25s, like a player mashing through dialog
	if t > 0.5 and not held and fmod(t, 0.25) < d:
		Input.action_press("interact"); held = true; presses += 1
	elif held:
		Input.action_release("interact"); held = false
		print("press %d -> state=%s page=%d" % [presses, main.state, main.hud.dialog_page])
	if presses >= 14 and not held:
		print("after %d presses: state=%s dialog_open=%s" % [presses, main.state, main.hud.dialog_open])
		get_tree().quit()
