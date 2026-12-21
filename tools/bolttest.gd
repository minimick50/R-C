extends Node
var main

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	var c: Vector3 = main.EMBER_POS
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(c) < 40: e.queue_free()
	var brz: Array = get_tree().get_nodes_in_group("braziers")
	var src = brz.filter(func(b): return b.eternal)[0]
	var cold = brz.filter(func(b): return not b.eternal and not b.lit)[0]
	main.player.global_position = c + Vector3(-5, 2.5, 7)
	await get_tree().create_timer(0.4).timeout
	var s1 = await fire_through(src, cold)
	print("bolt aflame after eternal: ", s1)
	print("cold brazier lit: ", cold.lit)
	var br = get_tree().get_nodes_in_group("brambles")[0]
	var s2 = await fire_through(src, br)
	await get_tree().create_timer(0.3).timeout
	print("bramble burning: ", br.burning if is_instance_valid(br) else "freed")
	var other = get_tree().get_nodes_in_group("brambles").filter(func(b): return not b.burning)[0]
	await fire_through(null, other)
	print("plain bolt burns bramble (want false): ", other.burning)
	get_tree().quit()


func fire_through(a, b):
	var bc: Vector3 = b.global_position + Vector3.UP * float(b.get_meta("hit_offset", 0.6 * (b.size if "size" in b else 1.0)))
	var start: Vector3
	if a != null:
		var ac: Vector3 = a.global_position + Vector3.UP * float(a.get_meta("hit_offset", 0.6 * a.size))
		start = ac - (bc - ac).normalized() * 3.0
	else:
		start = bc + Vector3(3, 0.3, 0)
	var s = main.weapons._spawn(main.weapons.SPECS["Crossbow"], start, (bc - start).normalized())
	s.gravity = 0.0
	s.life = 3.0
	var flamed := false
	for i in 120:
		await get_tree().physics_frame
		if not is_instance_valid(s): break
		flamed = flamed or s.aflame
	return flamed
