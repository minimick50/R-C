extends RefCounted
## Any views of CC_WORLD: CC_CAMS "x,y,z,tx,ty,tz;..." with y above the ground there; Jax stands at the first target. CC_ABOUT is something the world can work out, a Vector3, that they count from: "_hz()". CC_FLAGS, CC_CALL "method:true;..." first
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(960, 540)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": false, "flags": [id + "_intro", "intro_done"] + Array(OS.get_environment("CC_FLAGS").split(",", false))})
	await L.skip()
	for t in OS.get_environment("CC_CALL").split(";", false):
		w.call(t.get_slice(":", 0), t.get_slice(":", 1) == "true")
	L.hide_ui(true)
	var o := Vector3.ZERO
	if OS.get_environment("CC_ABOUT"):
		var e := Expression.new()
		e.parse(OS.get_environment("CC_ABOUT"))
		o = e.execute([], w) * Vector3(1, 0, 1)
		print("SPOTS about ", o)
	var i := 0
	for t in OS.get_environment("CC_CAMS").split(";", false):
		var q := t.split_floats(",")
		for k in [0, 3]:
			q[k] += o.x
			q[k + 2] += o.z
		w.player.global_position = Vector3(q[3], Terrain.height_at(q[3], q[5]) + 0.2, q[5]) + (Vector3(q[0] - q[3], 0, q[2] - q[5]).normalized() * 4.0)
		await L.wait(1.2)
		if i == 0:
			L.get_viewport().disable_3d = false
			if OS.get_environment("CC_QUICK") == "": L.smooth()
		var im = await L.cam("", Vector3(q[0], Terrain.height_at(q[0], q[2]) + q[1], q[2]), Vector3(q[3], Terrain.height_at(q[3], q[5]) + q[4], q[5]), 55.0, false)
		im.save_png("%s/s_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, i])
		i += 1
	print("SPOTS done")
