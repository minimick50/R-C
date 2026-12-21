extends Node
var main
var t := 0.0
var pressed := false
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main._board_boat()
	main.boat.global_position = Vector3(-73, 0, 25)
func _process(d):
	t += d
	if t > 1.0 and not pressed:
		pressed = true
		print("prompt before: ", main.hud.prompt_label.text)
		Input.action_press("interact")
	elif pressed and t > 1.1:
		Input.action_release("interact")
	if t > 3.5:
		print("glass=%d salvaged=%s in_boat=%s" % [main.glass, main.salvaged, main.player.in_boat])
		get_tree().quit()
