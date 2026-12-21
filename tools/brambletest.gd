extends Node
var main

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	main.has_boomerang = true
	var c: Vector3 = main.EMBER_POS
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(c) < 30: e.queue_free()
	var brs: Array = get_tree().get_nodes_in_group("brambles")
	print("brambles: ", brs.size())
	var br = brs.filter(func(b): return b.bramble_id == "thorn_w")[0]
	var src = get_tree().get_nodes_in_group("braziers").filter(func(b): return b.eternal)[0]
	main.player.global_position = c + Vector3(-7, 2.5, 3)
	await get_tree().create_timer(0.5).timeout
	await _throw_at(br)
	print("cold throw burnt? ", br.burning)
	main.player.global_position = c + Vector3(-5, 2.5, 7)
	await get_tree().create_timer(0.3).timeout
	await _throw_at(src)
	main.player.global_position = c + Vector3(-7, 2.5, 1)
	await get_tree().create_timer(0.3).timeout
	main.cam_rig.yaw = atan2(-(br.global_position.x - main.player.global_position.x), -(br.global_position.z - main.player.global_position.z))
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/bramble_before.png")
	await _throw_at(br)
	print("fire throw burnt? ", br.burning, " saved list ", main.brambles_burnt)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/bramble_burn.png")
	await get_tree().create_timer(3.0).timeout
	print("bramble freed: ", not is_instance_valid(br))
	var ch = get_tree().get_nodes_in_group("chests").filter(func(x): return x.chest_id == "thorn_w")[0]
	main.player.global_position = ch.global_position + Vector3(1.2, 0.6, 1.2)
	await get_tree().create_timer(0.5).timeout
	print("prompt: ", main.hud.prompt_label.text)
	ch.open()
	await get_tree().create_timer(1.0).timeout
	print("hat=", main.hat, " owned=", main.hats_owned)
	main.cam_rig.yaw = PI
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/ember_hat.png")
	get_tree().quit()


func _throw_at(b) -> void:
	var d: Vector3 = b.global_position - main.player.global_position
	main.cam_rig.yaw = atan2(-d.x, -d.z)
	main._throw_boomerang()
	var t := 0.0
	while main.boomerang_node != null and t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
