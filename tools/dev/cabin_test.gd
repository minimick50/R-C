extends RefCounted
## Walks round the inside of the Tuppence with real input, tries everything in it, and leaves both ways.  CC_WORLD is the level.

var L
var w
var p

func go(to: Vector3, near := 0.5, limit := 6.0) -> bool:
	var t := 0.0
	while t < limit and Vector2(to.x - p.global_position.x, to.z - p.global_position.z).length() > near:
		var d: Vector3 = to - p.global_position
		p.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		await L.get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	return t < limit

func talk() -> int:
	var n: int = w.dialogue._lines.size() if w.dialogue.active else 0
	for i in 40:
		if not w.dialogue.active:
			break
		await L.skip()
		await L.get_tree().process_frame
	await L.wait(0.4)
	return n

func run(_L) -> void:
	L = _L
	var id := OS.get_environment("CC_WORLD")
	w = await L.level(id, {"wait": 0.8, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	Game.quests["touchdown"] = {"stage": 2, "done": true, "counter": 0}
	Game.quests["um_verdance"] = {"stage": 2, "done": true, "counter": 0}
	p = w.player
	var c = w.get_node_or_null("Cabin")
	if c == null:
		print("WALK no cabin on ", id)
		return
	var hatch: Vector3 = (w.markers["ship_hatch"] as Node3D).global_position
	p.global_position = hatch + Vector3(-3.0, 0.4, 0)
	p.velocity = Vector3.ZERO
	await L.wait(0.5)
	var best: Node3D = null
	for n in L.get_tree().get_nodes_in_group("interactable"):
		if n.global_position.distance_to(p.global_position) < n.radius and (not n.condition.is_valid() or n.condition.call()):
			if best == null or n.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position):
				best = n
	print("WALK at the hatch: floor %s, prompt '%s'" % [p.is_on_floor(), best.prompt if best else "none"])
	var before: Vector3 = p.global_position
	c.enter()
	await L.wait(1.8)
	var r: Node3D = c.room
	var bad := 0
	for spot in [["rug", Vector3(0, 0, 4.4)], ["wardrobe", Vector3(-2.2, 0, 4.1)], ["weapons", Vector3(2.6, 0, 4.4)], ["bunk", Vector3(-1.6, 0, 7.6)], ["galley", Vector3(2.2, 0, 8.2)], ["globes", Vector3(-2.4, 0, 12.2)], ["letters", Vector3(2.6, 0, 12.2)], ["table", Vector3(-1.4, 0, 14.0)], ["cockpit", Vector3(0, 0, c.LONG + 1.6)]]:
		var ok := await go(r.to_global(spot[1]))
		if not ok:
			bad += 1
			print("WALK ", spot[0], " STUCK at ", r.to_local(p.global_position))
	print("WALK round the cabin: %d places stuck, on the floor %s, height %.2f" % [bad, p.is_on_floor(), r.to_local(p.global_position).y])
	var tried := 0
	for n in r.get_children():
		if n is Interactable:
			var reach: bool = n.global_position.distance_to(p.global_position) < 99.0
			if n.prompt.begins_with("Step") or n.prompt.begins_with("Choose where"):
				continue
			Game.health = 10.0
			n.action.call()
			await L.wait(2.6 if n.prompt.begins_with("Rest") else 0.3)
			var lines := await talk()
			var menu: bool = w.menus.is_open()
			w.menus.close()
			await L.wait(0.3)
			tried += 1
			print("STORY '%s': %d lines, menu %s, health %.0f" % [n.prompt, lines, menu, Game.health])
	print("STORY tried ", tried, " things; a save would put him %.1f from the hatch" % Game.player_position.distance_to(hatch))
	c.leave(Callable(w, "_on_ship_hatch"))
	await L.wait(2.0)
	print("STORY left by the map table: room gone %s, asked where to fly %s, %.1f from where he went in, floor %s" % [c.room == null, w.dialogue.active, p.global_position.distance_to(before), p.is_on_floor()])
	print("FRONTIER CABIN DONE ", id)
