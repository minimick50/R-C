extends RefCounted
## Goes through the lessons of a new game: does what each card asks, and says which card came when. With CC_PICT it takes pictures of them.
func _shot(L, n: String) -> void:
	if OS.get_environment("CC_PICT") != "":
		await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/coach_%s.png" % [OS.get_environment("CC_SHOTS"), n])

func run(L) -> void:
	var w = await L.level("jungle", {"wait": 1.0, "hud": true, "flags": ["intro_done"]})
	await L.skip()
	var p = w.player
	var c: Coach = w.hud.get_node("Coach")
	print("COACH before: ", c._id, " shown ", c.visible)
	Game.weapons.clear()
	p.current_weapon = ""
	Game.flags["coach"] = 1
	var seen := []
	var does := {"move": ["move_forward"], "look": [], "jump": ["jump"], "sprint": ["sprint", "move_back"], "fire": ["fire"], "aim": ["aim"], "melee": ["melee"], "dodge": ["dodge"], "swap": ["weapon_next"], "map": ["map"]}
	var t := 0.0
	var foe: Node3D
	while int(Game.flags["coach"]) == 1 and t < 100.0:
		await L.wait(0.3)
		t += 0.3
		if c._id == "" and seen.size() == 4 and Game.weapons.is_empty():
			print("COACH waits for the weapons")
			for id in ["blaster", "hammer"]: Game.give_weapon(id)
			p.equip("blaster")
		elif c._id == "" and seen.size() == 7 and foe == null:
			foe = Enemy.create("scrapper", p.global_position + Vector3(6, 0.5, 0))
			w.add_child(foe)
			foe.set_physics_process(false)
		elif c._id == "" and seen.size() == 8 and Game.weapons.size() == 2:
			foe.queue_free()
			Game.give_weapon("crossbow")
		elif c._id == "" and seen.size() == 9 and Game.quest_stage("touchdown") < 1:
			Game.quests["touchdown"] = {"stage": 1, "done": false, "counter": 0}
		if c._id == "" or c._id in seen or c._show < 0.9:
			continue
		seen.append(c._id)
		print("COACH card ", c._id, ": ", Coach.keys(c._id), " ", c._what, " at ", snappedf(t, 0.1), " s")
		await _shot(L, c._id)
		if c._id == "look":
			p.yaw += 1.3
			continue
		for k in 4:
			for a in does[c._id] if does.has(c._id) else []:
				Input.action_press(a)
			await L.wait(0.7 if c._id in ["move", "sprint", "fire", "aim"] else 0.12)
			for a in does.get(seen[-1], []):
				Input.action_release(a)
			await L.wait(0.1)
			if c._done_t > 0.0:
				await _shot(L, c._id + "_done")
				break
		if w.menus.is_open():
			w.menus.close()
	print("COACH over: ", Game.flags["coach"], " after ", seen.size(), " of ", Coach.CARDS.size(), " cards, ", snappedf(t, 0.1), " s of waiting; learnt ", Game.flags.keys().filter(func(k): return String(k).begins_with("coach_")).size())
