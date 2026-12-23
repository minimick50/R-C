extends RefCounted
## Wins every world's pastime one after another on paper, and checks what it brings: the stamps, the jacket, the words on the page.
func run(L) -> void:
	var w = await L.level("jungle", {"wait": 0.5, "flags": ["jungle_intro", "intro_done"]})
	await L.skip()
	print("PAST a new game: %d won, champion's jacket %s" % [Pastime.wins(), Contracts.owns(Contracts.JACKETS[-1])])
	var how := {"verdance": "logs", "halcyon": "ball", "kaldra": "magnet", "meridian": "starfall", "seren": "song", "haven": "skim", "vesper": "jars", "farthing": "tall", "jubilee": "whack"}
	var n := 0
	for id in Game.WORLD_ORDER:
		var before: Array = Landing.pastime(id)
		if how.has(id):
			Pastime.keep(how[id], 42.0)
			Pastime.prize(how[id], 100, 10)
		else:
			match id:
				"tessaly": Game.flags["stones_won"] = 1
				"embrys": Game.flags["organ_lit"] = true
				"solenne":
					for i in DuneDig.RELICS.size():
						Game.flags["relic_%d" % i] = true
				"oriel":
					for i in Shallows.CLAMS.size():
						Game.flags["clam_%d" % i] = true
			Pastime.settle()
		n += 1
		print("PAST %s: '%s' %d -> %d, record '%s', won %d, stamps %s %s" % [id, before[0], before[1], Landing.pastime(id)[1], Pastime.record(id), Pastime.wins(), Album.has("sport"), Album.has("champion")])
	Game.flags["jacket"] = Contracts.JACKETS.size() - 1
	Contracts.wear(w.player)
	print("PAST all %d won: jacket %s, wearing '%s'" % [n, Contracts.owns(Contracts.JACKETS[-1]), Contracts.JACKETS[Contracts.jacket()][0]])
	for k in ["pastimes", "stamps"]:
		w.menus.open(k)
		await L.get_tree().process_frame
		await L.get_tree().process_frame
		var panel: Control = w.menus._content.get_parent()
		print("PAST page '%s' is %s, room for %s" % [k, panel.size, Vector2(1180, 780)])
		w.menus.close()
