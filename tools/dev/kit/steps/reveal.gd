extends RefCounted
## How the boss of CC_WORLD is shown, four moments of it. Needs CC_SHIP=1.
const WHO := {"jungle": ["boss", "_start_boss"], "halcyon": ["korr", "_start_korr"], "tessaly": ["warden", "_start_warden"], "solenne": ["juggernaut", "_start_fight"],
	"embrys": ["magmaw", "_start_fight"], "oriel": ["vance", "_start_fight"], "kaldra": ["titan", "_start_fight"], "meridian": ["executor", "_start_fight"],
	"seren": ["liquidator", "_start_fight"], "haven": ["receiver", "_start_fight"], "vesper": ["thunderhead", "_start_fight"], "farthing": ["sorter", "_start_fight"],
	"jubilee": ["wheel", "_start_fight"]}
func run(L) -> void:
	L.get_window().size = Vector2i(960, 540)
	var id := OS.get_environment("CC_WORLD")
	ShipScene.wanted = false
	var w = await L.level(id, {"wait": 1.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
	await L.skip()
	RenderingServer.render_loop_enabled = false
	L.get_viewport().disable_3d = false
	var foe = w.get(WHO[id][0])
	BossReveal.wanted = true
	var mid: Vector3 = foe.global_position
	if foe.get("arena_center"): mid = foe.arena_center
	w.player.global_position = Vector3(mid.x, mid.y + 1.0, mid.z) + ((Vector3.ZERO - mid) * Vector3(1, 0, 1)).normalized() * 17.0
	await L.wait(0.6)
	w.call(WHO[id][1])
	var t := 0.0
	for stop in [0.35, 1.3, 2.5, 3.6]:
		while t < stop:
			t += L.get_process_delta_time()
			await L.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await L.get_tree().process_frame
		await RenderingServer.frame_post_draw
		L.sheet_add(L.get_viewport().get_texture().get_image(), 720)
		RenderingServer.render_loop_enabled = false
	L.sheet_save("reveal_" + id, 2)
