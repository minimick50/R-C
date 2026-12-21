extends Node
var main
func pick(i: int) -> void:
	var cb: Callable = main.hud.dialog_callback
	main.hud.dialog_panel.visible = false
	main.state = "play"
	cb.call(i)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	var w = main.weapons
	w.owned = ["Flintlock", "Crossbow", "Blunderbuss"]
	print("flint base dmg=", w.spec("Flintlock").get("damage", 2), " xbow reload=", w.spec("Crossbow").reload)
	main.fort_freed = true
	main.glass = 120
	main._talk_tess()
	print("tess opts=", main.hud.dialog_options)
	pick(1)
	print("gun work opts=", main.hud.dialog_options)
	pick(1)
	print("after poor buy: upgraded=", w.upgraded, " glass=", main.glass)
	main._talk_tess(); pick(1); pick(0)
	print("after flint buy: upgraded=", w.upgraded, " glass=", main.glass, " label=", w.label("Flintlock"))
	print("flint dmg=", w.spec("Flintlock").damage, " speed=", w.spec("Flintlock").speed, " base untouched=", w.SPECS["Flintlock"].has("damage"))
	main.glass = 500
	main._talk_tess(); pick(1); pick(0)
	main._talk_tess(); pick(1); pick(0)
	print("upgraded=", w.upgraded, " glass=", main.glass)
	print("xbow reload=", w.spec("Crossbow").reload, " pierce=", w.spec("Crossbow").pierce, " bb range=", w.spec("Blunderbuss").range)
	main._talk_tess(); pick(1)
	print("all done msg pages=", main.hud.dialog_pages)
	main.hud.dialog_panel.visible = false
	main.state = "play"
	w.current = "Flintlock"
	w.cooldown = 0.0
	var sp: Dictionary = w.spec("Flintlock")
	var node = w._spawn(sp, main.player.global_position + Vector3.UP * 2.0, Vector3.FORWARD)
	var dmg: int = node.damage
	print("spawned shot damage=", dmg)
	main.save_game()
	main.weapons.upgraded = []
	main._load_game()
	print("after reload: upgraded=", main.weapons.upgraded)
	get_tree().quit()
