extends RefCounted
## The heads-up display at full size, 1920 by 1080: walking with an errand, in a fight, and facing the boss of CC_WORLD. Needs CC_SHIP unset.
const WHO := {"jungle": ["boss", "_start_boss"], "tessaly": ["warden", "_start_warden"], "kaldra": ["titan", "_start_fight"], "haven": ["receiver", "_start_fight"], "halcyon": ["korr", "_start_korr"]}
func run(L) -> void:
	L.get_window().size = Vector2i(1920, 1080)
	var id := OS.get_environment("CC_WORLD")
	var w = await L.level(id, {"wait": 2.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	RenderingServer.render_loop_enabled = false
	L.get_viewport().disable_3d = false
	L.smooth()
	var p = w.player
	for g in ["blaster", "thorns", "phaser", "pads", "airmail", "arc"]:
		if Game.has_method("give_weapon"): Game.give_weapon(g)
	await L.wait(0.5)
	Game.notify.emit("New stamp: Verdance", Color(0.6, 1.0, 0.7))
	Game.say("Pip", "That's the trading post up ahead. Dez has your parcels, and an opinion about them.")
	await L.wait(0.8)
	await shot(L, "walk")
	var fwd: Vector3 = Basis(Vector3.UP, p.yaw + PI) * Vector3(0, 0, 1)
	for k in 4:
		var e := Enemy.create(["scrapper", "scrapper", "trooper", "hornet"][k], p.global_position + fwd * (7.0 + k * 2.0) + fwd.cross(Vector3.UP) * (k - 1.5) * 2.6 + Vector3.UP * (0.5 if k < 3 else 4.0))
		w.add_child(e)
		e.active = true
	await L.wait(0.9)
	Game.health *= 0.4
	Input.action_press("aim")
	Input.action_press("fire")
	await L.wait(0.7)
	await shot(L, "fight")
	Input.action_release("fire")
	Input.action_release("aim")
	if WHO.has(id):
		for e in L.get_tree().get_nodes_in_group("enemy"): e.queue_free()
		var foe = w.get(WHO[id][0])
		var mid: Vector3 = foe.arena_center if foe.get("arena_center") else foe.global_position
		p.global_position = Vector3(mid.x, mid.y + 1.0, mid.z) + ((Vector3.ZERO - mid) * Vector3(1, 0, 1)).normalized() * 17.0
		await L.wait(0.4)
		w.call(WHO[id][1])
		await L.wait(1.6)
		var to: Vector3 = foe.global_position - p.global_position
		p.yaw = atan2(to.x, to.z) + PI
		await L.wait(0.8)
		await shot(L, "boss")
func shot(L, n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	L.get_viewport().get_texture().get_image().save_png("%s/hud_%s.png" % [OS.get_environment("CC_SHOTS"), n])
	RenderingServer.render_loop_enabled = false
	print("HUD ", n)
