extends Node
var main
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		print("fresh completion: ", main.completion())
		var m = main
		m.pearls = 3; m.boss_defeated = true
		m.opened_chests = []
		for i in 27: m.opened_chests.append("c%d" % i)
		m.rocks_broken = ["a","b","c"]; m.arena_won = true; m.sky_cleared = true; m.has_boomerang = true
		m.phantom_sunk = true; m.cave_cleared = true; m.has_glider = true
		m.feathers = []; for i in 12: m.feathers.append("f%d" % i)
		m.salvaged = [1,2,3,4,5,6]; m.stacks_broken = ["a","b","c","d"]; m.bottles = [1,2,3,4,5]; m.bottle_reward = true
		m.fish_log = {"sardine":1,"snapper":1,"moonfish":1,"galefish":1}; m.fish_reward = true; m.race_won = true
		m.has_bombs = true; m.swift_sail = true; m.shop_hearts = 1
		m.quill_paid = true; m.tide_slain = true; m.vault_cleared = true; m.fort_towers = ["a","b","c"]; m.fort_freed = true; m.gallery_won = true; m.has_grapple = true; m.hold_cleared = true; m.reach_cleared = true; m.voyages_done = 5; m.wanted_done = ["maddox", "vey", "rook"]; m.treasure_chart = true; m.moon_charm = true; m.nyx_heart = true
		print("almost: ", m.completion())
		m.save_game()
	if t > 1.5 and not has_meta("b"):
		set_meta("b", 1)
		print("golden before last item: ", main.golden)
		main.shop_hearts = 2
		main.save_game()
	if t > 2.2 and not has_meta("c"):
		set_meta("c", 1)
		print("golden after: ", main.golden, " dialog=", main.hud.dialog_open, " log first line: ", main.progress_text().split("\n")[0])
		main._board_boat()
		main.cam_rig.yaw = PI * 0.6
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/golden.png")
		get_tree().quit()
