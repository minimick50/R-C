extends Node
var main
var t := 0.0
var shot := false
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main._arm_race()
	main._board_boat()
	Input.action_press("move_forward")
func _physics_process(d):
	t += d
	if main.race_state == "" and t > 1:
		print("race over t=%.1f best=%.1f glass=%d won=%s" % [t, main.race_best, main.glass, main.race_won]); get_tree().quit(); return
	var ring = main.race_rings[main.race_index]
	var to = ring.global_position - main.boat.global_position
	var want = atan2(-to.x, -to.z)
	main.boat.heading = lerp_angle(main.boat.heading, want, clamp(2.0 * d, 0, 1))
	if main.wind_cooldown <= 0.0: main._call_wind()
	if int(t) != int(t - d): print("t=%.0f ring=%d state=%s racetime=%.1f speed=%.1f" % [t, main.race_index, main.race_state, main.race_time, main.boat.speed])
	if t > 4 and not shot:
		shot = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/race.png")
	if t > 120: print("timeout"); get_tree().quit()
