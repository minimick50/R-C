extends Node
var main
var t := 0.0
var shots := 0
var out := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main._board_boat()
	main.boat.global_position = Vector3(40, 0, -30)
	main.boat.heading = -PI / 2
func _process(d):
	t += d
	var fins = get_tree().get_nodes_in_group("hittable").filter(func(n): return n.get_script() == main.SnapfinScript)
	var nearest = null
	for f in fins:
		if nearest == null or f.global_position.distance_to(main.boat.global_position) < nearest.global_position.distance_to(main.boat.global_position):
			nearest = f
	if nearest:
		var to = nearest.global_position - main.boat.global_position
		main.cam_rig.yaw = atan2(-to.x, -to.z)
		main.cam_rig.idle_look = 0
		if t > 1.0 and main.cannon_cooldown <= 0.0 and to.length() < 40:
			# lead the shot for distance
			main._fire_cannon(); shots += 1
			print("%.1f fire dist=%.1f fin_hp=%d player_hp=%d glass=%d" % [t, to.length(), nearest.health, main.player.health, main.glass])
	if abs(t - 2.5) < d:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "sea_combat.png")
	if t > 8: 
		print("end fins=%d hp=%d glass=%d" % [fins.size(), main.player.health, main.glass]); get_tree().quit()
