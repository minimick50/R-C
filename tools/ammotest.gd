extends Node
var main
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n + ".png")
func fire_at(target: Node3D, kind: String) -> void:
	var c = main.CannonballScript.new()
	c.main = main
	c.ammo = kind
	var from: Vector3 = target.global_position + Vector3(0, 1.0, 6)
	c.velocity = (target.global_position + Vector3.UP * 0.5 - from).normalized() * 36.0
	main.add_child(c)
	c.global_position = from
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	await get_tree().create_timer(1.0).timeout
	main.hud.controls_label.modulate.a = 0.0
	main.pearls = 1
	main.glass = 200
	main.boat.global_position = Vector3(60, 0, 210)
	main.player.global_position = main.boat.global_position + Vector3(0, 1, 0)
	main._board_boat()
	await get_tree().create_timer(0.5).timeout
	main.cycle_ammo()
	print("cycle with none: ammo=", main.ammo)
	main._talk_shop()
	var opts: Array = main.hud.dialog_options
	print("pell has chain: ", opts.any(func(o): return str(o).begins_with("5 chain shot")), " options=", opts.size())
	await shot("ammo_shop")
	main.hud.dialog_panel.visible = false
	main.state = "play"
	main.player.controls_enabled = true
	main.chain_shot = 2
	main.fire_shot = 1
	main.cycle_ammo()
	print("ammo after cycle=", main.ammo, " label=", main.ammo_label())
	main._fire_cannon()
	print("after firing chain: chain_shot=", main.chain_shot, " ammo=", main.ammo)
	main.cycle_ammo()
	print("ammo after 2nd cycle=", main.ammo)
	main._fire_cannon()
	print("after firing fire: fire_shot=", main.fire_shot, " ammo=", main.ammo)
	var s = main.SloopScript.new()
	s.main = main
	s.position = main.boat.global_position + Vector3(0, 0, -30)
	main.add_child(s)
	await get_tree().create_timer(0.5).timeout
	var p0: Vector3 = s.global_position
	await get_tree().create_timer(1.0).timeout
	var v_before: float = s.global_position.distance_to(p0)
	fire_at(s, "chain")
	await get_tree().create_timer(0.6).timeout
	print("sloop hp after chain=", s.health, " slow_t=", snappedf(s.status.slow_t, 0.1))
	var p1: Vector3 = s.global_position
	await get_tree().create_timer(1.0).timeout
	print("speed before=", snappedf(v_before, 0.1), " after chain=", snappedf(s.global_position.distance_to(p1), 0.1))
	main.cam_rig.yaw = atan2(-(s.global_position.x - main.boat.global_position.x), -(s.global_position.z - main.boat.global_position.z))
	await get_tree().create_timer(0.3).timeout
	await shot("ammo_chain")
	s.hurt = 0.0
	s.health = 6
	await get_tree().create_timer(0.5).timeout
	fire_at(s, "fire")
	await get_tree().create_timer(0.4).timeout
	print("sloop hp after fire hit=", s.health, " burning=", s.status.burn_t > 0.0)
	await shot("ammo_fire")
	await get_tree().create_timer(3.5).timeout
	print("sloop hp after burn=", s.health, " dead=", s.dead)
	main.save_game()
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved chain=", data.get("chain_shot"), " fire=", data.get("fire_shot"))
	main.reach_cleared = true
	main._talk_tamsin()
	print("tamsin has fire: ", main.hud.dialog_options.any(func(o): return str(o).begins_with("5 fire shot")), " options=", main.hud.dialog_options)
	await shot("tamsin_shop")
	main.hud.dialog_panel.visible = false
	main.state = "play"
	main.has_jib = true
	main.boat.set_jib(true)
	main.has_pump = true
	main.boat.pump = true
	main.deep_hold = true
	print("pump leak 2 holes=", snappedf(main.boat.leak_rate(), 0.0001) if main.boat.holes.size() > 0 else "n/a", " offers pay=", main.cargo.offers("Home Isle")[0].pay)
	main.cam_rig.yaw = 2.2
	main.cam_rig.distance = 8.0
	await get_tree().create_timer(0.5).timeout
	await shot("jib")
	main.save_game()
	var d2 = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	print("saved jib=", d2.get("has_jib"), " pump=", d2.get("has_pump"), " hold=", d2.get("deep_hold"))
	get_tree().quit()
