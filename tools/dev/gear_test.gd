extends RefCounted
## The scene for something new, whole and cut short by a key: how long it takes, and whether Jax, the camera and the display are back to normal after it. CC_WORLD

func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 2.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		ShipScene.wanted = false
		BossReveal.wanted = true
		var p = w.player
		for skip in [false, true]:
			var done := [false]
			var t := [0.0]
			var go := func():
				await w._got("Got the Frost Lance  (7)  -  rapid ice shards", Color(0.5, 0.8, 1.0), not skip)
				done[0] = true
			go.call()
			var most := 0.0
			while not done[0] and t[0] < 8.0:
				await L.get_tree().process_frame
				t[0] += 1.0 / 60.0
				if skip and t[0] > 0.5 and t[0] < 0.55:
					var e := InputEventKey.new()
					e.keycode = KEY_SPACE
					e.pressed = true
					Input.parse_input_event(e)
			await L.wait(0.4)
			var before: Vector3 = p.global_position
			Input.action_press("move_forward")
			await L.wait(0.8)
			Input.action_release("move_forward")
			await L.wait(0.5)
			print("NEW %-9s %s: %.1f s, controls %s, talk open %s, camera his %s, pose '%s', then walks %.1f m, display back %s" % [id, "skipped" if skip else "whole  ", t[0], p.controls_enabled, DialogueUI.open,
				L.get_viewport().get_camera_3d() == p.camera, p.model.pose, before.distance_to(p.global_position), w.hud.canvas.visible if "canvas" in w.hud else "?"])
		BossReveal.wanted = false
