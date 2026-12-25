extends RefCounted
## A picture from behind and above of every place in CC_AT "x,z;x,z", at which a red pin stands, in CC_WORLD
func run(L) -> void:
	L.get_window().size = Vector2i(640, 400)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	for q in OS.get_environment("CC_AT").split(";"):
		var a := q.split_floats(",")
		var c := Vector3(a[0], Terrain.height_at(a[0], a[1]), a[1])
		var pin := Build.box(w, Vector3(0.15, 6, 0.15), Build.glow(Color(1, 0, 0), 2.0), c + Vector3.UP * 3)
		w.player.global_position = c + Vector3(0, 30, 0)
		w.player.set_physics_process(false)
		for f in w.find_children("*", "Frontier", true, false): f._veil(false)
		await L.cam("sp_%s_%d_%d" % [id, int(a[0]), int(a[1])], c + Vector3(9, 9, 11), c + Vector3(0, 1, 0), 60.0)
