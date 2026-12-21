extends Node
var main
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n + ".png")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(150.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.pearls = 1
	main.boat.global_position = Vector3(-40, 0, -120)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	main.squall_timer = 0.5
	await get_tree().create_timer(2.0).timeout
	print("timer=", main.squall_timer, " pearls=", main.pearls, " in_boat=", main.player.in_boat, " race=", main.race_state, " fwd=", main.boat.forward())
	print("squall spawned=", is_instance_valid(main.squall), " at ", main.squall.global_position if is_instance_valid(main.squall) else Vector3.ZERO)
	if not is_instance_valid(main.squall):
		get_tree().quit()
		return
	main.boat.global_position = Vector3(60, 0, 210)
	main.squall.global_position = main.boat.global_position + Vector3(10, 0, 0)
	main.squall.vel = Vector3.ZERO
	var maxin := 0.0
	var maxout := 0.0
	for k in 40:
		await get_tree().create_timer(0.5).timeout
		main.squall.global_position = main.boat.global_position + Vector3(10, 0, 0)
		var bp: Vector3 = main.boat.global_position
		maxin = maxf(maxin, absf(main.wave_height(bp.x, bp.z)))
		maxout = maxf(maxout, absf(main.wave_height(bp.x + 200, bp.z)))
	print("strength=", snappedf(main.squall.strength, 0.01), " factor at boat=", snappedf(main.squall_at(main.boat.global_position), 0.01), " wave max in=", snappedf(maxin, 0.01), " out=", snappedf(maxout, 0.01), " rain=", snappedf(main.rain, 0.01))
	print("holes so far=", main.boat.holes.size())
	main.cam_rig.yaw = 0.6
	main.cam_rig.pitch = -0.1
	await get_tree().create_timer(0.3).timeout
	await shot("squall_inside")
	var warned := false
	for k in 100:
		await get_tree().create_timer(0.1).timeout
		main.squall.global_position = main.boat.global_position + Vector3(10, 0, 0)
		if main.squall.warn_t > 0.4 and not warned:
			warned = true
			await shot("squall_warn")
	print("warn seen=", warned, " holes after 10s anchored=", main.boat.holes.size())
	main.boat.clear_damage()
	main.boat.anchored = false
	main.boat.set_sail_level(2)
	for k in 60:
		await get_tree().create_timer(0.25).timeout
		main.squall.global_position = Vector3(60, 0, 220)
	print("sailing in squall speed=", snappedf(main.boat.speed, 0.1), " holes=", main.boat.holes.size())
	main.squall.queue_free()
	await get_tree().create_timer(0.5).timeout
	for k in 30:
		await get_tree().create_timer(0.25).timeout
	print("sailing clear speed=", snappedf(main.boat.speed, 0.1), " squall_vec.w=", main.squall_vec.w)
	main.boat.global_position = Vector3(-40, 0, -120)
	main.squall_timer = 0.1
	await get_tree().create_timer(1.0).timeout
	main.hud.map_open = true
	await get_tree().create_timer(0.3).timeout
	await shot("squall_map")
	get_tree().quit()
