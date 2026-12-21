extends Node
var main
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(120.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.fort_freed = true
	main.reach_cleared = true
	var c = main.caches
	var seen := {}
	for isl in main.islands:
		if c.ISLES.has(isl.name) and not seen.has(isl.name):
			seen[isl.name] = true
			var sp: Vector3 = c._pick_spot(isl)
			c.start_dig(isl.name, sp)
			main.player.global_position = sp + (Vector3(isl.pos.x, sp.y, isl.pos.z) - sp).normalized() * 3.0 + Vector3.UP
			main.player.velocity = Vector3.ZERO
			await get_tree().create_timer(1.2).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "spot_" + str(seen.size()) + ".png")
			print(isl.name, " ", sp)
	get_tree().quit()
