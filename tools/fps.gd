extends Node
## Dev-only: average frame rate over a few seconds of sailing.
var main
var frames := 0
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.4
	await get_tree().create_timer(1.5).timeout
	main.boat.global_position = Vector3(30, 0, 30)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	main.boat.anchored = false
	main.boat.set_sail_level(2)
	await get_tree().create_timer(2.0).timeout
	frames = 0
	t = 0.0
	set_process(true)
func _process(d):
	if not main or not main.boat or not main.player.in_boat:
		return
	frames += 1
	t += d
	if t > 6.0:
		print("FPS avg=", frames / t)
		get_tree().quit()
