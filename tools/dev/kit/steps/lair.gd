extends RefCounted
# bosses where they are fought (CC_WORLD's own), from behind Jax and from two sides: CC_VAR names the boss in the world, CC_SHOW calls first
func run(L) -> void:
	L.get_window().size = Vector2i(960, 540)
	var id := OS.get_environment("CC_WORLD").split(",")[0]
	var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro"]})
	L.hide_ui(true)
	if OS.get_environment("CC_SHOW") != "" and w.get(OS.get_environment("CC_VAR")) == null:
		var how := OS.get_environment("CC_SHOW").split(":")
		if how.size() > 1:
			w.call(how[0], how[1] == "true")
		else:
			w.call(how[0])
		await L.wait(0.5)
	var b: Node3D = w.get(OS.get_environment("CC_VAR"))
	if b == null:
		print("LAIR none")
		return
	b.visible = true
	b.process_mode = Node.PROCESS_MODE_INHERIT
	var c: Vector3 = b.global_position
	for n in ["_hull", "_rig", "_frame", "_head", "_core", "_model"]:
		if n in b and b.get(n) is Node3D:
			c = b.get(n).global_position
			break
	var mid: Vector3 = b.arena_center if "arena_center" in b else c
	var r: float = b.arena_radius if "arena_radius" in b else 18.0
	print("LAIR ", id, " boss at ", c.round(), " middle ", mid.round(), " radius ", r)
	if OS.get_environment("CC_QUICK") == "": L.smooth()
	w.player.global_position = mid + (mid - c).limit_length(r * 0.5) * Vector3(1, 0, 1) + Vector3.UP
	await L.wait(0.8)
	await L.skip()
	L.hide_ui(true)
	if b.has_method("activate"):
		b.activate()
	await L.wait(1.0)
	var far: float = float(OS.get_environment("CC_FAR")) if OS.get_environment("CC_FAR") != "" else 1.0
	for i in 4:
		await L.wait(0.5)
		var a: float = [0.0, 0.9, -0.9, 2.8][i]
		var out: Vector3 = (w.player.global_position - c) * Vector3(1, 0, 1)
		out = (out.normalized() if out.length() > 1.0 else Vector3.BACK).rotated(Vector3.UP, a)
		var at: Vector3 = c + out * [24.0, 19.0, 19.0, 24.0][i] * far + Vector3.UP * ([4.0, 6.0, 9.0, 5.0][i] * far + (float(OS.get_environment("CC_UP")) if OS.get_environment("CC_UP") else 0.0))
		var im = await L.cam("", at, c + Vector3.UP * 1.0, 55.0, false)
		im.save_png("%s/l_%d.png" % [OS.get_environment("CC_SHOTS"), i])
	print("LAIR done")
