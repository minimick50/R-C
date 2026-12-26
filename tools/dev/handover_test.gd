extends RefCounted
## Every weapon and gadget handed over for real: the talk that leads to it, the scene in which he shows it off, and then the story has to have moved on and Jax
## has to be free again. CC_WORLD, more with commas; CC_KEY=1 presses a key in the middle of the scene.
const HOW := {
	"jungle": [["_on_ship_hatch", "touchdown", 0], ["_talk_kito", "off_the_map", 0], ["_clue_case", "off_the_map", -1]], "halcyon": [["_talk_mags", "port_of_call", 2]],
	"tessaly": [["_talk_tove", "white_out", 0]], "solenne": [["_talk_zara", "dead_air", 0]], "embrys": [["_talk_neeko", "cold_feet", 0]], "oriel": [["_talk_quill", "light_work", 0]],
	"kaldra": [["_talk_dex", "heavy_lifting", 0]], "meridian": [["_talk_rook", "the_long_road", 0]], "seren": [["_talk_lio", "the_garden", 1]], "haven": [["_talk_rina", "homecoming", 1]],
	"vesper": [["_talk_hollis", "stormwatch", 0]], "farthing": [["_talk_clem", "returns_desk", 0]], "jubilee": [["_talk_rina", "roll_up", 0]],
}

func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		for h in HOW[id]:
			var w = await L.level(id, {"wait": 2.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
			await L.skip()
			ShipScene.wanted = false
			BossReveal.wanted = true
			var stage: int = h[2]
			if stage >= 0:
				Game.quests[h[1]] = {"stage": stage, "done": false, "counter": 0}
				Game.tracked_quest = h[1]
			if id == "haven": Game.flags.erase("series_complete")
			await L.wait(0.3)
			var had := Game.flags.size()
			w.call(h[0])
			var t := 0.0
			var scene := 0.0
			var talks := 0
			while t < 25.0:
				await L.get_tree().process_frame
				t += 1.0 / 60.0
				if w.dialogue.active:
					talks += 1
					await L.skip()
				var on := false
				for c in w.get_children(): on = on or c is NewGear
				if on:
					scene += 1.0 / 60.0
					if OS.get_environment("CC_KEY") != "" and scene > 1.0 and scene < 1.03:
						var e := InputEventKey.new()
						e.keycode = KEY_SPACE
						e.pressed = true
						Input.parse_input_event(e)
				elif scene > 0.0 and not w.dialogue.active and t > scene + 1.5: break
			await L.wait(0.6)
			if w.dialogue.active: await L.skip()
			await L.wait(0.4)
			var now := Game.quest_stage(h[1]) if not Game.is_quest_done(h[1]) else 99
			var on_: bool = now > stage if stage >= 0 else Game.flags.size() > had
			var free: bool = w.player.controls_enabled and not w._launching and not DialogueUI.open and w.player.is_physics_processing() and L.get_viewport().get_camera_3d() == w.player.camera
			print("HAND %-9s %-15s scene %.1f s, stage %d -> %d, free %s, pose '%s', holds %s%s" % [id, h[0], scene, stage, now, free, w.player.model.pose, w.player.current_weapon,
				"" if on_ and free and scene > 0.5 else "   <<< WRONG"])
			BossReveal.wanted = false
