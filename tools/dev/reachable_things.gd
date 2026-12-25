extends RefCounted
## Everything that has to be flown up to, on every run and patrol: is it clear of rock, and from how many sides can a ship come near enough?
## A thing counts once the ship has been within 62 m of it for a second.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var bad := 0
	var n := 0
	for leg: String in Sectors.RUNS.keys() + Sectors.PATROLS.keys().map(func(k): return "patrol_" + String(k)):
		Game.flags["flight_leg"] = leg
		L.get_tree().change_scene_to_file("res://scenes/flight.tscn")
		await L.wait(0.8)
		var w = L.get_tree().current_scene
		var stages: Array = w.data["stages"]
		for i in stages.size():
			if not stages[i]["do"] in ["collect", "locks"]:
				continue
			w.stage_i = i
			w._place_things(stages[i])
			for t in w.things:
				n += 1
				var at: Vector3 = t["at"]
				var open := 0
				for k in 60:
					var y := 1.0 - 2.0 * (k + 0.5) / 60.0
					var a := k * 2.39996
					var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
					if range(4).all(func(j): return w.rock_near(at + d * (50.0 + j * 40.0), 16.0) < 0):
						open += 1
				if w.rock_near(at, 8.0) >= 0 or open < 20:
					bad += 1
				print("THINGS %s stage %d %s at %s: %s, open from %d of 60 sides" % [leg, i, stages[i].get("what", stages[i]["do"]), at.round(), "clear" if w.rock_near(at, 8.0) < 0 else "IN ROCK", open])
	print("THINGS looked at ", n, ", bad ", bad)
