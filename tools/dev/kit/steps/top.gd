extends RefCounted
func run(L) -> void:
	L.get_window().size = Vector2i(1000, 1000)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	var a := OS.get_environment("CC_AT").split_floats(",")
	var c := Vector3(a[0], Terrain.height_at(a[0], a[1]), a[1])
	w.player.global_position = c + Vector3(0, 90, 0)
	w.player.set_physics_process(false)
	for f in w.find_children("*", "Frontier", true, false): f._veil(false)
	var p = Frontier.plan(id)
	for i in 40:
		var q: Vector2 = p.roads[0][0].lerp(p.roads[0][1], i / 39.0)
		Build.box(w, Vector3(0.5, 0.5, 0.5), Build.glow(Color(1, 0, 0), 2.0), Vector3(q.x, Terrain.height_at(q.x, q.y) + 9.0, q.y))
	await L.cam("top", c + Vector3(0, 78, 0.1), c, 60.0)
