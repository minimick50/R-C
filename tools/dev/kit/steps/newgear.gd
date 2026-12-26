extends RefCounted
## The scene for a new weapon or gadget. CC_GEAR: "id|text|r,g,b|held"
func run(L) -> void:
	L.get_window().size = Vector2i(960, 540)
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 3.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var g := OS.get_environment("CC_GEAR").split("|")
	var p = w.player
	if g[0] != "":
		Game.give_weapon(g[0])
		p.equip(g[0])
	var c := g[2].split_floats(",")
	ShipScene.wanted = false
	BossReveal.wanted = true
	if OS.has_environment("CC_BY"): p.respawn(w.npcs[OS.get_environment("CC_BY")].global_position + w.npcs[OS.get_environment("CC_BY")].model.global_basis.z * 2.0 + Vector3.UP * 0.1, w.npcs[OS.get_environment("CC_BY")].model.global_rotation.y + PI)
	await L.wait(0.6)
	var done := [false]
	var go := func():
		await w._got(g[1], Color(c[0], c[1], c[2]), g[3] == "1")
		done[0] = true
	L.get_viewport().disable_3d = true
	go.call()
	var n := 0
	var shots := [20, 60, 130, 185]
	if OS.has_environment("CC_FEW"): shots = [44, 120]
	while not done[0] and n < 400:
		var now := n in shots
		if now:
			L.get_viewport().disable_3d = false
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
			L.get_viewport().get_texture().get_image().save_png("%s/n_%s_%03d.png" % [OS.get_environment("CC_SHOTS"), id, n])
			L.get_viewport().disable_3d = true
		n += 1
		await L.get_tree().process_frame
	L.get_viewport().disable_3d = true
	print("GEAR frames ", n, " done ", done[0], " controls ", p.controls_enabled, " launching ", w._launching)
