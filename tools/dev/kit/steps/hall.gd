extends RefCounted
## The Warden's hall on Tessaly without its Warden: from the door, from the middle to four sides, and along the wall. CC_AT "x,y,z,tx,ty,tz;..." relative to the middle for other views
func run(L) -> void:
	L.get_viewport().disable_3d = true
	L.get_window().size = Vector2i(960, 540)
	var w = await L.level("tessaly", {"wait": 2.0, "hud": false, "flags": ["tessaly_intro", "intro_done", "warden_met"]})
	await L.skip()
	if w.warden: w.warden.queue_free()
	var c: Vector3 = w.vault["arena"]
	if OS.get_environment("CC_GATE"): w._set_gate(true)
	w.player.global_position = c + Vector3(0, 0.3, 4)
	await L.wait(4.0)
	L.hide_ui(true)
	L.get_viewport().disable_3d = false
	if OS.get_environment("CC_QUICK") == "": L.smooth()
	var views := [[0, 3.0, 20, 0, 5, 0], [0, 2.4, 6, 9, 5, 14], [-3, 2.2, 0, 14, 5, 6], [3, 2.2, 0, -14, 5, -7], [0, 2.2, 3, 7, 5, -16], [-6, 2.0, -3, -14, 4.6, 6], [0, 2.4, 9, 0, 8, -10]]
	if OS.get_environment("CC_AT"):
		views = Array(OS.get_environment("CC_AT").split(";")).map(func(t): return Array(t.split_floats(",")))
	for i in views.size():
		var v: Array = views[i]
		var im = await L.cam("", c + Vector3(v[0], v[1], v[2]), c + Vector3(v[3], v[4], v[5]), 62.0, false)
		im.save_png("%s/v_%d.png" % [OS.get_environment("CC_SHOTS"), i])
	print("HALL done")
