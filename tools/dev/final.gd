extends RefCounted
func run(L) -> void:
	var s = await L.arena(Vector3(0, 0, 6))
	var p = L.w.find_children("*", "Player", true, false)
	var pl = p[0] if p.size() else L.get_tree().get_nodes_in_group("player")[0]
	for d in [["trooper", -2.0], ["bulwark", 1.5], ["scrapper", 3.5]]:
		s.add_child(Enemy.create(d[0], Vector3(d[1], 0.2, -4)))
	pl.equip("blaster")
	Input.action_press("aim")
	Input.action_press("fire")
	pl.yaw = 0.0
	await L.wait(1.2)
	L.sheet_add(await L.cam("", Vector3(3.2, 1.9, 7.5), Vector3(0, 1.2, 4.5), 45.0, false), 800)
	L.sheet_add(await L.cam("", Vector3(1.5, 2.2, 9.5), Vector3(0, 1.0, -3), 50.0, false), 800)
	Input.action_release("fire")
	Input.action_release("aim")
	var w = await L.level("jungle")
	L.sheet_add(await L.play("", w.player.global_position, rad_to_deg(w.player.yaw), -4.0, 0.6, false), 800)
	L.sheet_add(await L.play("", Vector3(12, NAN, -3), 120.0, -4.0, 0.6, false), 800)
	await L.sheet_save("final", 2)
