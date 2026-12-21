extends Node
var main
var t := 0.0
var rec
func _ready():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		print("records: ", main.spawn_records.size())
		rec = main.spawn_records[0]
		print("first record node valid=", is_instance_valid(rec.node), " pos=", rec.pos)
		rec.node.die(false) if rec.node.has_method("die") else rec.node.hit(Vector3.FORWARD, 99)
		main.player.global_position = rec.pos + Vector3(0, 2, 10)
	if t > 3.5 and not has_meta("b"):
		set_meta("b", 1)
		rec.dead_t = main.RESPAWN_TIME + 1.0
		print("close by: node valid after tick? ", is_instance_valid(rec.node))
	if t > 6.0 and not has_meta("c"):
		set_meta("c", 1)
		print("still not respawned while player near: ", not is_instance_valid(rec.node) or rec.node.dead)
		main.player.global_position = Vector3(0, 3, 0) if rec.pos.length() > 80 else Vector3(170, 3, 150)
	if t > 9.0:
		print("respawned when far: ", is_instance_valid(rec.node) and not rec.node.dead and rec.node.is_inside_tree())
		get_tree().quit()
