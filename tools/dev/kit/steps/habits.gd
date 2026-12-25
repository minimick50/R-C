extends RefCounted
## What Jax does with himself while he waits (HeroRig.HABITS), each from in front and from behind on his right, and how he stops from a run.
func run(L) -> void:
	L.get_window().size = Vector2i(520, 640)
	var s = await L.stage()
	var h := Humanoid.new()
	s.add_child(h)
	h.build({"hero": true, "backpack": true} if OS.get_environment("CC_WHO") == "" else Cast.style(OS.get_environment("CC_WHO"), {}))
	h.position = Vector3.ZERO
	await L.wait(0.5)
	var r = h._rig
	for k in HeroRig.HABITS:
		r._habit = k
		r._habit_t = 0.0
		r._habit_w = 0.0
		await L.wait({"pack": 1.0, "wrist": 1.5, "look": 0.9, "tap": 1.35}.get(k, 1.4))
		L.sheet_add(await L.cam("", Vector3(1.6, 1.7, 3.9), Vector3(0, 1.22, 0), 38.0, false), 300)
		L.sheet_add(await L.cam("", Vector3(-3.6, 1.8, 1.6), Vector3(0, 1.22, 0), 38.0, false), 300)
		if k == "tap":
			for q in 3:
				await L.wait(0.07)
				L.sheet_add(await L.cam("", Vector3(-3.0, 0.9, 2.2), Vector3(0, 0.5, 0), 26.0, false), 300)
		await L.wait(4.5)
	for t in [0.04, 0.16, 0.3]:
		h.speed = 8.0
		await L.wait(0.7)
		h.skid()
		h.speed = 0.0
		await L.wait(t)
		L.sheet_add(await L.cam("", Vector3(-4.2, 1.5, 1.0), Vector3(0, 1.1, 0), 38.0, false), 300)
	await L.sheet_save("habits", 6)
