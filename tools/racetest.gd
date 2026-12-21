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
	main.boat.set_sail_level(2)
func _physics_process(d):
	main.player.invuln = 5.0
	t += d
	if main.race_state == "" and t > 1:
		print("race over t=%.1f best=%.1f glass=%d won=%s" % [t, main.race_best, main.glass, main.race_won]); get_tree().quit(); return
	var ring = main.race_rings[main.race_index]
	var to = ring.global_position - main.boat.global_position
	var want = atan2(-to.x, -to.z)
	var fwd = Vector3(-sin(want), 0, -cos(want))
	if fwd.dot(main.wind_dir) < -0.5:
		var up = atan2(main.wind_dir.x, main.wind_dir.z)
		var a = up + 1.05
		var b = up - 1.05
		var da = Vector3(-sin(a), 0, -cos(a)).dot(to)
		var db = Vector3(-sin(b), 0, -cos(b)).dot(to)
		want = a if da > db + 4.0 * (1.0 if absf(angle_difference(a, main.boat.heading)) > 1.0 else -1.0) else b
	main.boat.heading = lerp_angle(main.boat.heading, want, clamp(2.0 * d, 0, 1))
	if int(t) % 5 == 0 and int(t) != int(t - d): print("t=%.0f ring=%d state=%s racetime=%.1f speed=%.1f pos=%s dist=%.0f msg=%s" % [t, main.race_index, main.race_state, main.race_time, main.boat.speed, main.boat.global_position.round(), to.length(), main.hud.banner.text.replace("\n", " | ")])
	if t > 4 and not shot:
		shot = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/race.png")
	if t > 150: print("timeout"); get_tree().quit()
