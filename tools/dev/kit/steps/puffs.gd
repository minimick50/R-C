extends RefCounted
## What dust and smoke look like: steps, a landing, a slam, a wreck going up, a big explosion; three moments of each
func run(L) -> void:
	L.get_window().size = Vector2i(1500, 420)
	var s = await L.arena(Vector3(0, 0, 60))
	L.hide_ui()
	await L.cam("x", Vector3(0, 2.4, 11.5), Vector3(0, 1.0, 0), 34.0, false)
	for x in 5:
		var h := Humanoid.new()
		s.add_child(h)
		h.build({"hero": true})
		h.position = Vector3(-5.2 + x * 2.6, 0, -0.6)
	await L.wait(0.5)
	FX.dust(Vector3(-5.2, 0, 0.5), 1, 0.3, Color(0.75, 0.7, 0.62, 0.3), 0.6)
	FX.dust(Vector3(-2.6, 0, 0.5), 8, 0.6, Color(0.75, 0.7, 0.62, 0.5), 2.6)
	FX.dust(Vector3(0, 0, 0.5), 16, 0.9, Color(0.75, 0.7, 0.62, 0.6), 5.0)
	FX.dust(Vector3(2.6, 0.8, 0.5), 12, 1.2, Color(0.75, 0.7, 0.62, 0.6), 4.0)
	FX.explosion(Vector3(5.4, 0.8, 0.5), 2.5)
	for n in 3:
		for k in 3:
			await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		L.sheet_add(L.get_viewport().get_texture().get_image(), 1500)
	L.sheet_save("puffs", 1)
