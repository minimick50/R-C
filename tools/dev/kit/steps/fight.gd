extends RefCounted
# a boss fight as it is, from behind Jax, at moments: CC_WORLD, CC_VAR, CC_SHOW as in lair, CC_CALL="method,method" one before each picture
# (method@seconds: how long after it the picture is taken)
func run(L) -> void:
	L.get_window().size = Vector2i(800, 450)
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD").split(",")[0]
	var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro"]})
	if OS.get_environment("CC_SHOW") != "" and w.get(OS.get_environment("CC_VAR")) == null:
		var how := OS.get_environment("CC_SHOW").split(":")
		if how.size() > 1: w.call(how[0], how[1] == "true")
		else: w.call(how[0])
	await L.skip()
	L.hide_ui(true)
	var b: Node3D = w.get(OS.get_environment("CC_VAR"))
	var mid: Vector3 = b.arena_center
	var r: float = b.arena_radius
	var toward := Vector3(0, 0, 1)
	var p = w.player
	p.respawn(mid + toward * r * 0.45 + Vector3.UP * 0.5, 0.0)
	b.activate()
	b.set("phase", 3)
	await L.wait(0.6)
	var n := 0
	for c in OS.get_environment("CC_CALL").split(","):
		var q := c.split("@")
		Game.health = Game.max_health
		p.global_position = mid + toward * r * 0.45 + Vector3.UP * 0.3
		p.velocity = Vector3.ZERO
		if b.has_method(q[0]): b.call(q[0])
		else: print("FIGHT no ", q[0])
		await L.wait(float(q[1]) if q.size() > 1 else 0.6)
		L.get_viewport().disable_3d = false
		L.hide_ui(true)
		var im = await L.cam("", p.global_position + toward * 7.5 + Vector3(1.2, 3.6, 0), p.global_position - toward * 6.0 + Vector3(0, 1.6, 0), 62.0, false)
		im.save_png("%s/f_%d.png" % [OS.get_environment("CC_SHOTS"), n])
		L.get_viewport().disable_3d = true
		await L.wait(1.2)
		n += 1
	print("FIGHT done ", id)
