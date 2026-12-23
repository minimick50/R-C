extends RefCounted
## Opens a world and uses its landing place: reads the notice board, talks to the port hand three times, and walks from the
## ship to the road to see that nothing stands in the way.
func run(L) -> void:
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.5, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var p = w.get_node("Landing")
	for e in L.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	for n in p.find_children("*", "Node3D", true, false):
		if not is_instance_valid(n) or not (n is Interactable):
			continue
		for k in (3 if n.prompt.begins_with("Talk") else 1):
			n.interact()
			var said: Array = w.dialogue._lines.map(func(x): return x[1])
			print("LANDING %s '%s' -> %s" % [id, n.prompt, said])
			w.dialogue._end()
			await L.wait(0.2)
	var d: Array = Landing.PORTS[p.world]
	if d.size() > 11:
		return
	var out: Vector2 = ((d[4] as Vector2) - p.at).normalized()
	var from: Vector2 = p.at + out * 8.6
	w.player.global_position = Vector3(from.x, Terrain.height_at(from.x, from.y) + 0.5, from.y)
	var to: Vector2 = d[4]
	var t := 0.0
	while t < 8.0 and Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(to) > 1.5:
		w.player.yaw = atan2(-(to.x - w.player.global_position.x), -(to.y - w.player.global_position.z))
		Input.action_press("move_forward")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	print("LANDING %s walked out to the road in %.1f s, %s" % [id, t, "clear" if t < 7.9 else "BLOCKED at %s" % w.player.global_position.round()])
