extends RefCounted
func run(L) -> void:
	for id in OS.get_environment("CC_LEVELS").split(","):
		var w = await L.level(id)
		var p0: Vector3 = w.player.global_position
		var yaw: float = rad_to_deg(w.player.yaw)
		for k in 3:
			L.sheet_add(await L.play("", p0, yaw + k * 120.0, -4.0, 0.5, false), 800)
		L.sheet_add(await L.cam("", p0 + Vector3(-30, 45, 60), p0 + Vector3(0, 0, -60), 65.0, false), 800)
		await L.sheet_save("base_" + id, 2)
		await L.weigh(10)
