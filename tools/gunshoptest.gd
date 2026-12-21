extends Node
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	main.glass = 500
	for gun in ["Crossbow  (150 doubloons)", "Blunderbuss  (240 doubloons)"]:
		main._talk_shop()
		main.hud.dialog_input(true, 0)
		var idx: int = main.hud.dialog_options.find(gun)
		print("offer '", gun, "' at ", idx)
		main.hud.dialog_input(false, idx)
		main.hud.dialog_input(true, 0)
		print("owned=", main.weapons.owned, " current=", main.weapons.current, " glass=", main.glass)
		await get_tree().create_timer(0.3).timeout
	main._talk_shop()
	main.hud.dialog_input(true, 0)
	print("guns still offered: ", main.hud.dialog_options.filter(func(o): return "Crossbow" in o or "Blunderbuss" in o))
	main.hud.dialog_input(true, 0)
	for n in main.CHART_ISLES:
		if not main.visited.has(n): main.visited.append(n)
	main._talk_quill()
	for i in 5: main.hud.dialog_input(true, 0)
	print("after quill: owned=", main.weapons.owned, " quill_paid=", main.quill_paid)
	get_tree().quit()
