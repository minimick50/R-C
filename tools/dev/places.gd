extends RefCounted
## Sends the people of a story to every place that their level script knows for them, for audit.gd to look at. Run through _look.gd with
## CC_AUDIT=1, CC_TEST=script and CC_WORLD=...

func run(L) -> void:
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 0.5, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		for n in L.get_tree().get_nodes_in_group("npc"):
			n.visible = true
			n.wander = false
		await L.wait(2.0)
		var src := FileAccess.get_file_as_string("res://scripts/world/%s.gd" % id).split("\n")
		var name_ := RegEx.create_from_string("^func (_\\w*_(?:at|at_\\w+|by_\\w+|home|here))\\((where: String)?\\)")
		var word := RegEx.create_from_string("^\\t\\t\"(\\w+)\"|where == \"(\\w+)\"")
		var i := 0
		while i < src.size():
			var m := name_.search(src[i])
			i += 1
			if m == null:
				continue
			var body := []
			while i < src.size() and not src[i].begins_with("func "):
				body.append(src[i])
				i += 1
			if not "\n".join(body).contains("_move_npc"):
				continue
			var ways := [""]
			for l in body:
				for q in word.search_all(l):
					ways.append(q.get_string(1) + q.get_string(2))
			for way in ways:
				if m.get_string(2) == "":
					w.call(m.get_string(1))
				else:
					w.call(m.get_string(1), way)
				for n in L.get_tree().get_nodes_in_group("npc"):
					n.visible = true
				await L.wait(1.2)
				for k in w.npcs:
					if m.get_string(1).contains(k):
						print("PLACE %s %s %s -> %s" % [id, m.get_string(1), way, w.npcs[k].global_position.snapped(Vector3.ONE * 0.1)])
		print("AUDITED %s" % id)
