extends RefCounted
## The two far corners of the Boneyard: the Rust Home from two sides and a talk with each of the three; the casting floor before, during and after a pour
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(960, 540)
	var w = await L.level("kaldra", {"wait": 2.0, "hud": true, "flags": ["kaldra_intro", "intro_done", "bone_in"]})
	await L.skip()
	var f = Frontier.here
	var shot := func(name: String, from: Vector3, to: Vector3):
		L.get_viewport().disable_3d = false
		var im = await L.cam("", from, to, 58.0, false)
		im.save_png("%s/k_%s.png" % [OS.get_environment("CC_SHOTS"), name])
	var c: Vector3 = f.at(84, 68)
	var to_mid: Vector3 = (f.at(40, 24) - c).normalized()
	w.player.global_position = c + to_mid * 11.0 + Vector3.UP * 0.5
	await L.wait(2.0)
	if OS.get_environment("CC_QUICK") == "": L.smooth()
	await shot.call("home_a", c + to_mid * 14.0 + Vector3.UP * 4.0, c + Vector3.UP * 1.2)
	for r in w.find_children("*", "OldRobot", true, false):
		var fwd: Vector3 = r.global_basis.z
		w.player.global_position = r.global_position + fwd * 2.6 + Vector3.UP * 0.2
		await L.wait(0.8)
		await shot.call("bot_%s" % r._name.text.get_slice("\n", 0).to_lower().replace(" ", "_"), r.global_position + fwd * 3.6 + fwd.cross(Vector3.UP) * 1.8 + Vector3.UP * 1.7, r.global_position + Vector3.UP * 0.9)
		var talk = r.find_children("*", "Interactable", true, false)[0]
		talk.action.call()
		await L.wait(1.0)
		RenderingServer.render_loop_enabled = true
		L.hide_ui(false)
		w.player.camera.make_current()
		for k in 3: await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		L.get_viewport().get_texture().get_image().save_png("%s/k_talk_%s.png" % [OS.get_environment("CC_SHOTS"), r._name.text.get_slice(" ", 0).get_slice("\n", 0).to_lower()])
		L.get_viewport().disable_3d = true
		await L.skip()
		await L.wait(0.3)
		await L.skip()
	print("CORNERS rust_home ", Game.flags.has("rust_home"))
	var cast = f.get_node("Castery")
	var o: Vector3 = cast.global_position
	var out: Vector3 = cast.global_basis.z
	w.player.global_position = cast.to_global(Vector3(4.6, 0.5, 3.4))
	await L.wait(1.0)
	await shot.call("cast_a", o + out * 17.0 + out.cross(Vector3.UP) * 5.0 + Vector3.UP * 5.0, o + Vector3.UP * 3.4)
	L.get_viewport().disable_3d = true
	for i in cast.find_children("*", "Interactable", true, false):
		if i.prompt == "Pull the lever": i.action.call()
	await L.wait(4.0)
	await shot.call("cast_b", o + out * 13.0 + out.cross(Vector3.UP) * -5.0 + Vector3.UP * 4.0, o + Vector3.UP * 2.6)
	L.get_viewport().disable_3d = true
	await L.wait(6.2)
	await shot.call("cast_c", o + out * 13.0 + out.cross(Vector3.UP) * -5.0 + Vector3.UP * 4.0, o + Vector3.UP * 2.6)
	L.get_viewport().disable_3d = true
	await L.wait(12.0)
	print("CORNERS bone_cast ", Game.flags.has("bone_cast"), " busy ", cast._busy)
