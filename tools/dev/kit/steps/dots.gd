extends RefCounted
## Broken pixels anywhere in CC_WORLD: from places spread over the map, looking three ways, with edge smoothing on. A dot that is black (or has lost a colour
## altogether) among bright ones is one; each view that has any is saved, the dots ringed.
func run(L) -> void:
	L.get_window().size = Vector2i(640, 360)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 4.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	L.hide_ui(true)
	RenderingServer.render_loop_enabled = false
	L.get_viewport().disable_3d = false
	L.get_viewport().msaa_3d = Viewport.MSAA_4X
	var all: Array[Vector3] = []
	for g: String in ["npc", "enemy", "pickup", "interactable", "crate"]:
		for n in L.get_tree().get_nodes_in_group(g):
			if n is Node3D and n.is_inside_tree() and n.global_position.length() < 420.0: all.append(n.global_position)
	var places: Array[Vector3] = [w.player.global_position]
	while places.size() < 8 and not all.is_empty():
		var best := all[0]
		var far := -1.0
		for p in all:
			var near := INF
			for q in places: near = minf(near, p.distance_to(q))
			if near > far:
				far = near
				best = p
		places.append(best)
	var cam := Camera3D.new()
	cam.far = w.player.camera.far
	cam.fov = 60.0
	w.add_child(cam)
	var found := 0
	var views := 0
	for p in places:
		w.player.global_position = p + Vector3.UP * 0.5
		w.player.velocity = Vector3.ZERO
		await L.wait(0.6)
		for k in 3:
			var a := k * TAU / 3.0 + 0.4
			cam.global_position = p + Vector3.UP * 3.0
			cam.look_at(cam.global_position + Vector3(sin(a), -0.1, cos(a)))
			cam.current = true
			RenderingServer.render_loop_enabled = true
			await L.get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img: Image = L.get_viewport().get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			img.convert(Image.FORMAT_RGB8)
			var data := img.get_data()
			var hits: Array[Vector2i] = []
			for y in range(3, 357):
				for x in range(3, 637):
					var i := (y * 640 + x) * 3
					var low := mini(data[i], mini(data[i + 1], data[i + 2]))
					if low > 2: continue
					# All round it, next to it and three dots away, the same colour channel is well lit: specks of shade have a soft edge
					var c := 0 if data[i] == low else (1 if data[i + 1] == low else 2)
					var least := 255
					for o in [-3 * 640 - 3, -3 * 640, -3 * 640 + 3, -3, 3, 3 * 640 - 3, 3 * 640, 3 * 640 + 3, -641, -640, -639, -1, 1, 639, 640, 641]:
						least = mini(least, data[(y * 640 + x + o) * 3 + c])
					if least > 70: hits.append(Vector2i(x, y))
			views += 1
			if hits.size():
				found += hits.size()
				print("DOTS %s: %d at %s looking %d, e.g. %s" % [id, hits.size(), p.snapped(Vector3.ONE), int(rad_to_deg(a)), hits.slice(0, 3)])
				var big := img.duplicate() as Image
				for h in hits.slice(0, 40):
					for q in 24:
						var r: Vector2i = h + Vector2i(Vector2.from_angle(q * TAU / 24.0) * 7.0)
						if r.x >= 0 and r.y >= 0 and r.x < 640 and r.y < 360: big.set_pixelv(r, Color.RED)
				L.sheet_add(big, 640)
	print("DOTS %s: %d broken pixels in %d views" % [id, found, views])
	if found: L.sheet_save("dots_" + id, 3)
