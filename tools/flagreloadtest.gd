extends Node
var main
var t := 0.0
var step := 0
func _ready():
	var f = FileAccess.open("user://gale_isles_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"pearls": ["east"], "bounty_claimed": true, "flagship_beaten": true, "chests": [], "sloops_sunk": 5}))
	f.close()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func chest():
	for c in main.get_children():
		if c.get_script() == main.ChestScript and c.chest_id == "flagship": return c
func _process(d):
	t += d
	var m = main
	var p = m.player
	match step:
		0:
			if t > 1.0:
				var fs = m.flagship
				print("flagship exists=%s phase=%s chest=%s guns_hittable=%d" % [is_instance_valid(fs), fs.phase if fs else "", chest() != null, fs.guns.filter(func(g): return g.is_in_group("hittable")).size() if fs else -1])
				p.global_position = Vector3(0, 3, 3)
				m._board_boat()
				m.boat.global_position = fs.global_position + Vector3(9, 0, 1)
				step = 1; t = 0
		1:
			if t > 0.5:
				print("can_board=", m.flagship.can_board())
				m.flagship.board()
				step = 2; t = 0
		2:
			if t > 1.0:
				print("on deck y=%.2f captain=%s phase=%s" % [p.global_position.y, m.flagship.captain != null, m.flagship.phase])
				var hp0 = p.max_health
				chest().open()
				step = 3; t = 0
				set_meta("hp0", hp0)
		3:
			if t > 2.0:
				for i in 6: m.hud.dialog_input(true, 0)
				print("max_hp %d -> %d" % [get_meta("hp0"), p.max_health])
				m.save_game()
				var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved chests=", data.chests)
				m.queue_free()
				main = load("res://main.tscn").instantiate()
				add_child(main)
				main.start_game()
				step = 4; t = 0
		4:
			if t > 1.0:
				print("after reload flagship exists=", is_instance_valid(main.flagship))
				get_tree().quit()
