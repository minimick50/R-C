extends RefCounted
func run(L) -> void:
	var t0 := Time.get_ticks_msec()
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 0.1, "flags": [id + "_intro", "intro_done"]})
	var t1 := Time.get_ticks_msec()
	await L.skip()
	var worst := 0.0
	for i in 240:
		await L.get_tree().process_frame
		worst = maxf(worst, Performance.get_monitor(Performance.TIME_PROCESS))
	var phys := 0.0
	for i in 300:
		await L.get_tree().physics_frame
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("COST %s load %d ms, longest frame while settling %.0f ms, physics %.2f ms a step, bodies %d, nodes %d, memory %.0f MB" % [id, t1 - t0, worst * 1000.0, phys / 300.0 * 1000.0, w.find_children("*", "CollisionShape3D", true, false).size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), OS.get_static_memory_usage() / 1048576.0])
