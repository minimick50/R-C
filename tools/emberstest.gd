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
	var all: Array = get_tree().get_nodes_in_group("braziers")
	var src = all.filter(func(b): return b.eternal)[0]
	var unlit: Array = all.filter(func(b): return not b.eternal)
	print("braziers: ", all.size(), " unlit: ", unlit.size())
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(c) < 30: e.queue_free()
	main.player.global_position = c + Vector3(-1, 2.5, 6)
	await get_tree().create_timer(0.5).timeout
	unlit[0].hit(Vector3.FORWARD, 1)
	print("sword hit lit it? ", unlit[0].lit)
	await _throw_at(unlit[0])
	print("cold throw lit it? ", unlit[0].lit)
	for b in unlit:
		await _throw_at(src)
		print("fire after source: ", snappedf(main.boom_fire, 0.1))
		var spot: Vector3 = b.global_position + (src.global_position - b.global_position).normalized() * 5.0
		main.player.global_position = spot + Vector3(0, 0.7, 0)
		await get_tree().create_timer(0.3).timeout
		await _throw_at(b)
		print("lit: ", b.lit, " solved: ", main.ember_solved)
		main.player.global_position = c + Vector3(-1, 2.5, 6)
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(2.8).timeout
	main.player.global_position = c + Vector3(0, 2.5, 6)
	main.cam_rig.yaw = 0.0
	await get_tree().create_timer(0.8).timeout
	var ch = get_tree().get_nodes_in_group("chests").filter(func(x): return x.chest_id == "ember_vault")[0]
	var before: int = main.player.max_health
	main.player.global_position = ch.global_position + Vector3(0, 0.6, 1.4)
	await get_tree().create_timer(0.4).timeout
	print("prompt: ", main.hud.prompt_label.text if "prompt_label" in main.hud else "?")
	ch.open()
	await get_tree().create_timer(2.5).timeout
	print("chest opened: ", ch.opened, " max hp ", before, " -> ", main.player.max_health)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/ember.png")
	main.save_game()
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved solved: ", data.get("ember_solved"), " chart has ember: ", main.CHART_ISLES.has("Emberwick Isle"))
	get_tree().quit()


func _throw_at(b) -> void:
	var d: Vector3 = b.global_position - main.player.global_position
	main.cam_rig.yaw = atan2(-d.x, -d.z)
	main._throw_boomerang()
	var t := 0.0
	while main.boomerang_node != null and t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
