extends RefCounted
## Every boss is shown before its fight, once: does the picture go back to Jax, does the fight begin, is he unhurt meanwhile? Needs CC_SHIP=1.
const WHO := {"jungle": ["boss", "_start_boss"], "halcyon": ["korr", "_start_korr"], "tessaly": ["warden", "_start_warden"], "solenne": ["juggernaut", "_start_fight"],
	"embrys": ["magmaw", "_start_fight"], "oriel": ["vance", "_start_fight"], "kaldra": ["titan", "_start_fight"], "meridian": ["executor", "_start_fight"],
	"seren": ["liquidator", "_start_fight"], "haven": ["receiver", "_start_fight"], "vesper": ["thunderhead", "_start_fight"], "farthing": ["sorter", "_start_fight"],
	"jubilee": ["wheel", "_start_fight"]}
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		ShipScene.wanted = false
		var w = await L.level(id, {"wait": 1.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var foe = w.get(WHO[id][0])
		if foe == null:
			print("REVEAL ", id, ": no boss in the world at this stage")
			continue
		BossReveal.wanted = true
		var mid: Vector3 = foe.global_position
		if foe.get("arena_center"): mid = foe.arena_center
		w.player.global_position = Vector3(mid.x, mid.y + 1.0, mid.z) + ((Vector3.ZERO - mid) * Vector3(1, 0, 1)).normalized() * 17.0
		await L.wait(0.3)
		var hp := Game.health
		w.call(WHO[id][1])
		var t := 0.0
		var seen := false
		var spot := ""
		while t < 12.0:
			t += L.get_process_delta_time()
			await L.get_tree().process_frame
			var r = w.get_children().filter(func(c): return c is BossReveal)
			if r.size():
				seen = true
				if spot == "" and t > 0.5: spot = "%s from it, size %s" % [(r[0].cam.global_position - foe.global_position).snapped(Vector3.ONE), "-"]
			elif seen:
				break
		await L.wait(0.1)
		print("REVEAL %s: %s for %.1f s (%s), fight on %s, picture %s, health %+d, controls %s, open %s" % [id, "shown" if seen else "NOT SHOWN", t, spot, foe.active, "his" if L.get_viewport().get_camera_3d() == w.player.camera else "NOT HIS", Game.health - hp, w._launching == false, DialogueUI.open])
