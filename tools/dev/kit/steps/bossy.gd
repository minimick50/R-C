extends RefCounted
# one boss on bare ground (CC_BOSS) as it moves, from four sides (CC_STATE: a state it is put in first; CC_FAR: how far off, 1 as usual)
func run(L) -> void:
	L.get_window().size = Vector2i(800, 450)
	var s = await L.arena(Vector3(0, 0, 16))
	var id := OS.get_environment("CC_BOSS")
	var b: Node3D = {"excavator": Boss, "juggernaut": Juggernaut, "executor": Executor, "receiver": Receiver}[id].new()
	b.arena_center = Vector3.ZERO
	if "floor_y" in b: b.floor_y = 0.0
	if "arena_radius" in b: b.arena_radius = 24.0
	s.add_child(b)
	await L.wait(1.0)
	var big: float = {"excavator": 1.0, "juggernaut": 1.4, "executor": 1.75, "receiver": 2.2}[id]
	if OS.get_environment("CC_FAR") != "": big *= float(OS.get_environment("CC_FAR"))
	b.activate()
	var calls := OS.get_environment("CC_CALL").split(",", false)
	for i in 4:
		if i < calls.size() and b.has_method(calls[i]):
			b.call(calls[i])
		await L.wait(1.6)
		var c: Vector3 = b.walker_position() if b.has_method("walker_position") else b.global_position
		c.y = 0.0
		var a: float = [0.6, 1.6, -0.5, 2.7][i]
		var cam: Vector3 = c + Vector3(sin(a) * 11.5, 3.0 + i * 0.7, cos(a) * 11.5) * big
		var im = await L.cam("", cam, c + Vector3.UP * 3.0 * big, 48.0, false)
		im.save_png("%s/b_%s_%d.png" % [OS.get_environment("CC_SHOTS"), id, i])
	print("BOSSY ", id, " at ", b.global_position.round())
