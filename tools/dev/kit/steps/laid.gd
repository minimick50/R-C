extends RefCounted
func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 2.0, "flags": [id + "_intro", "intro_done"]})
		for f in StarFloor._laid:
			if is_instance_valid(f[0]) and f[0].name.begins_with("StarFloor"): print("LAID %s %s r %.1f y %.2f in %s" % [id, f[1], f[2] - 0.4, f[0].global_position.y, f[0].get_parent().name])
