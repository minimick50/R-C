extends RefCounted
## Tessaly's snow: the town from behind Jax at two moments, and close to the ground, looking along it
func run(L) -> void:
	L.get_window().size = Vector2i(900, 520)
	var w = await L.level("tessaly", {"wait": 1.0, "hud": false, "flags": ["tessaly_intro", "intro_done"]})
	await L.skip()
	var p: Vector3 = w.player.global_position
	if OS.get_environment("CC_ALL") != "": await L.play("snow_a", p, 30.0, -6.0, 0.6)
	p = w.player.global_position
	await L.cam("snow_b", p + Vector3(4.5, 0.8, 2.0), p + Vector3(-3, 0.7, 0), 58.0)
	await L.wait(2.5)
	await L.cam("snow_c", p + Vector3(4.5, 0.8, 2.0), p + Vector3(-3, 0.7, 0), 58.0)
	await L.wait(2.5)
	await L.cam("snow_d", p + Vector3(4.5, 0.8, 2.0), p + Vector3(-3, 0.7, 0), 58.0)
