extends Node
var main
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/gun_"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	var p = main.player
	p.global_position = Vector3(2, 2.5, 4)
	await get_tree().create_timer(0.3).timeout
	var c: Vector3 = Vector3(0, 0, 0)
	var g = main.spawn_enemy(Vector3(2, 3, -4), Vector3(2, 2, -4), 1.0, Color(0.5, 0.8, 0.4))
	await get_tree().create_timer(0.6).timeout
	g.set_physics_process(false)
	g.set_process(false)
	var hp0 = g.health
	main.cam_rig.yaw = 0.0
	main.cam_rig.pitch = -0.12
	Input.action_press("aim")
	await get_tree().create_timer(0.6).timeout
	print("aiming=", p.aiming, " cam aim=", snappedf(main.cam_rig.aim, 0.01), " gun visible=", p.gun_root.visible)
	await aim_at(g)
	await shot("aim")
	main.weapons.fire()
	await get_tree().create_timer(0.08).timeout
	await shot("fire")
	await get_tree().create_timer(0.5).timeout
	print("flintlock: gloop hp ", hp0, " -> ", g.health if is_instance_valid(g) else "dead")
	for w in ["Crossbow", "Blunderbuss", "Gale Blaster"]:
		main.weapons.give(w)
		main.weapons.cooldown = 0.0
		await get_tree().create_timer(0.4).timeout
		var g2 = main.spawn_enemy(Vector3(2, 3, -4), Vector3(2, 2, -4), 1.0, Color(0.5, 0.8, 0.4))
		await get_tree().create_timer(0.6).timeout
		g2.set_physics_process(false)
		g2.set_process(false)
		await aim_at(g2)
		var h0 = g2.health
		main.weapons.fire()
		await get_tree().create_timer(0.08).timeout
		await shot(w.replace(" ", "_"))
		await get_tree().create_timer(0.8).timeout
		print(w, ": hp ", h0, " -> ", g2.health if is_instance_valid(g2) else "dead")
	Input.action_release("aim")
	main.save_game()
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved guns=", data.get("guns"), " gun=", data.get("gun"))
	get_tree().quit()


func aim_at(e) -> void:
	for i in 20:
		var cam: Camera3D = main.cam_rig.cam
		var from: Vector3 = cam.global_position + cam.global_transform.basis.x * cam.h_offset
		var to: Vector3 = e.global_position + Vector3.UP * 0.6 - from
		main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, atan2(-to.x, -to.z), 0.5)
		main.cam_rig.pitch = lerpf(main.cam_rig.pitch, atan2(to.y, Vector2(to.x, to.z).length()), 0.5)
		await get_tree().process_frame
