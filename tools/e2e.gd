extends Node
## Dev-only: plays the main story start to finish and checks the save.
var main
var t := 0.0
var step := 0
var log_lines := []
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	_load()
func _load():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func say(s): print("[e2e] ", s)
func _physics_process(d):
	t += d
	var p = main.player if is_instance_valid(main) else null
	match step:
		0:
			# grab each pearl by teleporting onto it
			for pe in get_tree().get_nodes_in_group("pearls"):
				p.global_position = pe.global_position
				break
			if main.pearls >= 3:
				say("all pearls: pearls=%d storm=%s" % [main.pearls, main.storm_spawned]); step = 1; t = 0
			elif t > 8: say("FAIL pearls=%d" % main.pearls); get_tree().quit(1)
		1:
			p.global_position = main.STORM_CENTER + Vector3(0, 3, 6)
			step = 2; t = 0
		2:
			p.invuln = 1.0
			var boss = null
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.size > 3: boss = e
			if boss:
				var to = boss.global_position - p.global_position; to.y = 0
				p.facing = to.normalized()
				if to.length() > 3.0:
					p.velocity.x = to.normalized().x * 7; p.velocity.z = to.normalized().z * 7
				if p.attack_timer <= 0.0 and to.length() < 4.5: p._attack()
				if int(t) != int(t - d): say("boss hp=%d dist=%.1f summoned=%d" % [boss.health, to.length(), boss.summoned])
			if main.boss_defeated:
				say("boss defeated at t=%.1f" % t); step = 3; t = 0
			elif t > 60: say("FAIL boss not defeated"); get_tree().quit(1)
		3:
			if t > 1.0:
				var f = FileAccess.open("user://gale_isles_save.json", FileAccess.READ)
				say("save: " + f.get_as_text())
				main.queue_free(); step = 4; t = 0
		4:
			if t > 0.5:
				_load(); step = 5; t = 0
		5:
			if t > 1.0:
				say("reloaded: pearls=%d boss_defeated=%s storm=%s pearl_nodes=%d objective='%s'" % [main.pearls, main.boss_defeated, main.storm_spawned, get_tree().get_nodes_in_group("pearls").size(), main.objective_text()])
				get_tree().quit()
