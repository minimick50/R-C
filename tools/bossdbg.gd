extends Node
var main
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.pearls = 3
	main._spawn_storm_isle()
	main.player.global_position = main.STORM_CENTER + Vector3(0, 3, 9)
func _physics_process(d):
	t += d
	if int(t * 4) != int((t - d) * 4):
		for b in get_tree().get_nodes_in_group("enemies"):
			if b.size > 3:
				print("%.2f pos=%s vel=%s floor=%s hop=%.2f leap=%.2f active=%s hp=%d php=%d" % [t, b.global_position, b.velocity, b.is_on_floor(), b.hop_timer, b.leap_timer, b.active, b.health, main.player.health])
	if t > 9: get_tree().quit()
