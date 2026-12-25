extends RefCounted
## Bo's van on the south trail of Verdance: the driver hides while its four robots stand, climbs out when they are gone, pays once, and is
## to be found in Mossgate afterwards. With pictures if anything is being drawn.
func run(L) -> void:
	var draw := DisplayServer.get_name() != "headless"
	L.get_window().size = Vector2i(800, 450)
	L.get_viewport().disable_3d = true
	var w = await L.level("jungle", {"wait": 2.0, "flags": ["intro_done"]})
	await L.skip()
	Game.flags.erase("van_saved")
	var van: FruitVan = w.find_children("*", "FruitVan", true, false)[0]
	var robots: Array = van._robots.duplicate()
	print("VAN state ", van._state, " robots ", robots.size(), " at ", van.global_position.round())
	var at := func(p: Vector3, name: String) -> void:
		if not draw:
			return
		L.get_viewport().disable_3d = false
		L.hide_ui(true)
		var im = await L.cam("", p, van.global_position + Vector3(0, 1.4, 0), 55.0, false)
		im.save_png("%s/%s.png" % [OS.get_environment("CC_SHOTS"), name])
		L.get_viewport().disable_3d = true
	for r in robots:
		r.set_physics_process(false)
	w.player.respawn(Vector3(1.0, Terrain.height_at(1.0, 108.0) + 0.2, 108.0), PI)
	await L.wait(1.5)
	print("VAN near ", van._state)
	await at.call(Vector3(2.0, 4.6, 101.0), "v_0")
	await at.call(Vector3(5.0, 4.2, 98.5), "v_1")
	for r in robots:
		r.set_physics_process(true)
		r.take_damage(9999.0, r.global_position + Vector3(0, 0, 2), "blaster")
	await L.wait(3.4)
	print("VAN after ", van._state, " driver out ", van._nettie != null)
	w.player.respawn(van._nettie.global_position + Vector3(-2.2, 0.3, 1.0), PI * 0.5)
	await L.wait(1.0)
	await at.call(van._nettie.global_position + Vector3(-5.5, 2.4, 1.5), "v_2")
	var had: int = Game.credits
	van._talk()
	await L.wait(0.5)
	await L.skip()
	await L.wait(0.5)
	print("VAN paid ", Game.credits - had, " flag ", Game.flags.has("van_saved"))
	had = Game.credits
	van._talk()
	await L.wait(0.3)
	await L.skip()
	print("VAN second time ", Game.credits - had)
	w = await L.level("jungle", {"wait": 2.0, "flags": ["intro_done", "van_saved"]})
	var there = w.find_children("*", "NPC", true, false).filter(func(n): return n.display_name == "Nettie")
	print("VAN later: vans ", w.find_children("*", "FruitVan", true, false).size(), " Nettie at ", there[0].global_position.round() if there.size() == 1 else "NOWHERE")
	if draw:
		L.get_viewport().disable_3d = false
		L.hide_ui(true)
		var im = await L.cam("", there[0].global_position + Vector3(-1.5, 2.0, 6.0), there[0].global_position + Vector3(1.8, 1.2, -1.5), 55.0, false)
		im.save_png("%s/v_3.png" % OS.get_environment("CC_SHOTS"))
