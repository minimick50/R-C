extends Node
var main
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	var all: Array = get_tree().get_nodes_in_group("braziers")
	print("reload solved=", main.ember_solved, " braziers lit=", all.filter(func(b): return b.lit).size(), "/", all.size())
	var ch = get_tree().get_nodes_in_group("chests").filter(func(x): return x.chest_id == "ember_vault")[0]
	print("chest opened=", ch.opened)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main.queue_free()
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	var b = get_tree().get_nodes_in_group("braziers").filter(func(x): return not x.eternal)[0]
	b.ignite(true)
	b.burn = 0.2
	await get_tree().create_timer(0.5).timeout
	print("burnt out: ", not b.lit, " fire decays: ", main.boom_fire)
	main.boom_fire = 1.0
	await get_tree().create_timer(1.2).timeout
	print("fire after 1.2s: ", main.boom_fire)
	get_tree().quit()
