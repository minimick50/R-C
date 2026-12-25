extends RefCounted
## The Tuppence lands and takes off on every world in CC_WORLD: does she end where she stands, does the picture and the control go back to Jax, does the
## camera find a clear place to stand, and does a key cut it short? Needs CC_SHIP=1.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		for seen in [false, true]:
			Game.new_game()
			Game.location = {"jungle": "verdance"}.get(id, id)
			Game.has_position = false
			Game.in_menu = false
			if seen:
				Game.flags[id + "_intro"] = true
				Game.flags["intro_done"] = true
			ShipScene.wanted = true
			L.get_tree().change_scene_to_file("res://scenes/%s.tscn" % id)
			for k in 3: await L.get_tree().process_frame
			var w = L.get_tree().current_scene
			L.w = w
			L.t.w = w
			var home: Vector3 = w.ship_root.get_meta("home") if w.ship_root.has_meta("home") else Vector3.INF
			var scene = w.find_children("*", "ShipScene", false, false)
			var t := 0.0
			var hurt := Game.health
			while w._launching and t < 20.0:
				t += L.get_process_delta_time()
				await L.get_tree().process_frame
			var at: Vector3 = w.ship_root.global_position
			await L.wait(0.6)
			print("SHIP %s %s: %s after %.1f s, picture %s, shown %s, screens back %s, open %s, health %+d" % [id, "again" if seen else "first time", "landed" if not w._launching else "STILL GOING", t,
				"his" if L.get_viewport().get_camera_3d() == w.player.camera else "NOT HIS", w.player.visible and w.pip.visible, w.hud.canvas.visible, DialogueUI.open if seen else "-", Game.health - hurt])
			if seen:
				var s := ShipScene.new()
				s.w = w; s.ship = w.ship_root; s.home = at
				w.add_child(s)
				var spot := s._stand()
				print("SHIP %s camera stands %s from her: %s" % [id, (spot - at).snapped(Vector3.ONE * 0.1), "NOWHERE CLEAR" if spot.is_equal_approx(at + Vector3(15, 9, -17)) else "clear"])
				s.free()
				await L.skip()
				ShipScene.leave(w)
				t = 0.0
				while w.hud.fade.color.a < 0.99 or t < 3.0:
					t += L.get_process_delta_time()
					await L.get_tree().process_frame
					if t > 15.0: break
				print("SHIP %s left after %.1f s, she is %d m up" % [id, t, w.ship_root.global_position.y - at.y])
