extends RefCounted
## The end of the game for real: the photo, the cards, THE END, and back to the fair. Whole (CC_WHOLE=1) or with a key pressed every half second.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var w = await L.level("jubilee", {"wait": 3.0, "hud": true, "flags": ["jubilee_intro", "intro_done", "jubilee_free", "wheel_done"]})
	await L.skip()
	ShipScene.wanted = false
	BossReveal.wanted = true
	var p = w.player
	var pip_was: bool = w.pip.visible
	var t0 := Time.get_ticks_msec()
	Game.quests["the_big_top"] = {"stage": 2, "done": false, "counter": 0}
	w._final_talk()
	await L.wait(0.2)
	await L.skip()
	print("END talked: quest done %s, flag %s" % [Game.is_quest_done("the_big_top"), Game.flags.has("jubilee_done")])
	var t := 0.0
	var pages := {}
	var slow := 0
	var tick := t0
	while w._end_panel == null and t < 140.0:
		await L.get_tree().process_frame
		t += 1.0 / 60.0
		slow = maxi(slow, Time.get_ticks_msec() - tick)
		tick = Time.get_ticks_msec()
		if w._finale: pages[w._finale._at] = true
		if OS.get_environment("CC_WHOLE") == "" and int(t * 60.0) % 30 == 0:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.pressed = true
			Input.parse_input_event(e)
	print("END panel after %.1f s, %d pages, longest wait %d ms, busy %s, launching %s, 3D off behind it %s" % [t, pages.size(), slow, w._busy(), w._launching, L.get_viewport().disable_3d])
	await L.wait(1.5)
	w.close_end_panel()
	await L.wait(1.0)
	var before: Vector3 = p.global_position
	Input.action_press("move_forward")
	await L.wait(1.0)
	Input.action_release("move_forward")
	print("END closed: finale gone %s, 3D on %s, controls %s, weapon back %s, pip %s, rina %s, folk %s, tags %s, display %s, walks %.1f m, pose '%s'" % [not is_instance_valid(w._finale), not L.get_viewport().disable_3d,
		p.controls_enabled, not p.put_away, w.pip.visible == pip_was, w.npcs["rina"].visible, Townsfolk.here == null or Townsfolk.here.visible, NPC.tags, w.hud.canvas.visible, before.distance_to(p.global_position), p.model.pose])
	BossReveal.wanted = false
