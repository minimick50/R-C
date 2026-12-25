extends RefCounted
func run(L) -> void:

	var id := OS.get_environment("CC_WORLD")
	for i in 2:
		var t0 := Time.get_ticks_msec()
		var w = await L.level(id, {"wait": 0.1, "flags": [id + "_intro", "intro_done"]})
		print("LOAD %s %d ms" % [id, Time.get_ticks_msec() - t0])
