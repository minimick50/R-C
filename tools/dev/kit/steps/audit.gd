extends RefCounted
func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 0.5, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for f in w.find_children("*", "Frontier", true, false):
			if f.has_method("_veil"):
				f._veil(false)
				f.set_process(false)
		for n in L.get_tree().get_nodes_in_group("npc"): n.wander = false
		await L.wait(4.0)
		var a = L.get_tree().root.find_children("*", "", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("audit.gd"))
		print("AUDITED %s %d things" % [id, a[0].checked if a.size() else -1])
