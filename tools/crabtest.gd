extends Node
var main
var t := 0.0
var out := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var shot := false
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.player.global_position = Vector3(-110, 3, -40) + Vector3(-2, 0, 0)
func _process(d):
	t += d
	for f in get_tree().get_nodes_in_group("projectiles"):
		var dd = f.global_position - main.player.global_position
		if dd.length() < 2.4 and not f.reflected and main.player.attack_timer <= 0.05:
			main.player.facing = Vector3(dd.x, 0, dd.z).normalized()
			main.player._attack()
			print("%.1f swing at ball, reflected=%s" % [t, f.reflected])
	if t > 3.0 and not shot:
		shot = true
		main.hud.map_open = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "map.png")
		main.hud.map_open = false
	if abs(t-5.0) < d:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "crab.png")
	if t > 14:
		var crabs = 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.get_script() == main.CrabScript and e.global_position.distance_to(Vector3(-110,0,-40)) < 20: crabs += 1
		print("end hp=%d crabs_left_west=%d" % [main.player.health, crabs]); get_tree().quit()
