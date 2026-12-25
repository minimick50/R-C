extends RefCounted
## The moons and planets of every world in CC_WORLD, seen from the player's height at the landing, close (CC_FOV, 30) and as wide as the game shows it
func run(L) -> void:
	L.get_window().size = Vector2i(960, 540)
	for id in OS.get_environment("CC_WORLD").split(","):
		L.get_viewport().disable_3d = true
		var w = await L.level(id, {"wait": 1.5, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		await L.wait(0.7)
		L.hide_ui(true)
		L.get_viewport().disable_3d = false
		var far: Array = L.get_tree().root.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m is FarWorld)
		var i := 0
		for m in far:
			var from: Vector3 = w.player.global_position + Vector3.UP * 14.0
			var fov: float = maxf(rad_to_deg(atan((m.mesh as SphereMesh).radius / from.distance_to(m.global_position))) * 5.0, 12.0)
			var im = await L.cam("", from, m.global_position, fov, false)
			im.save_png("%s/m_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, i])
			if i == 0:
				im = await L.cam("", from, m.global_position - Vector3.UP * 170.0, 68.0, false)
				im.save_png("%s/m_%s_%d_wide.png" % [OS.get_environment("CC_SHOTS"), id, i])
			i += 1
		print("MOONS ", id, " ", i)
