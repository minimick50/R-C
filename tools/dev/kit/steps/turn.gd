extends RefCounted
## Somebody standing about in a town while Jax walks round behind them: how far the head and the body have turned, and whether the feet step
func run(L) -> void:
	L.get_viewport().disable_3d = true
	Game.new_game()
	Game.in_menu = false
	Game.location = "haven"
	Game.flags["haven_intro"] = true
	Game.flags["intro_done"] = true
	L.get_tree().change_scene_to_file("res://scenes/haven.tscn")
	for k in 20:
		await L.get_tree().process_frame
	var p = L.get_tree().get_first_node_in_group("player")
	p.set_physics_process(false)
	var n = null
	for q in L.get_tree().get_nodes_in_group("npc"):
		if not q.wander and q.model and q.is_visible_in_tree():
			n = q
			break
	print("TURN ", n.display_name)
	var base: float = n.model.rotation.y
	for leg in [[0.5, "beside"], [2.6, "behind"], [-1.2, "other side"]]:
		p.global_position = n.global_position + Basis(Vector3.UP, base + leg[0]) * Vector3(0, 0, 3.0)
		var row := []
		for k in 90:
			await L.get_tree().process_frame
			if k % 12 == 0:
				row.append("body %+.2f head %+.2f step %.2f" % [angle_difference(base, n.model.rotation.y), n.model._rig._watch.x, n.model._rig._shuffle])
		print("TURN ", leg[1], " at %+.1f: " % leg[0], " | ".join(row))
	print("TURN Jax watches ", p.model.watching == n.model)
