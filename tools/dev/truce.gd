extends RefCounted
## Robots leave Jax alone while somebody talks to him: his health before, during and after a conversation held in the middle of four of them.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 1.0, "hud": false, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	var p = w.player
	var foes := []
	for e in L.get_tree().get_nodes_in_group("enemy"):
		if e is Enemy and not e._dead and e.type in ["scrapper", "trooper", "rimeback", "hound", "hornet", "bruiser", "gunner"]:
			foes.append(e)
	foes = foes.slice(0, 4)
	for i in foes.size():
		foes[i].home = p.global_position + Vector3(4, 0.5, 0).rotated(Vector3.UP, i * TAU / 4.0)
		foes[i].global_position = foes[i].home
	var h0: float = Game.health
	w._talk([["Pip", "One."], ["Pip", "Two."]])
	await L.wait(5.0)
	print("TRUCE %s: %d robots (%s), talking for 5 s: health %d of %d, on the attack %d" % [id, foes.size(), foes.map(func(e): return e.type), Game.health, h0, foes.filter(func(e): return e.active).size()])
	await L.skip()
	await L.wait(5.0)
	print("TRUCE %s: 5 s after it: health %d, on the attack %d" % [id, Game.health, foes.filter(func(e): return is_instance_valid(e) and e.active).size()])
