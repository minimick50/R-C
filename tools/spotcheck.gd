extends Node
func _ready():
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	var pts := []
	for i in main.islands: pts.append([i.name, i.pos])
	for g in ["whirlpools", "salvage", "bottles", "sloops", "chests"]:
		for n in get_tree().get_nodes_in_group(g): pts.append([g, n.global_position])
	for n in main.get_children():
		if n is Node3D and n.global_position.length() > 60 and n.global_position.y < 5 and n.global_position.y > -3:
			pts.append([n.name, n.global_position])
	for c in [Vector3(-150, 0, -150), Vector3(110, 0, 250), Vector3(-210, 0, -110), Vector3(-30, 0, 260), Vector3(90, 0, -260), Vector3(-260, 0, 150)]:
		var best := 9999.0
		var who = ""
		for p in pts:
			var d: float = Vector2(p[1].x - c.x, p[1].z - c.z).length()
			if d < best:
				best = d
				who = p[0]
		print(c, " nearest ", who, " at ", int(best))
	get_tree().quit()
