extends RefCounted
# CC_SPOTS "world:sign text;sign text|world:..." : each sign from 6 m in front of it, at eye height
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(480, 320)
	for part in OS.get_environment("CC_SPOTS").split("|"):
		var id := part.get_slice(":", 0)
		var w = await L.level(id, {"wait": 4.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		w.player.set_physics_process(false)
		var cam := Camera3D.new(); w.add_child(cam); cam.fov = 60; cam.far = 1500
		var k := 0
		for t in part.get_slice(":", 1).split(";"):
			for l in w.find_children("*", "Label3D", true, false):
				if not (l as Label3D).text.begins_with(t) or l.billboard != 0: continue
				var out: Vector3 = l.global_basis.z.normalized()
				var c: Vector3 = l.global_position + out * float(OS.get_environment("CC_FAR") if OS.has_environment("CC_FAR") else "8")
				w.player.global_position = c + Vector3(0, 30, 0)
				await L.wait(0.4)
				cam.global_position = Vector3(c.x, maxf(l.global_position.y - 3.0, Terrain.height_at(c.x, c.z) + 1.8), c.z)
				cam.look_at(l.global_position)
				for i in 2:
					cam.current = true
					L.get_viewport().disable_3d = false
					await L.get_tree().process_frame
					await RenderingServer.frame_post_draw
				L.get_viewport().get_texture().get_image().save_png("%s/g_%s_%02d.png" % [OS.get_environment("CC_SHOTS"), id, k])
				L.get_viewport().disable_3d = true
				k += 1
				break
